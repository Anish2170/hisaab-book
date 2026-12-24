import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/constants/enums.dart';
import '../domain/customer.dart';
import '../domain/customer_transaction.dart';
import '../../../core/utils/demo_data.dart';
import '../../auth/data/auth_repository.dart';

/// Provider for the CustomerRepository
final customerRepositoryProvider = Provider<CustomerRepository>((ref) {
  final authUserId = ref.watch(customAuthStateProvider);
  if (authUserId == 'demo_user_id') {
    return MockCustomerRepository(ref: ref);
  }
  return CustomerRepository(firestore: FirebaseFirestore.instance);
});

/// Provider for real-time customer list stream
final customersStreamProvider = StreamProvider<List<Customer>>((ref) {
  return ref.watch(customerRepositoryProvider).watchCustomers();
});

/// Provider for a single customer stream
final customerStreamProvider =
    StreamProvider.family<Customer?, String>((ref, customerId) {
  return ref.watch(customerRepositoryProvider).watchCustomer(customerId);
});

/// Provider for customer transactions stream
final customerTransactionsProvider =
    StreamProvider.family<List<CustomerTransaction>, String>(
        (ref, customerId) {
  return ref
      .watch(customerRepositoryProvider)
      .watchTransactions(customerId);
});

class CustomerRepository {
  final FirebaseFirestore? firestore;

  CustomerRepository({required this.firestore});

  /// Lazily resolved Firestore instance; only touched by real (Firebase)
  /// code paths so demo/offline mode never requires Firebase.
  FirebaseFirestore get db => firestore ?? FirebaseFirestore.instance;

  CollectionReference get _customersRef =>
      db.collection(AppConstants.customersCollection);

