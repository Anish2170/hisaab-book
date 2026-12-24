import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hisaab_book/core/l10n/app_localizations.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/constants/enums.dart';
import '../../../core/utils/currency_helper.dart';
import '../../../core/utils/date_helper.dart';
import '../../../core/utils/ux_helper.dart';
import '../../auth/data/auth_repository.dart';
import '../data/report_controller.dart';
import '../domain/report_summary.dart';

class DailyReportScreen extends ConsumerStatefulWidget {
  const DailyReportScreen({super.key});

  @override
  ConsumerState<DailyReportScreen> createState() => _DailyReportScreenState();
}

class _DailyReportScreenState extends ConsumerState<DailyReportScreen> {
  final _formKey = GlobalKey<FormState>();
  final _cashController = TextEditingController();
  final _upiController = TextEditingController();
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.invalidate(reportSummaryProvider);
    });
  }

  @override
  void dispose() {
    _cashController.dispose();
    _upiController.dispose();
    super.dispose();
  }

  /// Format date range label for the header
  String _formatRangeLabel(ReportFilter filter, AppLocalizations l10n) {
    switch (filter.period) {
      case ReportPeriod.today:
        return DateHelper.friendlyDate(filter.date);
      case ReportPeriod.thisWeek:
        final start = filter.start;
        final end = filter.end;
        return '${start.day} ${_getMonthName(start.month)} - ${end.day} ${_getMonthName(end.month)} ${end.year}';
      case ReportPeriod.thisMonth:
        return '${_getMonthName(filter.date.month)} ${filter.date.year}';
      case ReportPeriod.lastMonth:
        final lastMonthDate = DateTime(filter.date.year, filter.date.month - 1, 1);
        return '${_getMonthName(lastMonthDate.month)} ${lastMonthDate.year}';
      case ReportPeriod.custom:
        final start = filter.start;
        final end = filter.end;
        return '${DateHelper.formatShort(start)} - ${DateHelper.formatShort(end)} ${end.year}';
    }
  }

  String _getMonthName(int month) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return months[month - 1];
  }

  void _navigateRange(int offset, ReportFilter filter) {
    final notifier = ref.read(reportFilterProvider.notifier);
    switch (filter.period) {
      case ReportPeriod.today:
        notifier.changeDate(filter.date.add(Duration(days: offset)));
        break;
      case ReportPeriod.thisWeek:
        notifier.changeDate(filter.date.add(Duration(days: offset * 7)));
        break;
      case ReportPeriod.thisMonth:
        notifier.changeDate(DateTime(filter.date.year, filter.date.month + offset, 1));
        break;
      case ReportPeriod.lastMonth:
        notifier.changeDate(DateTime(filter.date.year, filter.date.month + offset, 1));
        break;
      case ReportPeriod.custom:
        // Do nothing for custom range navigation
        break;
    }
  }

  Future<void> _selectCustomRange(BuildContext context) async {
    final currentFilter = ref.read(reportFilterProvider);
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      initialDateRange: DateTimeRange(
        start: currentFilter.start,
        end: currentFilter.end,
      ),
    );
    if (picked != null) {
      ref.read(reportFilterProvider.notifier).changeCustomRange(picked.start, picked.end);
    }
  }

  Future<void> _selectSingleDate(BuildContext context) async {
    final currentFilter = ref.read(reportFilterProvider);
    final picked = await showDatePicker(
      context: context,
      initialDate: currentFilter.date,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      ref.read(reportFilterProvider.notifier).changeDate(picked);
    }
  }

  Future<void> _handleSave() async {
    final l10n = AppLocalizations.of(context)!;
    if (!_formKey.currentState!.validate()) return;

    final cash = double.tryParse(_cashController.text.trim()) ?? 0.0;
    final upi = double.tryParse(_upiController.text.trim()) ?? 0.0;
    final userId = ref.read(authRepositoryProvider).currentUserId ?? '';

    setState(() => _isSaving = true);
    try {
      await ref.read(reportSummaryProvider.notifier).saveDailySales(
        cash: cash,
        upi: upi,
        createdBy: userId,
      );
      if (!mounted) return;
      SuccessDialog.show(context, message: l10n.reportSaved);
      _cashController.clear();
      _upiController.clear();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.error)));
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final filter = ref.watch(reportFilterProvider);
    final summaryAsync = ref.watch(reportSummaryProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.dailyReport),
      ),
      body: summaryAsync.when(
        data: (summary) => RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(reportSummaryProvider);
            try {
              await ref.read(reportSummaryProvider.future);
            } catch (_) {}
          },
          child: _buildContent(context, filter, summary, l10n, isDark),
        ),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text('${l10n.error}: $err'),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => ref.invalidate(reportSummaryProvider),
                child: Text(l10n.retry),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    ReportFilter filter,
    ReportSummary summary,
    AppLocalizations l10n,
    bool isDark,
  ) {
    final isSingleDay = filter.period == ReportPeriod.today;

    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 1. Period Selector (Chips)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _buildPeriodChip(l10n.today, ReportPeriod.today, filter),
                _buildPeriodChip(l10n.weekly, ReportPeriod.thisWeek, filter),
                _buildPeriodChip(l10n.monthly, ReportPeriod.thisMonth, filter),
                _buildPeriodChip(l10n.customRange, ReportPeriod.custom, filter),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // 2. Date Switcher / Range display
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            decoration: BoxDecoration(
              color: isDark ? AppColors.cardDark : Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: isDark ? AppColors.dividerDark : AppColors.dividerLight),
            ),
            child: Row(
              children: [
                // Back Button
                IconButton(
                  icon: const Icon(Icons.chevron_left_rounded, size: 28),
                  onPressed: filter.period == ReportPeriod.custom
                      ? null
                      : () => _navigateRange(-1, filter),
                ),
                // Display text with picker
                Expanded(
                  child: Center(
                    child: GestureDetector(
                      onTap: () {
                        if (filter.period == ReportPeriod.custom) {
                          _selectCustomRange(context);
                        } else if (filter.period == ReportPeriod.today) {
                          _selectSingleDate(context);
                        }
                      },
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            filter.period == ReportPeriod.custom
                                ? Icons.date_range_rounded
                                : Icons.calendar_today_rounded,
                            size: 18,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              _formatRangeLabel(filter, l10n),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.poppins(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                // Forward Button
                IconButton(
                  icon: const Icon(Icons.chevron_right_rounded, size: 28),
                  onPressed: filter.period == ReportPeriod.custom
                      ? null
                      : () {
                          // Prevent navigating into the future
                          final nextStart = filter.period == ReportPeriod.today
                              ? filter.date.add(const Duration(days: 1))
                              : filter.period == ReportPeriod.thisWeek
                                  ? filter.date.add(const Duration(days: 7))
                                  : DateTime(filter.date.year, filter.date.month + 1, 1);
                          if (nextStart.isAfter(DateTime.now())) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(l10n.noFutureDates)),
                            );
                            return;
                          }
                          _navigateRange(1, filter);
                        },
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // 3. Cash Position Banner
          _buildNetCashBanner(summary, l10n, isDark),
          const SizedBox(height: 20),

          // 4. Manual Entry Panel (Only active on single day)
          if (isSingleDay) ...[
            _buildManualSalesCard(l10n, isDark),
            const SizedBox(height: 20),
          ],

          // 5. Aggregate Summary Cards Grid
          Text(
            l10n.salesSummary,
            style: GoogleFonts.poppins(
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),

          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.45,
            children: [
              _buildMetricCard(
                icon: Icons.money_rounded,
                label: l10n.cashSales,
                value: summary.cashSales,
                color: AppColors.success,
                isDark: isDark,
              ),
              _buildMetricCard(
                icon: Icons.qr_code_scanner_rounded,
                label: l10n.upiSales,
                value: summary.upiSales,
                color: AppColors.info,
                isDark: isDark,
              ),
              _buildMetricCard(
                icon: Icons.trending_up_rounded,
                label: l10n.creditGiven,
                value: summary.creditGiven,
                color: AppColors.danger,
                isDark: isDark,
              ),
              _buildMetricCard(
                icon: Icons.payments_rounded,
                label: l10n.creditRecovered,
                value: summary.creditRecovered,
                color: AppColors.success,
                isDark: isDark,
              ),
              _buildMetricCard(
                icon: Icons.local_shipping_rounded,
                label: l10n.supplierPayments,
                value: summary.supplierPayments,
                color: AppColors.warning,
                isDark: isDark,
              ),
              _buildMetricCard(
                icon: Icons.shopping_bag_rounded,
                label: l10n.inventoryPurchase,
                value: summary.supplierPurchases,
                color: AppColors.accent,
                isDark: isDark,
              ),
              _buildMetricCard(
                icon: Icons.receipt_long_rounded,
                label: l10n.expenses,
                value: summary.expenses,
                color: AppColors.primary,
                isDark: isDark,
              ),
              _buildMetricCard(
                icon: Icons.functions_rounded,
                label: l10n.totalSales,
                value: summary.totalSales,
                color: AppColors.success,
                isDark: isDark,
              ),
            ],
          ),
          const SizedBox(height: 32),

          // 6. Action Button (Only active when editing single day)
          if (isSingleDay)
            SizedBox(
              height: 52,
              child: ElevatedButton(
                onPressed: _isSaving ? null : _handleSave,
                child: _isSaving
                    ? Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Text(l10n.saving),
                        ],
                      )
                    : Text(l10n.save),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildPeriodChip(String label, ReportPeriod period, ReportFilter currentFilter) {
    final selected = currentFilter.period == period;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) {
          ref.read(reportFilterProvider.notifier).changePeriod(period);
          if (period == ReportPeriod.custom) {
            _selectCustomRange(context);
          }
        },
        selectedColor: Theme.of(context).colorScheme.primary,
        labelStyle: TextStyle(
          color: selected ? Colors.white : null,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildNetCashBanner(ReportSummary summary, AppLocalizations l10n, bool isDark) {
    final netCash = summary.netCash;
    final isPositive = netCash >= 0;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isPositive
              ? AppColors.successGradient
              : AppColors.dangerGradient,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: (isPositive ? AppColors.success : AppColors.danger).withValues(alpha: 0.3),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.netCash,
                  style: GoogleFonts.poppins(
                    color: Colors.white70,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    CurrencyHelper.format(netCash),
                    maxLines: 1,
                    style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  l10n.totalSales,
                  style: GoogleFonts.poppins(
                    color: Colors.white70,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    CurrencyHelper.format(summary.totalSales),
                    maxLines: 1,
                    style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildManualSalesCard(AppLocalizations l10n, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: isDark ? AppColors.dividerDark : AppColors.dividerLight),
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.enterManualSales,
              style: GoogleFonts.poppins(
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _cashController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: l10n.cashSales,
                      prefixText: '₹ ',
                      prefixStyle: GoogleFonts.poppins(fontWeight: FontWeight.w500),
                    ),
                    validator: (v) {
                      if (v != null && v.trim().isNotEmpty && double.tryParse(v.trim()) == null) {
                        return l10n.invalidAmount;
                      }
                      return null;
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _upiController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: l10n.upiSales,
                      prefixText: '₹ ',
                      prefixStyle: GoogleFonts.poppins(fontWeight: FontWeight.w500),
                    ),
                    validator: (v) {
                      if (v != null && v.trim().isNotEmpty && double.tryParse(v.trim()) == null) {
                        return l10n.invalidAmount;
                      }
                      return null;
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetricCard({
    required IconData icon,
    required String label,
    required double value,
    required Color color,
    required bool isDark,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isDark ? AppColors.dividerDark : AppColors.dividerLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                  ),
                ),
              ),
            ],
          ),
          Text(
            CurrencyHelper.format(value),
            style: GoogleFonts.poppins(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
            ),
          ),
        ],
      ),
    );
  }
}
