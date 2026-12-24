import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/enums.dart';
import '../../../core/utils/date_helper.dart';
import '../domain/report_summary.dart';
import '../domain/daily_report.dart';
import 'daily_report_repository.dart';
import '../../customers/data/customer_repository.dart';
import '../../suppliers/data/supplier_repository.dart';
import '../../expenses/data/expense_repository.dart';

/// State model for filtering reports
class ReportFilter {
  final ReportPeriod period;
  final DateTime date; // The active anchor date
  final DateTime? customStart;
  final DateTime? customEnd;

  const ReportFilter({
    required this.period,
    required this.date,
    this.customStart,
    this.customEnd,
  });

  ReportFilter copyWith({
    ReportPeriod? period,
    DateTime? date,
    DateTime? customStart,
    DateTime? customEnd,
  }) {
    return ReportFilter(
      period: period ?? this.period,
      date: date ?? this.date,
      customStart: customStart ?? this.customStart,
      customEnd: customEnd ?? this.customEnd,
    );
  }

  /// Get starting date of the selected range
  DateTime get start {
    switch (period) {
      case ReportPeriod.today:
        return DateHelper.startOfDay(date);
      case ReportPeriod.thisWeek:
        return DateHelper.startOfWeek(date);
      case ReportPeriod.thisMonth:
        return DateHelper.startOfMonth(date);
      case ReportPeriod.lastMonth:
        // Calculate start of last month relative to active anchor date
        final lastMonthDate = DateTime(date.year, date.month - 1, 1);
        return DateHelper.startOfMonth(lastMonthDate);
      case ReportPeriod.custom:
        return DateHelper.startOfDay(customStart ?? date);
    }
  }

  /// Get ending date of the selected range
  DateTime get end {
    switch (period) {
      case ReportPeriod.today:
        return DateHelper.endOfDay(date);
      case ReportPeriod.thisWeek:
        return DateHelper.endOfWeek(date);
      case ReportPeriod.thisMonth:
        return DateHelper.endOfMonth(date);
      case ReportPeriod.lastMonth:
        // Calculate end of last month relative to active anchor date
        final lastMonthDate = DateTime(date.year, date.month - 1, 1);
        return DateHelper.endOfMonth(lastMonthDate);
      case ReportPeriod.custom:
        return DateHelper.endOfDay(customEnd ?? date);
    }
  }
}

/// Notifier for managing report filters
class ReportFilterNotifier extends Notifier<ReportFilter> {
  @override
  ReportFilter build() {
    return ReportFilter(
      period: ReportPeriod.today,
      date: DateTime.now(),
    );
  }

  void changePeriod(ReportPeriod period) {
    state = state.copyWith(period: period);
  }

  void changeDate(DateTime date) {
    state = state.copyWith(date: date);
  }

  void changeCustomRange(DateTime start, DateTime end) {
    state = state.copyWith(
      period: ReportPeriod.custom,
      customStart: start,
      customEnd: end,
    );
  }
}

/// Provider for report filter state
final reportFilterProvider = NotifierProvider<ReportFilterNotifier, ReportFilter>(() {
  return ReportFilterNotifier();
});

/// Async notifier for loading financial summary aggregates
class ReportSummaryNotifier extends AsyncNotifier<ReportSummary> {
  @override
  FutureOr<ReportSummary> build() async {
    final filter = ref.watch(reportFilterProvider);
    final start = filter.start;
    final end = filter.end;

    final dailyReportRepo = ref.watch(dailyReportRepositoryProvider);
    final customerRepo = ref.watch(customerRepositoryProvider);
    final supplierRepo = ref.watch(supplierRepositoryProvider);
    final expenseRepo = ref.watch(expenseRepositoryProvider);

    // 1. Fetch sales reports (Cash / UPI) in range
    final reports = await dailyReportRepo.getReportsByRange(start, end);
    double cashSales = 0.0;
    double upiSales = 0.0;

    for (final r in reports) {
      cashSales += r.cashSales;
      upiSales += r.upiSales;
    }

    // 2. Fetch customer credit (Udhaar) given in range
    final creditGiven = await customerRepo.getCreditGivenByRange(start, end);

    // 3. Fetch customer credit recovery payments in range
    final creditRecovered = await customerRepo.getCreditRecoveryByRange(start, end);

    // 4. Fetch supplier payments made in range
    final supplierPayments = await supplierRepo.getSupplierPaymentsByRange(start, end);

    // Fetch supplier purchases made in range
    final supplierPurchases = await supplierRepo.getSupplierPurchasesByRange(start, end);

    // 5. Fetch expenses in range
    final expenses = await expenseRepo.getTotalExpenses(start, end);

    return ReportSummary(
      start: start,
      end: end,
      cashSales: cashSales,
      upiSales: upiSales,
      creditGiven: creditGiven,
      creditRecovered: creditRecovered,
      supplierPayments: supplierPayments,
      supplierPurchases: supplierPurchases,
      expenses: expenses,
    );
  }

  /// Saves manual daily Cash and UPI sales and updates the record
  Future<void> saveDailySales({
    required double cash,
    required double upi,
    required String createdBy,
  }) async {
    final filter = ref.read(reportFilterProvider);
    final dateKey = DateHelper.formatKey(filter.date);
    final dailyReportRepo = ref.read(dailyReportRepositoryProvider);
    final customerRepo = ref.read(customerRepositoryProvider);

    // Get existing report to make it additive
    final existingReports = await dailyReportRepo.getReportsByRange(filter.start, filter.end);
    final existingReport = existingReports.isNotEmpty ? existingReports.first : null;

    final double newCash = (existingReport?.cashSales ?? 0.0) + cash;
    final double newUpi = (existingReport?.upiSales ?? 0.0) + upi;

    // Get credit given on that day to sync up creditSales in the report
    final creditGiven = await customerRepo.getCreditGivenByRange(filter.start, filter.end);

    final report = DailyReport(
      id: dateKey,
      date: filter.date,
      cashSales: newCash,
      upiSales: newUpi,
      creditSales: creditGiven,
      totalSales: newCash + newUpi + creditGiven,
      createdBy: createdBy,
      updatedAt: DateTime.now(),
    );

    await dailyReportRepo.saveReport(report);

    // Update local state immediately to prevent visual lag
    final currentVal = state.value;
    if (currentVal != null) {
      state = AsyncValue.data(currentVal.copyWith(
        cashSales: newCash,
        upiSales: newUpi,
      ));
    }

    // Invalidate self for background refresh
    ref.invalidateSelf();
  }
}

/// Provider for report summary aggregate data
final reportSummaryProvider = AsyncNotifierProvider<ReportSummaryNotifier, ReportSummary>(() {
  return ReportSummaryNotifier();
});