  /// Watch all customers in real-time
  Stream<List<Customer>> watchCustomers() {
    return _customersRef
        .orderBy('name')
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => Customer.fromFirestore(doc)).toList());
  }

  /// Watch a single customer
  Stream<Customer?> watchCustomer(String customerId) {
    return _customersRef.doc(customerId).snapshots().map((doc) =>
        doc.exists ? Customer.fromFirestore(doc) : null);
  }

  /// Get all customers (one-time)
  Future<List<Customer>> getCustomers() async {
    final snapshot = await _customersRef.orderBy('name').get();
    return snapshot.docs.map((doc) => Customer.fromFirestore(doc)).toList();
  }

  /// Get a single customer
  Future<Customer?> getCustomer(String customerId) async {
    final doc = await _customersRef.doc(customerId).get();
    return doc.exists ? Customer.fromFirestore(doc) : null;
  }

  /// Add a new customer
  Future<String> addCustomer(Customer customer) async {
    final doc = await _customersRef.add(customer.toFirestore());
    return doc.id;
  }

  /// Update a customer
  Future<void> updateCustomer(Customer customer) async {
    await _customersRef.doc(customer.id).update(customer.toFirestore());
  }

  /// Delete a customer (moves to recycle bin)
  Future<void> deleteCustomer(String customerId, String deletedBy) async {
    final doc = await _customersRef.doc(customerId).get();
    if (!doc.exists) return;

    // Move to recycle bin
    final now = DateTime.now();
    await db.collection(AppConstants.deletedRecordsCollection).add({
      'originalCollection': AppConstants.customersCollection,
      'originalId': customerId,
      'data': doc.data(),
      'deletedBy': deletedBy,
      'deletedAt': Timestamp.fromDate(now),
      'expiresAt': Timestamp.fromDate(
        now.add(Duration(days: AppConstants.recycleBinDays)),
      ),
    });

    // Delete original
    await _customersRef.doc(customerId).delete();
  }

  // â”€â”€â”€ Transactions â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

  CollectionReference _transactionsRef(String customerId) =>
      _customersRef
          .doc(customerId)
          .collection(AppConstants.transactionsSubcollection);

  /// Watch transactions for a customer (client-side filter + sort —
  /// equality + orderBy on different fields needs a composite index).
  Stream<List<CustomerTransaction>> watchTransactions(String customerId) {
    return _transactionsRef(customerId).snapshots().map((snapshot) {
      final txns = snapshot.docs
          .map((doc) => CustomerTransaction.fromFirestore(doc))
          .where((t) => !t.isDeleted)
          .toList();
      txns.sort((a, b) => b.date.compareTo(a.date));
      return txns;
    });
  }

  /// Watch all transactions in a date range across all customers.
  /// No Firestore-side filters: collectionGroup + where needs composite
  /// indexes and mixes customer/supplier transactions, so we filter
  /// client-side by path prefix, deleted flag and date range.
  Stream<List<CustomerTransaction>> watchAllTransactionsByRange(DateTime start, DateTime end) {
    return db
        .collectionGroup(AppConstants.transactionsSubcollection)
        .snapshots()
        .map((snapshot) {
      final txns = <CustomerTransaction>[];
      for (final doc in snapshot.docs) {
        // collectionGroup also matches suppliers/*/transactions — keep
        // only customer transactions via path prefix.
        if (!doc.reference.path.startsWith('customers/')) continue;
        try {
          final txn = CustomerTransaction.fromFirestore(doc);
          if (txn.isDeleted) continue;
          if (txn.date.isBefore(start) || txn.date.isAfter(end)) continue;
          txns.add(txn);
        } catch (_) {
          // Skip malformed documents instead of failing the stream.
        }
      }
      txns.sort((a, b) => b.date.compareTo(a.date));
      return txns;
    });
  }

  /// Get all transactions for a customer (client-side filter + sort).
  Future<List<CustomerTransaction>> getTransactions(String customerId) async {
    final snapshot = await _transactionsRef(customerId).get();
    final txns = snapshot.docs
        .map((doc) => CustomerTransaction.fromFirestore(doc))
        .where((t) => !t.isDeleted)
        .toList();
    txns.sort((a, b) => b.date.compareTo(a.date));
    return txns;
  }

  /// Add a credit (udhaar) transaction and update balances
  Future<void> addCredit({
    required String customerId,
    required double amount,
    required DateTime date,
    String? itemName,
    String? notes,
    required String createdBy,
  }) async {
    final batch = db.batch();

    // Add the transaction
    final txnRef = _transactionsRef(customerId).doc();
    batch.set(txnRef, {
      'type': TransactionType.credit.name,
      'amount': amount,
      'date': Timestamp.fromDate(date),
      'itemName': itemName,
      'notes': notes,
      'createdBy': createdBy,
      'createdAt': Timestamp.now(),
      'isDeleted': false,
    });

    // Update customer balances
    batch.update(_customersRef.doc(customerId), {
      'totalCredit': FieldValue.increment(amount),
      'outstandingBalance': FieldValue.increment(amount),
      'lastTransactionDate': Timestamp.fromDate(date),
      'updatedAt': Timestamp.now(),
    });

    await batch.commit();

    // Recalculate risk status
    await _updateRiskStatus(customerId);
  }

  /// Record a payment and update balances
  Future<void> recordPayment({
    required String customerId,
    required double amount,
    required DateTime date,
    required PaymentMethod paymentMethod,
    String? notes,
    required String createdBy,
  }) async {
    final batch = db.batch();

    // Add the transaction
    final txnRef = _transactionsRef(customerId).doc();
    batch.set(txnRef, {
      'type': TransactionType.payment.name,
      'amount': amount,
      'date': Timestamp.fromDate(date),
      'paymentMethod': paymentMethod.name,
      'notes': notes,
      'createdBy': createdBy,
      'createdAt': Timestamp.now(),
      'isDeleted': false,
    });

    // Update customer balances
    batch.update(_customersRef.doc(customerId), {
      'totalPaid': FieldValue.increment(amount),
      'outstandingBalance': FieldValue.increment(-amount),
      'lastTransactionDate': Timestamp.fromDate(date),
      'updatedAt': Timestamp.now(),
    });

    await batch.commit();

    // Recalculate risk status
    await _updateRiskStatus(customerId);
  }

  /// Soft delete a transaction
  Future<void> deleteTransaction(
    String customerId,
    String transactionId,
  ) async {
    // Get the transaction first to know the amount/type
    final txnDoc = await _transactionsRef(customerId).doc(transactionId).get();
    if (!txnDoc.exists) return;

    final txn = CustomerTransaction.fromFirestore(txnDoc);
    final batch = db.batch();

    // Mark as deleted
    batch.update(_transactionsRef(customerId).doc(transactionId), {
      'isDeleted': true,
    });

    // Reverse the balance changes
    if (txn.isCredit) {
      batch.update(_customersRef.doc(customerId), {
        'totalCredit': FieldValue.increment(-txn.amount),
        'outstandingBalance': FieldValue.increment(-txn.amount),
        'updatedAt': Timestamp.now(),
      });
    } else {
      batch.update(_customersRef.doc(customerId), {
        'totalPaid': FieldValue.increment(-txn.amount),
        'outstandingBalance': FieldValue.increment(txn.amount),
        'updatedAt': Timestamp.now(),
      });
    }

    await batch.commit();
    await _updateRiskStatus(customerId);
  }

  /// Recalculate and update risk status
  Future<void> _updateRiskStatus(String customerId) async {
    final customer = await getCustomer(customerId);
    if (customer == null) return;

    RiskStatus status = RiskStatus.safe;

    // Check credit limit
    if (customer.creditLimit != null &&
        customer.outstandingBalance > customer.creditLimit!) {
      status = RiskStatus.high;
    }
    // Check outstanding percentage
    else if (customer.totalCredit > 0) {
      final paidRatio = customer.totalPaid / customer.totalCredit;
      if (paidRatio < AppConstants.mediumRiskThreshold) {
        status = RiskStatus.high;
      } else if (paidRatio < AppConstants.highRiskThreshold) {
        status = RiskStatus.medium;
      }
    }

    // Check payment delay
    if (customer.lastTransactionDate != null) {
      final daysSinceLastTxn =
          DateTime.now().difference(customer.lastTransactionDate!).inDays;
      if (customer.outstandingBalance > 0 &&
          daysSinceLastTxn > AppConstants.paymentDelayDaysDanger) {
        status = RiskStatus.high;
      } else if (customer.outstandingBalance > 0 &&
          daysSinceLastTxn > AppConstants.paymentDelayDaysWarning) {
        if (status == RiskStatus.safe) status = RiskStatus.medium;
      }
    }

    await _customersRef.doc(customerId).update({
      'riskStatus': status.name,
    });
  }

  /// Search customers by name or mobile
  Future<List<Customer>> searchCustomers(String query) async {
    final lowerQuery = query.toLowerCase();
    final customers = await getCustomers();
    return customers.where((c) {
      return c.name.toLowerCase().contains(lowerQuery) ||
          (c.mobile?.contains(query) ?? false);
    }).toList();
  }

  /// Get customers with outstanding balance > 0
  Future<List<Customer>> getCustomersWithOutstanding() async {
    final snapshot = await _customersRef
        .where('outstandingBalance', isGreaterThan: 0)
        .orderBy('outstandingBalance', descending: true)
        .get();
    return snapshot.docs.map((doc) => Customer.fromFirestore(doc)).toList();
  }

  /// Get total outstanding across all customers
  Future<double> getTotalOutstanding() async {
    final customers = await getCustomersWithOutstanding();
    return customers.fold<double>(0.0, (total, c) => total + c.outstandingBalance);
  }

  /// Set credit limit for a customer
  Future<void> setCreditLimit(String customerId, double limit) async {
    await _customersRef.doc(customerId).update({
      'creditLimit': limit,
      'updatedAt': Timestamp.now(),
    });
    await _updateRiskStatus(customerId);
  }

  /// Get total credit given in a date range (client-side filtering —
  /// collectionGroup + equality + range needs composite indexes).
  Future<double> getCreditGivenByRange(DateTime start, DateTime end) async {
    final snapshot = await db
        .collectionGroup(AppConstants.transactionsSubcollection)
        .get();
    double total = 0.0;
    for (final doc in snapshot.docs) {
      // collectionGroup also matches suppliers/*/transactions — keep
      // only customer transactions via path prefix.
      if (!doc.reference.path.startsWith('customers/')) continue;
      try {
        final data = doc.data() as Map<String, dynamic>?;
        if (data == null) continue;
        if ((data['isDeleted'] ?? false) == true) continue;
        if (data['type'] != TransactionType.credit.name) continue;
        final date = (data['date'] as Timestamp?)?.toDate();
        if (date == null) continue;
        if (date.isBefore(start) || date.isAfter(end)) continue;
        total += ((data['amount'] ?? 0) as num).toDouble();
      } catch (_) {
        // Skip malformed documents instead of failing the report.
      }
    }
    return total;
  }

  /// Get total recovery (payments) in a date range (client-side filtering).
  Future<double> getCreditRecoveryByRange(DateTime start, DateTime end) async {
    final snapshot = await db
        .collectionGroup(AppConstants.transactionsSubcollection)
        .get();
    double total = 0.0;
    for (final doc in snapshot.docs) {
      if (!doc.reference.path.startsWith('customers/')) continue;
      try {
        final data = doc.data() as Map<String, dynamic>?;
        if (data == null) continue;
        if ((data['isDeleted'] ?? false) == true) continue;
        if (data['type'] != TransactionType.payment.name) continue;
        final date = (data['date'] as Timestamp?)?.toDate();
        if (date == null) continue;
        if (date.isBefore(start) || date.isAfter(end)) continue;
        total += ((data['amount'] ?? 0) as num).toDouble();
      } catch (_) {
        // Skip malformed documents instead of failing the report.
      }
    }
    return total;
  }
}

