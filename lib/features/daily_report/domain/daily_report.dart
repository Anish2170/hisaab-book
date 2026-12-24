import 'package:cloud_firestore/cloud_firestore.dart';

/// Daily business report entity
class DailyReport {
  final String id; // Date string: "2026-06-12"
  final DateTime date;
  final double cashSales;
  final double upiSales;
  final double creditSales;
  final double totalSales;
  final String? createdBy;
  final DateTime updatedAt;

  const DailyReport({
    required this.id,
    required this.date,
    this.cashSales = 0,
    this.upiSales = 0,
    this.creditSales = 0,
    this.totalSales = 0,
    this.createdBy,
    required this.updatedAt,
  });

  factory DailyReport.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return DailyReport(
      id: doc.id,
      date: (data['date'] as Timestamp?)?.toDate() ?? DateTime.now(),
      cashSales: (data['cashSales'] ?? 0).toDouble(),
      upiSales: (data['upiSales'] ?? 0).toDouble(),
      creditSales: (data['creditSales'] ?? 0).toDouble(),
      totalSales: (data['totalSales'] ?? 0).toDouble(),
      createdBy: data['createdBy'],
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'date': Timestamp.fromDate(date),
      'cashSales': cashSales,
      'upiSales': upiSales,
      'creditSales': creditSales,
      'totalSales': cashSales + upiSales + creditSales,
      'createdBy': createdBy,
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  DailyReport copyWith({
    double? cashSales,
    double? upiSales,
    double? creditSales,
    String? createdBy,
    DateTime? updatedAt,
  }) {
    final newCash = cashSales ?? this.cashSales;
    final newUpi = upiSales ?? this.upiSales;
    final newCredit = creditSales ?? this.creditSales;
    return DailyReport(
      id: id,
      date: date,
      cashSales: newCash,
      upiSales: newUpi,
      creditSales: newCredit,
      totalSales: newCash + newUpi + newCredit,
      createdBy: createdBy ?? this.createdBy,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
