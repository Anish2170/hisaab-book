import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/constants/enums.dart';
import '../domain/supplier.dart';
import '../../../core/utils/demo_data.dart';
import '../../auth/data/auth_repository.dart';

/// Provider for the SupplierRepository
final supplierRepositoryProvider = Provider<SupplierRepository>((ref) {
  final authUserId = ref.watch(customAuthStateProvider);
  if (authUserId == 'demo_user_id') {
    return MockSupplierRepository(ref: ref);
  }
  return SupplierRepository(firestore: FirebaseFirestore.instance);
});

/// Provider for real-time supplier list stream
final suppliersStreamProvider = StreamProvider<List<Supplier>>((ref) {
  return ref.watch(supplierRepositoryProvider).watchSuppliers();
});

/// Provider for a single supplier stream
final supplierStreamProvider =
    StreamProvider.family<Supplier?, String>((ref, supplierId) {
  return ref.watch(supplierRepositoryProvider).watchSupplier(supplierId);
});

/// Provider for supplier transactions
final supplierTransactionsProvider =
    StreamProvider.family<List<SupplierTransaction>, String>(
        (ref, supplierId) {
  return ref.watch(supplierRepositoryProvider).watchTransactions(supplierId);
});

class SupplierRepository {
  final FirebaseFirestore? firestore;

  SupplierRepository({required this.firestore});

  /// Lazily resolved Firestore instance; only touched by real (Firebase)
  /// code paths so demo/offline mode never requires Firebase.
  FirebaseFirestore get db => firestore ?? FirebaseFirestore.instance;

  CollectionReference get _suppliersRef =>
      db.collection(AppConstants.suppliersCollection);

  /// Watch all suppliers
  Stream<List<Supplier>> watchSuppliers() {
    return _suppliersRef.orderBy('name').snapshots().map((snapshot) =>
        snapshot.docs.map((doc) => Supplier.fromFirestore(doc)).toList());
  }

  /// Watch a single supplier
  Stream<Supplier?> watchSupplier(String supplierId) {
    return _suppliersRef.doc(supplierId).snapshots().map(
        (doc) => doc.exists ? Supplier.fromFirestore(doc) : null);
  }

  /// Get all suppliers
  Future<List<Supplier>> getSuppliers() async {
    final snapshot = await _suppliersRef.orderBy('name').get();
    return snapshot.docs.map((doc) => Supplier.fromFirestore(doc)).toList();
  }

  /// Add a new supplier
  Future<String> addSupplier(Supplier supplier) async {
    final doc = await _suppliersRef.add(supplier.toFirestore());
    return doc.id;
  }

  /// Update a supplier
  Future<void> updateSupplier(Supplier supplier) async {
    await _suppliersRef.doc(supplier.id).update(supplier.toFirestore());
  }

  /// Delete a supplier
  Future<void> deleteSupplier(String supplierId, String deletedBy) async {
    final doc = await _suppliersRef.doc(supplierId).get();
    if (!doc.exists) return;

    final now = DateTime.now();
    await db.collection(AppConstants.deletedRecordsCollection).add({
      'originalCollection': AppConstants.suppliersCollection,
      'originalId': supplierId,
      'data': doc.data(),
      'deletedBy': deletedBy,
      'deletedAt': Timestamp.fromDate(now),
      'expiresAt': Timestamp.fromDate(
        now.add(Duration(days: AppConstants.recycleBinDays)),
      ),
    });

    await _suppliersRef.doc(supplierId).delete();
  }

  // â”€â”€â”€ Transactions â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

  CollectionReference _transactionsRef(String supplierId) =>
      _suppliersRef
          .doc(supplierId)
          .collection(AppConstants.transactionsSubcollection);

  /// Watch transactions (client-side filter + sort — equality + orderBy
  /// on different fields needs a composite index).
  Stream<List<SupplierTransaction>> watchTransactions(String supplierId) {
    return _transactionsRef(supplierId).snapshots().map((snapshot) {
      final txns = snapshot.docs
          .map((doc) => SupplierTransaction.fromFirestore(doc))
          .where((t) => !t.isDeleted)
          .toList();
      txns.sort((a, b) => b.date.compareTo(a.date));
      return txns;
    });
  }

  /// Add a purchase
  Future<void> addPurchase({
    required String supplierId,
    required double amount,
    required DateTime date,
    String? description,
    String? notes,
    required String createdBy,
  }) async {
    final batch = db.batch();

    final txnRef = _transactionsRef(supplierId).doc();
    batch.set(txnRef, {
      'type': SupplierTransactionType.purchase.name,
      'amount': amount,
      'date': Timestamp.fromDate(date),
      'description': description,
      'notes': notes,
      'createdBy': createdBy,
      'createdAt': Timestamp.now(),
      'isDeleted': false,
    });

    batch.update(_suppliersRef.doc(supplierId), {
      'totalPayable': FieldValue.increment(amount),
      'outstandingAmount': FieldValue.increment(amount),
      'updatedAt': Timestamp.now(),
    });

    await batch.commit();
  }