class MockCustomerRepository extends CustomerRepository {
  final Ref ref;
  final DemoDataStore _store = DemoDataStore.instance;

  MockCustomerRepository({required this.ref}) : super(firestore: null);

  @override
  Stream<List<Customer>> watchCustomers() {
    Timer.run(() => _store.notifyCustomers());
    return _store.customersController.stream;
  }

  @override
  Stream<Customer?> watchCustomer(String customerId) {
    final controller = _store.customerControllers.putIfAbsent(
      customerId,
      () => StreamController<Customer?>.broadcast(),
    );
    Timer.run(() {
      try {
        final customer = _store.customers.firstWhere((c) => c.id == customerId);
        controller.add(customer);
      } catch (_) {
        controller.add(null);
      }
    });
    return controller.stream;
  }

  @override
  Future<List<Customer>> getCustomers() async {
    return _store.customers;
  }

  @override
  Future<Customer?> getCustomer(String customerId) async {
    try {
      return _store.customers.firstWhere((c) => c.id == customerId);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<String> addCustomer(Customer customer) async {
    final newCustomer = Customer(
      id: 'c_${DateTime.now().millisecondsSinceEpoch}',
      name: customer.name,
      mobile: customer.mobile,
      photoPath: customer.photoPath,
      notes: customer.notes,
      totalCredit: customer.totalCredit,
      totalPaid: customer.totalPaid,
      outstandingBalance: customer.outstandingBalance,
      creditLimit: customer.creditLimit,
      riskStatus: customer.riskStatus,
      lastTransactionDate: customer.lastTransactionDate,
      createdBy: customer.createdBy,
      createdAt: customer.createdAt,
      updatedAt: customer.updatedAt,
    );
    _store.customers.add(newCustomer);
    _store.notifyCustomers();
    return newCustomer.id;
  }

  @override
  Future<void> updateCustomer(Customer customer) async {
    final idx = _store.customers.indexWhere((c) => c.id == customer.id);
    if (idx != -1) {
      _store.customers[idx] = customer;
      _store.notifyCustomers();
    }
  }

  @override
  Future<void> deleteCustomer(String customerId, String deletedBy) async {
    _store.customers.removeWhere((c) => c.id == customerId);
    _store.customerTransactions.remove(customerId);
    _store.notifyCustomers();
  }

  @override
  Stream<List<CustomerTransaction>> watchTransactions(String customerId) {
    final controller = _store.customerTxnControllers.putIfAbsent(
      customerId,
      () => StreamController<List<CustomerTransaction>>.broadcast(),
    );
    Timer.run(() => _store.notifyCustomerTxns(customerId));
    return controller.stream;
  }

  @override
  Future<List<CustomerTransaction>> getTransactions(String customerId) async {
    return _store.customerTransactions[customerId] ?? [];
  }

  @override
  Future<void> addCredit({
    required String customerId,
    required double amount,
    required DateTime date,
    String? itemName,
    String? notes,
    required String createdBy,
  }) async {
    final txn = CustomerTransaction(
      id: 't_${DateTime.now().millisecondsSinceEpoch}',
      type: TransactionType.credit,
      amount: amount,
      date: date,
      itemName: itemName,
      notes: notes,
      createdBy: createdBy,
      createdAt: DateTime.now(),
    );

    final txns = _store.customerTransactions.putIfAbsent(customerId, () => []);
    txns.insert(0, txn);

    final idx = _store.customers.indexWhere((c) => c.id == customerId);
    if (idx != -1) {
      final c = _store.customers[idx];
      _store.customers[idx] = c.copyWith(
        totalCredit: c.totalCredit + amount,
        outstandingBalance: c.outstandingBalance + amount,
        lastTransactionDate: date,
        updatedAt: DateTime.now(),
      );
    }
    
    _store.notifyCustomers();
    _store.notifyCustomerTxns(customerId);
    await _updateRiskStatus(customerId);
  }

  @override
  Future<void> recordPayment({
    required String customerId,
    required double amount,
    required DateTime date,
    required PaymentMethod paymentMethod,
    String? notes,
    required String createdBy,
  }) async {
    final txn = CustomerTransaction(
      id: 't_${DateTime.now().millisecondsSinceEpoch}',
      type: TransactionType.payment,
      amount: amount,
      date: date,
      paymentMethod: paymentMethod,
      notes: notes,
      createdBy: createdBy,
      createdAt: DateTime.now(),
    );

    final txns = _store.customerTransactions.putIfAbsent(customerId, () => []);
    txns.insert(0, txn);

    final idx = _store.customers.indexWhere((c) => c.id == customerId);
    if (idx != -1) {
      final c = _store.customers[idx];
      _store.customers[idx] = c.copyWith(
        totalPaid: c.totalPaid + amount,
        outstandingBalance: c.outstandingBalance - amount,
        lastTransactionDate: date,
        updatedAt: DateTime.now(),
      );
    }
    
    _store.notifyCustomers();
    _store.notifyCustomerTxns(customerId);
    await _updateRiskStatus(customerId);
  }

  @override
  Future<void> deleteTransaction(String customerId, String transactionId) async {
    final txns = _store.customerTransactions[customerId] ?? [];
    final idx = txns.indexWhere((t) => t.id == transactionId);
    if (idx != -1) {
      final txn = txns[idx];
      txns.removeAt(idx);

      final cIdx = _store.customers.indexWhere((c) => c.id == customerId);
      if (cIdx != -1) {
        final c = _store.customers[cIdx];
        if (txn.isCredit) {
          _store.customers[cIdx] = c.copyWith(
            totalCredit: c.totalCredit - txn.amount,
            outstandingBalance: c.outstandingBalance - txn.amount,
            updatedAt: DateTime.now(),
          );
        } else {
          _store.customers[cIdx] = c.copyWith(
            totalPaid: c.totalPaid - txn.amount,
            outstandingBalance: c.outstandingBalance + txn.amount,
            updatedAt: DateTime.now(),
          );
        }
      }
    }
    _store.notifyCustomers();
    _store.notifyCustomerTxns(customerId);
    await _updateRiskStatus(customerId);
  }

  @override
  Future<void> _updateRiskStatus(String customerId) async {
    final customer = await getCustomer(customerId);
    if (customer == null) return;

    RiskStatus status = RiskStatus.safe;
    if (customer.creditLimit != null &&
        customer.outstandingBalance > customer.creditLimit!) {
      status = RiskStatus.high;
    } else if (customer.totalCredit > 0) {
      final paidRatio = customer.totalPaid / customer.totalCredit;
      if (paidRatio < 0.3) {
        status = RiskStatus.high;
      } else if (paidRatio < 0.6) {
        status = RiskStatus.medium;
      }
    }

    final idx = _store.customers.indexWhere((c) => c.id == customerId);
    if (idx != -1) {
      _store.customers[idx] = _store.customers[idx].copyWith(riskStatus: status);
      _store.notifyCustomers();
    }
  }

  @override
  Future<List<Customer>> searchCustomers(String query) async {
    final lowerQuery = query.toLowerCase();
    return _store.customers.where((c) {
      return c.name.toLowerCase().contains(lowerQuery) ||
          (c.mobile?.contains(query) ?? false);
    }).toList();
  }

  @override
  Future<List<Customer>> getCustomersWithOutstanding() async {
    return _store.customers.where((c) => c.outstandingBalance > 0).toList();
  }

  @override
  Future<double> getTotalOutstanding() async {
    final pending = await getCustomersWithOutstanding();
    return pending.fold<double>(0.0, (total, c) => total + c.outstandingBalance);
  }

  @override
  Future<void> setCreditLimit(String customerId, double limit) async {
    final idx = _store.customers.indexWhere((c) => c.id == customerId);
    if (idx != -1) {
      _store.customers[idx] = _store.customers[idx].copyWith(creditLimit: limit);
      _store.notifyCustomers();
    }
    await _updateRiskStatus(customerId);
  }

  @override
  Future<double> getCreditGivenByRange(DateTime start, DateTime end) async {
    double total = 0.0;
    for (final txns in _store.customerTransactions.values) {
      for (final t in txns) {
        if (t.type == TransactionType.credit &&
            t.date.isAfter(start.subtract(const Duration(seconds: 1))) &&
            t.date.isBefore(end.add(const Duration(seconds: 1)))) {
          total += t.amount;
        }
      }
    }
    return total;
  }

  @override
  Future<double> getCreditRecoveryByRange(DateTime start, DateTime end) async {
    double total = 0.0;
    for (final txns in _store.customerTransactions.values) {
      for (final t in txns) {
        if (t.type == TransactionType.payment &&
            t.date.isAfter(start.subtract(const Duration(seconds: 1))) &&
            t.date.isBefore(end.add(const Duration(seconds: 1)))) {
          total += t.amount;
        }
      }
    }
    return total;
  }

  @override
  Stream<List<CustomerTransaction>> watchAllTransactionsByRange(DateTime start, DateTime end) {
    final controller = StreamController<List<CustomerTransaction>>.broadcast();
    
    List<CustomerTransaction> getList() {
      final list = <CustomerTransaction>[];
      for (final txns in _store.customerTransactions.values) {
        for (final t in txns) {
          if (t.date.isAfter(start.subtract(const Duration(seconds: 1))) &&
              t.date.isBefore(end.add(const Duration(seconds: 1)))) {
            list.add(t);
          }
        }
      }
      return list;
    }

    Timer.run(() {
      if (!controller.isClosed) {
        controller.add(getList());
      }
    });
    
    final sub = _store.customersController.stream.listen((_) {
      if (!controller.isClosed) {
        controller.add(getList());
      }
    });

    controller.onCancel = () {
      sub.cancel();
      controller.close();
    };

    return controller.stream;
  }
}
