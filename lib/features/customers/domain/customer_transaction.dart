import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/constants/enums.dart';

/// A customer transaction — either a credit (udhaar) or a payment
class CustomerTransaction {
  final String id;
  final TransactionType type;
  final double amount;
  final DateTime date;
  final String? itemName;
  final PaymentMethod? paymentMethod;
  final String? notes;
  final String createdBy;
  final DateTime createdAt;
  final bool isDeleted;

  const CustomerTransaction({
    required this.id,
    required this.type,
    required this.amount,
    required this.date,
    this.itemName,
    this.paymentMethod,
    this.notes,
    required this.createdBy,
    required this.createdAt,
    this.isDeleted = false,
  });

  factory CustomerTransaction.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return CustomerTransaction(
      id: doc.id,
      type: TransactionType.values.firstWhere(
        (t) => t.name == data['type'],
        orElse: () => TransactionType.credit,
      ),
      amount: (data['amount'] ?? 0).toDouble(),
      date: (data['date'] as Timestamp?)?.toDate() ?? DateTime.now(),
      itemName: data['itemName'],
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
      'itemName': itemName,
      'paymentMethod': paymentMethod?.name,
      'notes': notes,
      'createdBy': createdBy,
      'createdAt': Timestamp.fromDate(createdAt),
      'isDeleted': isDeleted,
    };
  }

  bool get isCredit => type == TransactionType.credit;
  bool get isPayment => type == TransactionType.payment;
}
