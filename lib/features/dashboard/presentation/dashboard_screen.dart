import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hisaab_book/core/l10n/app_localizations.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/utils/currency_helper.dart';
import '../../customers/data/customer_repository.dart';
import '../../suppliers/data/supplier_repository.dart';
import '../../daily_report/data/daily_report_repository.dart';
import '../../../core/utils/date_helper.dart';

/// Dashboard home screen with summary cards
class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final customers = ref.watch(customersStreamProvider);
    final suppliers = ref.watch(suppliersStreamProvider);
    final todayReport = ref.watch(todayReportProvider);

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: AppColors.primaryGradient,
                ),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.menu_book_rounded,
                size: 20,
                color: Colors.white,
              ),
            ),
            const SizedBox(width: 12),
            Text(l10n.appName),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.search_rounded),
            onPressed: () => context.push('/search'),
          ),
          IconButton(
            icon: const Icon(Icons.notifications_outlined),
            onPressed: () {},
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(customersStreamProvider);
          ref.invalidate(suppliersStreamProvider);
          ref.invalidate(todayReportProvider);
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Greeting
              Text(
                DateHelper.friendlyDate(DateTime.now()),
                style: TextStyle(
                  fontSize: 14,
                  color: isDark
                      ? AppColors.textSecondaryDark
                      : AppColors.textSecondaryLight,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                l10n.tagline,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 20),

              // Summary Cards Grid
              customers.when(
                data: (customerList) {
                  final totalUdhaar = customerList.fold(
                    0.0,
                    (sum, c) => sum + c.outstandingBalance,
                  );
                  final pendingCount = customerList
                      .where((c) => c.outstandingBalance > 0)
                      .length;

                  final supplierDue = suppliers.whenOrNull(
                    data: (list) =>
                        list.fold(0.0, (sum, s) => sum + s.outstandingAmount),
                  ) ?? 0.0;

                  final todaySales = todayReport.whenOrNull(
                    data: (report) => report?.totalSales ?? 0.0,
                  ) ?? 0.0;

                  return Column(
                    children: [
                      // Top row - 2 large cards
                      Row(
                        children: [
                          Expanded(
                            child: _GradientCard(
                              gradient: AppColors.cardGradient1,
                              icon: Icons.account_balance_wallet_rounded,
                              label: l10n.totalUdhaar,
                              value: CurrencyHelper.format(totalUdhaar),
                              onTap: () => context.go('/customers'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _GradientCard(
                              gradient: AppColors.cardGradient2,
                              icon: Icons.trending_up_rounded,
                              label: l10n.todaysSales,
                              value: CurrencyHelper.format(todaySales),
                              onTap: () => context.go('/daily-report'),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      // Bottom row - 3 smaller cards
                      Row(
                        children: [
                          Expanded(
                            child: _SmallCard(
                              icon: Icons.warning_amber_rounded,
                              iconColor: AppColors.warning,
                              label: l10n.supplierDue,
                              value: CurrencyHelper.formatCompact(supplierDue),
                              isDark: isDark,
                              onTap: () => context.go('/suppliers'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _SmallCard(
                              icon: Icons.people_outline_rounded,
                              iconColor: AppColors.danger,
                              label: l10n.pendingCustomers,
                              value: pendingCount.toString(),
                              isDark: isDark,
                              onTap: () => context.go('/customers'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  );
                },
                loading: () => const _LoadingCards(),
                error: (e, _) => Center(child: Text(l10n.error)),
              ),

              const SizedBox(height: 28),

              // Quick Actions
              Text(
                l10n.quickActions,
                style: GoogleFonts.poppins(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: isDark
                      ? AppColors.textPrimaryDark
                      : AppColors.textPrimaryLight,
                ),
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _QuickAction(
                    icon: Icons.person_add_rounded,
                    label: l10n.addCustomer,
                    color: AppColors.primary,
                    isDark: isDark,
                    onTap: () => context.push('/customers/add'),
                  ),
                  _QuickAction(
                    icon: Icons.add_card_rounded,
                    label: l10n.addUdhaar,
                    color: AppColors.danger,
                    isDark: isDark,
                    onTap: () => context.go('/customers'),
                  ),
                  _QuickAction(
                    icon: Icons.receipt_long_rounded,
                    label: l10n.dailyReport,
                    color: AppColors.success,
                    isDark: isDark,
                    onTap: () => context.go('/daily-report'),
                  ),
                  _QuickAction(
                    icon: Icons.add_shopping_cart_rounded,
                    label: l10n.addExpense,
                    color: AppColors.warning,
                    isDark: isDark,
                    onTap: () => context.push('/expenses/add'),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Product & Pricing Quick Banner
              Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () => context.push('/products'),
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.cardDark : Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isDark ? AppColors.dividerDark : AppColors.dividerLight,
                      ),
                      boxShadow: isDark ? null : [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.05),
                          blurRadius: 10,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.inventory_2_rounded,
                          color: AppColors.primary,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.productsPricing,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: isDark
                                    ? AppColors.textPrimaryDark
                                    : AppColors.textPrimaryLight,
                              ),
                            ),
                            Text(
                              l10n.productsPricingSubtitle,
                              style: TextStyle(
                                fontSize: 12,
                                color: isDark
                                    ? AppColors.textSecondaryDark
                                    : AppColors.textSecondaryLight,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.chevron_right_rounded,
                        color: AppColors.primary,
                      ),
                    ],
                  ),
                ),
                ),
              ),

              const SizedBox(height: 28),

              // Recent Customers with Outstanding
              Text(
                l10n.pendingCustomers,
                style: GoogleFonts.poppins(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: isDark
                      ? AppColors.textPrimaryDark
                      : AppColors.textPrimaryLight,
                ),
              ),
              const SizedBox(height: 12),
              customers.when(
                data: (list) {
                  final pending = list
                      .where((c) => c.outstandingBalance > 0)
                      .toList()
                    ..sort((a, b) =>
                        b.outstandingBalance.compareTo(a.outstandingBalance));

                  if (pending.isEmpty) {
                    return Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: isDark ? AppColors.cardDark : AppColors.cardLight,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isDark
                              ? AppColors.dividerDark
                              : AppColors.dividerLight,
                        ),
                      ),
                      child: Center(
                        child: Column(
                          children: [
                            const Icon(
                              Icons.check_circle_outline_rounded,
                              size: 48,
                              color: AppColors.success,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              l10n.allClear,
                              style: TextStyle(
                                color: isDark
                                    ? AppColors.textSecondaryDark
                                    : AppColors.textSecondaryLight,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  return Column(
                    children: pending.take(5).map((customer) {
                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: Material(
                          color:
                              isDark ? AppColors.cardDark : AppColors.cardLight,
                          borderRadius: BorderRadius.circular(14),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: () =>
                                context.push('/customers/${customer.id}'),
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Row(
                                children: [
                                  CircleAvatar(
                                    radius: 22,
                                    backgroundColor:
                                        AppColors.primary.withValues(alpha: 0.12),
                                    child: Text(
                                      customer.initials,
                                      style: const TextStyle(
                                        color: AppColors.primary,
                                        fontWeight: FontWeight.w600,
                                        fontSize: 14,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                         Text(
                                           customer.nickname != null && customer.nickname!.isNotEmpty
                                               ? '${customer.name} (${customer.nickname})'
                                               : customer.name,
                                           style: const TextStyle(
                                             fontWeight: FontWeight.w600,
                                             fontSize: 15,
                                           ),
                                         ),
                                        if (customer.lastTransactionDate !=
                                            null)
                                          Text(
                                            DateHelper.timeAgo(
                                                customer.lastTransactionDate!),
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: isDark
                                                  ? AppColors.textTertiaryDark
                                                  : AppColors.textTertiaryLight,
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                  Text(
                                    CurrencyHelper.format(
                                        customer.outstandingBalance),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 15,
                                      color: AppColors.danger,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  );
                },
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => Text(l10n.error),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Gradient summary card
class _GradientCard extends StatelessWidget {
  final List<Color> gradient;
  final IconData icon;
  final String label;
  final String value;
  final VoidCallback? onTap;

  const _GradientCard({
    required this.gradient,
    required this.icon,
    required this.label,
    required this.value,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: gradient,
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: gradient[0].withValues(alpha: 0.4),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: Colors.white, size: 22),
            ),
            const SizedBox(height: 16),
            Text(
              value,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                color: Colors.white.withValues(alpha: 0.85),
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Small info card
class _SmallCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;
  final bool isDark;
  final VoidCallback? onTap;

  const _SmallCard({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
    required this.isDark,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isDark ? AppColors.cardDark : AppColors.cardLight,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isDark ? AppColors.dividerDark : AppColors.dividerLight,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: iconColor, size: 22),
            const SizedBox(height: 12),
            Text(
              value,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: isDark
                    ? AppColors.textSecondaryDark
                    : AppColors.textSecondaryLight,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Quick action button
class _QuickAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final bool isDark;
  final VoidCallback? onTap;

  const _QuickAction({
    required this.icon,
    required this.label,
    required this.color,
    required this.isDark,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: 76,
        child: Column(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: isDark
                    ? AppColors.textSecondaryDark
                    : AppColors.textSecondaryLight,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Loading placeholder for cards
class _LoadingCards extends StatelessWidget {
  const _LoadingCards();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Container(
                height: 140,
                decoration: BoxDecoration(
                  color: Colors.grey.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Container(
                height: 140,
                decoration: BoxDecoration(
                  color: Colors.grey.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: Container(
                height: 100,
                decoration: BoxDecoration(
                  color: Colors.grey.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Container(
                height: 100,
                decoration: BoxDecoration(
                  color: Colors.grey.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
