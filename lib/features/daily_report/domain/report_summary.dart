class ReportSummary {
  final DateTime start;
  final DateTime end;
  final double cashSales;
  final double upiSales;
  final double creditGiven;
  final double creditRecovered;
  final double supplierPayments;
  final double supplierPurchases;
  final double expenses;

  const ReportSummary({
    required this.start,
    required this.end,
    required this.cashSales,
    required this.upiSales,
    required this.creditGiven,
    required this.creditRecovered,
    required this.supplierPayments,
    required this.supplierPurchases,
    required this.expenses,
  });

  /// Cash Sales + UPI Sales + Credit (Udhaar) Given
  double get totalSales => cashSales + upiSales + creditGiven;

  /// (Cash Sales + UPI Sales + Recovery) - Supplier Payments - Expenses - Supplier Purchases
  double get netCash => (cashSales + upiSales + creditRecovered) - supplierPayments - expenses - supplierPurchases;

  ReportSummary copyWith({
    DateTime? start,
    DateTime? end,
    double? cashSales,
    double? upiSales,
    double? creditGiven,
    double? creditRecovered,
    double? supplierPayments,
    double? supplierPurchases,
    double? expenses,
  }) {
    return ReportSummary(
      start: start ?? this.start,
      end: end ?? this.end,
      cashSales: cashSales ?? this.cashSales,
      upiSales: upiSales ?? this.upiSales,
      creditGiven: creditGiven ?? this.creditGiven,
      creditRecovered: creditRecovered ?? this.creditRecovered,
      supplierPayments: supplierPayments ?? this.supplierPayments,
      supplierPurchases: supplierPurchases ?? this.supplierPurchases,
      expenses: expenses ?? this.expenses,
    );
  }
}