  /// Record a supplier payment
  Future<void> recordPayment({
    required String supplierId,
    required double amount,
    required DateTime date,
    required PaymentMethod paymentMethod,
    String? notes,
    required String createdBy,
  }) async {
    final batch = db.batch();

    final txnRef = _transactionsRef(supplierId).doc();
    batch.set(txnRef, {
      'type': SupplierTransactionType.payment.name,
      'amount': amount,
      'date': Timestamp.fromDate(date),
      'paymentMethod': paymentMethod.name,
      'notes': notes,
      'createdBy': createdBy,
      'createdAt': Timestamp.now(),
      'isDeleted': false,
    });

    batch.update(_suppliersRef.doc(supplierId), {
      'totalPaid': FieldValue.increment(amount),
      'outstandingAmount': FieldValue.increment(-amount),
      'updatedAt': Timestamp.now(),
    });

    await batch.commit();
  }

  /// Get total outstanding across all suppliers
  Future<double> getTotalOutstanding() async {
    final suppliers = await getSuppliers();
    return suppliers.fold<double>(0.0, (total, s) => total + s.outstandingAmount);
  }

  /// Search suppliers
  Future<List<Supplier>> searchSuppliers(String query) async {
    final lowerQuery = query.toLowerCase();
    final suppliers = await getSuppliers();
    return suppliers.where((s) {
      return s.name.toLowerCase().contains(lowerQuery) ||
          (s.contactNumber?.contains(query) ?? false);
    }).toList();
  }

