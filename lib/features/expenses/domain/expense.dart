import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/constants/enums.dart';

/// Expense entity for tracking miscellaneous expenses
class Expense {
  final String id;
  final double amount;
  final ExpenseCategory category;
  final DateTime date;
  final String? notes;
  final String createdBy;
  final DateTime createdAt;
  final bool isDeleted;

  const Expense({
    required this.id,
    required this.amount,
    required this.category,
    required this.date,
    this.notes,
    required this.createdBy,
    required this.createdAt,
    this.isDeleted = false,
  });

  factory Expense.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Expense(
      id: doc.id,
      amount: (data['amount'] ?? 0).toDouble(),
      category: ExpenseCategory.values.firstWhere(
        (c) => c.name == data['category'],
        orElse: () => ExpenseCategory.miscellaneous,
      ),
      date: (data['date'] as Timestamp?)?.toDate() ?? DateTime.now(),
      notes: data['notes'],
      createdBy: data['createdBy'] ?? '',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      isDeleted: data['isDeleted'] ?? false,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'amount': amount,
      'category': category.name,
      'date': Timestamp.fromDate(date),
      'notes': notes,
      'createdBy': createdBy,
      'createdAt': Timestamp.fromDate(createdAt),
      'isDeleted': isDeleted,
    };
  }
}
