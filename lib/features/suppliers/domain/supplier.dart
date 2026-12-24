import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/constants/enums.dart';

/// Supplier entity for tracking vendor payments
class Supplier {
  final String id;
  final String name;
  final String? nickname;
  final String? contactNumber;
  final String? notes;
  final double totalPayable;
  final double totalPaid;
  final double outstandingAmount;
  final String createdBy;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Supplier({
    required this.id,
    required this.name,
    this.nickname,
    this.contactNumber,
    this.notes,
    this.totalPayable = 0,
    this.totalPaid = 0,
    this.outstandingAmount = 0,
    required this.createdBy,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Supplier.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Supplier(
      id: doc.id,
      name: data['name'] ?? '',
      nickname: data['nickname'],
      contactNumber: data['contactNumber'],
      notes: data['notes'],
      totalPayable: (data['totalPayable'] ?? 0).toDouble(),
      totalPaid: (data['totalPaid'] ?? 0).toDouble(),
      outstandingAmount: (data['outstandingAmount'] ?? 0).toDouble(),
      createdBy: data['createdBy'] ?? '',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      'nickname': nickname,
      'contactNumber': contactNumber,
      'notes': notes,
      'totalPayable': totalPayable,
      'totalPaid': totalPaid,
      'outstandingAmount': outstandingAmount,
      'createdBy': createdBy,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  Supplier copyWith({
    String? name,
    String? nickname,
    String? contactNumber,
    String? notes,
    double? totalPayable,
    double? totalPaid,
    double? outstandingAmount,
    DateTime? updatedAt,
  }) {
    return Supplier(
      id: id,
      name: name ?? this.name,
      nickname: nickname ?? this.nickname,
      contactNumber: contactNumber ?? this.contactNumber,
      notes: notes ?? this.notes,
      totalPayable: totalPayable ?? this.totalPayable,
      totalPaid: totalPaid ?? this.totalPaid,
      outstandingAmount: outstandingAmount ?? this.outstandingAmount,
      createdBy: createdBy,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  String get initials {
    final parts = name.trim().split(' ');
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return name.isNotEmpty ? name[0].toUpperCase() : '?';
  }
}

/// A supplier transaction — either a purchase or a payment
class SupplierTransaction {
  final String id;
  final SupplierTransactionType type;
  final double amount;
  final DateTime date;
  final String? description;
  final PaymentMethod? paymentMethod;
  final String? notes;
  final String createdBy;
  final DateTime createdAt;
  final bool isDeleted;

  const SupplierTransaction({
    required this.id,
    required this.type,
    required this.amount,
    required this.date,
    this.description,
    this.paymentMethod,
    this.notes,
    required this.createdBy,
    required this.createdAt,
    this.isDeleted = false,
  });

  factory SupplierTransaction.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return SupplierTransaction(
      id: doc.id,
      type: SupplierTransactionType.values.firstWhere(
        (t) => t.name == data['type'],
        orElse: () => SupplierTransactionType.purchase,
      ),
      amount: (data['amount'] ?? 0).toDouble(),
      date: (data['date'] as Timestamp?)?.toDate() ?? DateTime.now(),
      description: data['description'],
      paymentMethod: data['paymentMethod'] != null
          ? PaymentMethod.values.firstWhere(
              (m) => m.name == data['paymentMethod'],
              orElse: () => PaymentMethod.cash,
            )
          : null,
      notes: data['notes'],
      createdBy: data['createdBy'] ?? '',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      isDeleted: data['isDeleted'] ?? false,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'type': type.name,
      'amount': amount,
      'date': Timestamp.fromDate(date),
      'description': description,
      'paymentMethod': paymentMethod?.name,
      'notes': notes,
      'createdBy': createdBy,
      'createdAt': Timestamp.fromDate(createdAt),
      'isDeleted': isDeleted,
    };
  }

  bool get isPurchase => type == SupplierTransactionType.purchase;
  bool get isPayment => type == SupplierTransactionType.payment;
}