  /// Get total supplier payments in a date range (client-side filtering —
  /// collectionGroup + equality + range needs composite indexes).
  Future<double> getSupplierPaymentsByRange(DateTime start, DateTime end) async {
    final snapshot = await db
        .collectionGroup(AppConstants.transactionsSubcollection)
        .get();
    double total = 0.0;
    for (final doc in snapshot.docs) {
      // collectionGroup also matches customers/*/transactions — keep
      // only supplier transactions via path prefix.
      if (!doc.reference.path.startsWith('suppliers/')) continue;
      try {
        final data = doc.data() as Map<String, dynamic>?;
        if (data == null) continue;
        if ((data['isDeleted'] ?? false) == true) continue;
        if (data['type'] != SupplierTransactionType.payment.name) continue;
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

  /// Get total supplier purchases in a date range (client-side filtering).
  Future<double> getSupplierPurchasesByRange(DateTime start, DateTime end) async {
    final snapshot = await db
        .collectionGroup(AppConstants.transactionsSubcollection)
        .get();
    double total = 0.0;
    for (final doc in snapshot.docs) {
      if (!doc.reference.path.startsWith('suppliers/')) continue;
      try {
        final data = doc.data() as Map<String, dynamic>?;
        if (data == null) continue;
        if ((data['isDeleted'] ?? false) == true) continue;
        if (data['type'] != SupplierTransactionType.purchase.name) continue;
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

class MockSupplierRepository extends SupplierRepository {
  final Ref ref;
  final DemoDataStore _store = DemoDataStore.instance;

  MockSupplierRepository({required this.ref}) : super(firestore: null);

  @override
  Stream<List<Supplier>> watchSuppliers() {
    Timer.run(() => _store.notifySuppliers());
    return _store.suppliersController.stream;
  }

  @override
  Stream<Supplier?> watchSupplier(String supplierId) {
    final controller = _store.supplierControllers.putIfAbsent(
      supplierId,
      () => StreamController<Supplier?>.broadcast(),
    );
    Timer.run(() {
      try {
        final supplier = _store.suppliers.firstWhere((s) => s.id == supplierId);
        controller.add(supplier);
      } catch (_) {
        controller.add(null);
      }
    });
    return controller.stream;
  }

  @override
  Future<List<Supplier>> getSuppliers() async {
    return _store.suppliers;
  }

  @override
  Future<String> addSupplier(Supplier supplier) async {
    final newSupplier = Supplier(
      id: 's_${DateTime.now().millisecondsSinceEpoch}',
      name: supplier.name,
      contactNumber: supplier.contactNumber,
      notes: supplier.notes,
      totalPayable: supplier.totalPayable,
      totalPaid: supplier.totalPaid,
      outstandingAmount: supplier.outstandingAmount,
      createdBy: supplier.createdBy,
      createdAt: supplier.createdAt,
      updatedAt: supplier.updatedAt,
    );
    _store.suppliers.add(newSupplier);
    _store.notifySuppliers();
    return newSupplier.id;
  }

  @override
  Future<void> updateSupplier(Supplier supplier) async {
    final idx = _store.suppliers.indexWhere((s) => s.id == supplier.id);
    if (idx != -1) {
      _store.suppliers[idx] = supplier;
      _store.notifySuppliers();
    }
  }

  @override
  Future<void> deleteSupplier(String supplierId, String deletedBy) async {
    _store.suppliers.removeWhere((s) => s.id == supplierId);
    _store.supplierTransactions.remove(supplierId);
    _store.notifySuppliers();
  }

  @override
  Stream<List<SupplierTransaction>> watchTransactions(String supplierId) {
    final controller = _store.supplierTxnControllers.putIfAbsent(
      supplierId,
      () => StreamController<List<SupplierTransaction>>.broadcast(),
    );
    Timer.run(() => _store.notifySupplierTxns(supplierId));
    return controller.stream;
  }

  @override
  Future<void> addPurchase({
    required String supplierId,
    required double amount,
    required DateTime date,
    String? description,
    String? notes,
    required String createdBy,
  }) async {
    final txn = SupplierTransaction(
      id: 'st_${DateTime.now().millisecondsSinceEpoch}',
      type: SupplierTransactionType.purchase,
      amount: amount,
      date: date,
      description: description,
      notes: notes,
      createdBy: createdBy,
      createdAt: DateTime.now(),
    );

    final txns = _store.supplierTransactions.putIfAbsent(supplierId, () => []);
    txns.insert(0, txn);

    final idx = _store.suppliers.indexWhere((s) => s.id == supplierId);
    if (idx != -1) {
      final s = _store.suppliers[idx];
      _store.suppliers[idx] = s.copyWith(
        totalPayable: s.totalPayable + amount,
        outstandingAmount: s.outstandingAmount + amount,
        updatedAt: DateTime.now(),
      );
    }

    _store.notifySuppliers();
    _store.notifySupplierTxns(supplierId);
  }

  @override
  Future<void> recordPayment({
    required String supplierId,
    required double amount,
    required DateTime date,
    required PaymentMethod paymentMethod,
    String? notes,
    required String createdBy,
  }) async {
    final txn = SupplierTransaction(
      id: 'st_${DateTime.now().millisecondsSinceEpoch}',
      type: SupplierTransactionType.payment,
      amount: amount,
      date: date,
      paymentMethod: paymentMethod,
      notes: notes,
      createdBy: createdBy,
      createdAt: DateTime.now(),
    );

    final txns = _store.supplierTransactions.putIfAbsent(supplierId, () => []);
    txns.insert(0, txn);

    final idx = _store.suppliers.indexWhere((s) => s.id == supplierId);
    if (idx != -1) {
      final s = _store.suppliers[idx];
      _store.suppliers[idx] = s.copyWith(
        totalPaid: s.totalPaid + amount,
        outstandingAmount: s.outstandingAmount - amount,
        updatedAt: DateTime.now(),
      );
    }

    _store.notifySuppliers();
    _store.notifySupplierTxns(supplierId);
  }

  @override
  Future<double> getTotalOutstanding() async {
    return _store.suppliers.fold<double>(0.0, (total, s) => total + s.outstandingAmount);
  }

  @override
  Future<List<Supplier>> searchSuppliers(String query) async {
    final lowerQuery = query.toLowerCase();
    return _store.suppliers.where((s) {
      return s.name.toLowerCase().contains(lowerQuery) ||
          (s.contactNumber?.contains(query) ?? false);
    }).toList();
  }

  @override
  Future<double> getSupplierPaymentsByRange(DateTime start, DateTime end) async {
    double total = 0.0;
    for (final txns in _store.supplierTransactions.values) {
      for (final t in txns) {
        if (t.type == SupplierTransactionType.payment &&
            t.date.isAfter(start.subtract(const Duration(seconds: 1))) &&
            t.date.isBefore(end.add(const Duration(seconds: 1)))) {
          total += t.amount;
        }
      }
    }
    return total;
  }

  @override
  Future<double> getSupplierPurchasesByRange(DateTime start, DateTime end) async {
    double total = 0.0;
    for (final txns in _store.supplierTransactions.values) {
      for (final t in txns) {
        if (t.type == SupplierTransactionType.purchase &&
            t.date.isAfter(start.subtract(const Duration(seconds: 1))) &&
            t.date.isBefore(end.add(const Duration(seconds: 1)))) {
          total += t.amount;
        }
      }
    }
    return total;
  }
}
