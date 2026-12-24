import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hisaab_book/core/l10n/app_localizations.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/constants/enums.dart';
import '../../../core/utils/currency_helper.dart';
import '../../customers/data/customer_repository.dart';
import '../../suppliers/data/supplier_repository.dart';
import '../../daily_report/data/report_controller.dart';

class ReportsScreen extends ConsumerWidget {
  const ReportsScreen({super.key});

  Future<void> _selectCustomRange(BuildContext context, WidgetRef ref) async {
    final currentFilter = ref.read(reportFilterProvider);
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      initialDateRange: DateTimeRange(
        start: currentFilter.start,
        end: currentFilter.end,
      ),
    );
    if (range != null) {
      ref
          .read(reportFilterProvider.notifier)
          .changeCustomRange(range.start, range.end);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final customers = ref.watch(customersStreamProvider);
    final suppliers = ref.watch(suppliersStreamProvider);
    final filter = ref.watch(reportFilterProvider);
    final summaryAsync = ref.watch(reportSummaryProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.reportDashboard)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          // Period filter chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(children: [
              _FilterChip(label: l10n.today, selected: filter.period == ReportPeriod.today,
                onTap: () => ref.read(reportFilterProvider.notifier).changePeriod(ReportPeriod.today)),
              _FilterChip(label: l10n.thisWeek, selected: filter.period == ReportPeriod.thisWeek,
                onTap: () => ref.read(reportFilterProvider.notifier).changePeriod(ReportPeriod.thisWeek)),
              _FilterChip(label: l10n.thisMonth, selected: filter.period == ReportPeriod.thisMonth,
                onTap: () => ref.read(reportFilterProvider.notifier).changePeriod(ReportPeriod.thisMonth)),
              _FilterChip(label: l10n.lastMonth, selected: filter.period == ReportPeriod.lastMonth,
                onTap: () => ref.read(reportFilterProvider.notifier).changePeriod(ReportPeriod.lastMonth)),
              _FilterChip(label: l10n.customRange, selected: filter.period == ReportPeriod.custom,
                onTap: () => _selectCustomRange(context, ref)),
            ]),
          ),
          const SizedBox(height: 24),

          // Period Summary (period-aware aggregates)
          Text(
            l10n.periodSummary,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          summaryAsync.when(
            data: (summary) {
              return Column(children: [
                _ReportCard(icon: Icons.money_rounded, label: l10n.cashSales, value: CurrencyHelper.format(summary.cashSales), color: AppColors.success, isDark: isDark),
                _ReportCard(icon: Icons.qr_code_scanner_rounded, label: l10n.upiSales, value: CurrencyHelper.format(summary.upiSales), color: AppColors.info, isDark: isDark),
                _ReportCard(icon: Icons.trending_up, label: l10n.creditGiven, value: CurrencyHelper.format(summary.creditGiven), color: AppColors.danger, isDark: isDark),
                _ReportCard(icon: Icons.payments, label: l10n.creditRecovered, value: CurrencyHelper.format(summary.creditRecovered), color: AppColors.success, isDark: isDark),
                _ReportCard(icon: Icons.local_shipping, label: l10n.supplierPayments, value: CurrencyHelper.format(summary.supplierPayments), color: AppColors.warning, isDark: isDark),
                _ReportCard(icon: Icons.shopping_bag_rounded, label: l10n.inventoryPurchase, value: CurrencyHelper.format(summary.supplierPurchases), color: AppColors.accent, isDark: isDark),
                _ReportCard(icon: Icons.receipt_long_rounded, label: l10n.expenses, value: CurrencyHelper.format(summary.expenses), color: AppColors.primary, isDark: isDark),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: AppColors.primaryGradient),
                    borderRadius: BorderRadius.circular(16)),
                  child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    const Flexible(
                      child: Text('Net Position',
                          style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600)),
                    ),
                    const SizedBox(width: 12),
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          CurrencyHelper.format(summary.netCash),
                          maxLines: 1,
                          style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  ]),
                ),
              ]);
            },
            loading: () => const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: CircularProgressIndicator(),
              ),
            ),
            error: (e, _) => Text(l10n.error),
          ),

          const SizedBox(height: 28),

          // Current balances (not period-bound)
          Text(
            l10n.currentBalances,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          customers.when(
            data: (customerList) {
              final totalUdhaar = customerList.fold(0.0, (s, c) => s + c.outstandingBalance);
              final supplierDue = suppliers.whenOrNull(data: (list) => list.fold(0.0, (s, sup) => s + sup.outstandingAmount)) ?? 0.0;

              return Column(children: [
                _ReportCard(icon: Icons.account_balance_wallet, label: l10n.totalUdhaar, value: CurrencyHelper.format(totalUdhaar), color: AppColors.danger, isDark: isDark),
                _ReportCard(icon: Icons.warning_amber, label: l10n.supplierDue, value: CurrencyHelper.format(supplierDue), color: AppColors.accent, isDark: isDark),
              ]);
            },
            loading: () => const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: CircularProgressIndicator(),
              ),
            ),
            error: (e, _) => Text(l10n.error),
          ),
        ]),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label; final bool selected; final VoidCallback onTap;
  const _FilterChip({required this.label, required this.selected, required this.onTap});
  @override
  Widget build(BuildContext context) {
    return Padding(padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(label: Text(label), selected: selected, onSelected: (_) => onTap(),
        selectedColor: Theme.of(context).colorScheme.primary, labelStyle: TextStyle(color: selected ? Colors.white : null, fontWeight: FontWeight.w500)));
  }
}

class _ReportCard extends StatelessWidget {
  final IconData icon; final String label, value; final Color color; final bool isDark;
  const _ReportCard({required this.icon, required this.label, required this.value, required this.color, required this.isDark});
  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10), padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: isDark ? AppColors.cardDark : AppColors.cardLight, borderRadius: BorderRadius.circular(14),
        border: Border.all(color: isDark ? AppColors.dividerDark : AppColors.dividerLight)),
      child: Row(children: [
        Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(12)),
          child: Icon(icon, color: color, size: 22)),
        const SizedBox(width: 14),
        Expanded(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500))),
        const SizedBox(width: 8),
        Flexible(
          child: Text(value, maxLines: 1, overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: color)),
        ),
      ]),
    );
  }
}
