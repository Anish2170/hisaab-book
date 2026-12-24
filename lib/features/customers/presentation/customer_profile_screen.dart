import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hisaab_book/core/l10n/app_localizations.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/utils/currency_helper.dart';
import '../../../core/utils/date_helper.dart';
import '../../../core/utils/ux_helper.dart';
import '../../../core/constants/enums.dart';
import '../../auth/data/auth_repository.dart';
import '../data/customer_repository.dart';
import '../domain/customer_transaction.dart';

/// Customer profile screen showing full details and transaction history
class CustomerProfileScreen extends ConsumerWidget {
  final String customerId;

  const CustomerProfileScreen({super.key, required this.customerId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final customerAsync = ref.watch(customerStreamProvider(customerId));
    final transactionsAsync =
        ref.watch(customerTransactionsProvider(customerId));

    return customerAsync.when(
      data: (customer) {
        if (customer == null) {
          return Scaffold(
            appBar: AppBar(),
            body: Center(child: Text(l10n.customerNotFound)),
          );
        }

        return Scaffold(
          body: CustomScrollView(
            slivers: [
              // Profile Header
              SliverAppBar(
                expandedHeight: 220,
                pinned: true,
                systemOverlayStyle: SystemUiOverlayStyle.light,
                flexibleSpace: FlexibleSpaceBar(
                  background: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: customer.riskStatus == RiskStatus.high
                            ? AppColors.dangerGradient
                            : customer.riskStatus == RiskStatus.medium
                                ? [AppColors.warning, AppColors.accent]
                                : AppColors.primaryGradient,
                      ),
                    ),
                    // Dark scrim so the white header text stays readable on
                    // every gradient in the palette.
                    foregroundDecoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withValues(alpha: 0.35),
                          Colors.black.withValues(alpha: 0.0),
                        ],
                      ),
                    ),
                    child: SafeArea(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 60, 20, 20),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                CircleAvatar(
                                  radius: 30,
                                  backgroundColor:
                                      Colors.white.withValues(alpha: 0.2),
                                  child: Text(
                                    customer.initials,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 22,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 16),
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
                                          color: Colors.white,
                                          fontSize: 22,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      if (customer.mobile != null)
                                        Text(
                                          customer.mobile!,
                                          style: TextStyle(
                                            color: Colors.white
                                                .withValues(alpha: 0.85),
                                            fontSize: 14,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                                Text(
                                  switch (customer.riskStatus) {
                                    RiskStatus.safe => l10n.safe,
                                    RiskStatus.medium => l10n.mediumRisk,
                                    RiskStatus.high => l10n.highRisk,
                                  },
                                  style: TextStyle(
                                    color:
                                        Colors.white.withValues(alpha: 0.9),
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                actions: [
                  IconButton(
                    icon: const Icon(Icons.edit_outlined, color: Colors.white),
                    onPressed: () =>
                        context.push('/customers/$customerId/edit'),
                  ),
                  PopupMenuButton<String>(
                    iconColor: Colors.white,
                    onSelected: (value) async {
                      if (value == 'delete') {
                        final confirmed = await showDialog<bool>(
                          context: context,
                          builder: (ctx) => AlertDialog(
                            title: Text(l10n.deleteConfirmTitle),
                            content: Text(l10n.deleteConfirmMessage),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(ctx, false),
                                child: Text(l10n.cancel),
                              ),
                              ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.danger,
                                ),
                                onPressed: () => Navigator.pop(ctx, true),
                                child: Text(l10n.delete,
                                    style:
                                        const TextStyle(color: Colors.white)),
                              ),
                            ],
                          ),
                        );
                        if (confirmed == true && context.mounted) {
                          final navigator = Navigator.of(context);
                          try {
                            await ref
                                .read(customerRepositoryProvider)
                                .deleteCustomer(
                                  customerId,
                                  ref
                                          .read(authRepositoryProvider)
                                          .currentUserId ??
                                      '',
                                );
                            navigator.pop();
                            if (navigator.mounted) {
                              SuccessDialog.show(
                                navigator.context,
                                message: l10n.deleteSuccess,
                                color: AppColors.danger,
                              );
                            }
                          } catch (_) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text(l10n.error)),
                              );
                            }
                          }
                        }
                      } else if (value == 'set_limit') {
                        _showCreditLimitDialog(context, ref, customer.creditLimit);
                      }
                    },
                    itemBuilder: (_) => [
                      PopupMenuItem(
                        value: 'set_limit',
                        child: Row(
                          children: [
                            const Icon(Icons.shield_outlined, size: 18),
                            const SizedBox(width: 8),
                            Text(l10n.setCreditLimit),
                          ],
                        ),
                      ),
                      PopupMenuItem(
                        value: 'delete',
                        child: Row(
                          children: [
                            const Icon(Icons.delete_outline,
                                size: 18, color: AppColors.danger),
                            const SizedBox(width: 8),
                            Text(l10n.delete,
                                style:
                                    const TextStyle(color: AppColors.danger)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),

              // Balance Cards
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      // Balance summary row
                      Row(
                        children: [
                          Expanded(
                            child: _BalanceCard(
                              label: l10n.totalOutstanding,
                              value: CurrencyHelper.format(
                                  customer.outstandingBalance),
                              color: AppColors.danger,
                              isDark: isDark,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _BalanceCard(
                              label: l10n.totalPaid,
                              value:
                                  CurrencyHelper.format(customer.totalPaid),
                              color: AppColors.success,
                              isDark: isDark,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _BalanceCard(
                              label: l10n.totalCredit,
                              value: CurrencyHelper.format(
                                  customer.totalCredit),
                              color: AppColors.info,
                              isDark: isDark,
                            ),
                          ),
                        ],
                      ),

                      // Credit limit warning
                      if (customer.isOverCreditLimit) ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.dangerSurface,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                                color: AppColors.danger.withValues(alpha: 0.3)),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.warning_amber_rounded,
                                  color: AppColors.danger, size: 20),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  l10n.creditLimitWarning,
                                  style: const TextStyle(
                                    color: AppColors.danger,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],

                      const SizedBox(height: 16),

                      // Action Buttons
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: () => context
                                  .push('/customers/$customerId/add-udhaar'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.danger,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 14),
                              ),
                              icon: const Icon(Icons.add, color: Colors.white, size: 18),
                              label: Text(l10n.addUdhaar,
                                  style: const TextStyle(color: Colors.white)),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: () => context.push(
                                  '/customers/$customerId/record-payment'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.success,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 14),
                              ),
                              icon: const Icon(Icons.payments_outlined,
                                  color: Colors.white, size: 18),
                              label: Text(l10n.recordPayment,
                                  style: const TextStyle(color: Colors.white)),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 24),

                      // Transaction History Header
                      Text(
                        l10n.transactionHistory,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Transaction Timeline
              transactionsAsync.when(
                data: (transactions) {
                  if (transactions.isEmpty) {
                    return SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.all(40),
                        child: Center(
                          child: Text(
                            l10n.noTransactions,
                            style: TextStyle(
                              color: isDark
                                  ? AppColors.textSecondaryDark
                                  : AppColors.textSecondaryLight,
                            ),
                          ),
                        ),
                      ),
                    );
                  }

                  return SliverPadding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (context, index) {
                          final txn = transactions[index];
                          final isLast = index == transactions.length - 1;
                          return _TransactionTimelineItem(
                            transaction: txn,
                            isLast: isLast,
                            isDark: isDark,
                          );
                        },
                        childCount: transactions.length,
                      ),
                    ),
                  );
                },
                loading: () => const SliverToBoxAdapter(
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (e, _) => SliverToBoxAdapter(
                  child: Center(child: Text(l10n.error)),
                ),
              ),

              const SliverPadding(padding: EdgeInsets.only(bottom: 40)),
            ],
          ),
        );
      },
      loading: () => Scaffold(
        appBar: AppBar(),
        body: const Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => Scaffold(
        appBar: AppBar(),
        body: Center(child: Text(l10n.error)),
      ),
    );
  }

  void _showCreditLimitDialog(
    BuildContext context,
    WidgetRef ref,
    double? currentLimit,
  ) {
    final l10n = AppLocalizations.of(context)!;
    final controller = TextEditingController(
      text: currentLimit?.toStringAsFixed(0) ?? '',
    );

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.setCreditLimit),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: InputDecoration(
            labelText: l10n.amount,
            prefixText: '₹ ',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l10n.cancel),
          ),
          ElevatedButton(
            onPressed: () async {
              final text = controller.text.trim();
              final amount = double.tryParse(text);
              if (amount == null || amount <= 0) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(l10n.enterValidAmount)),
                  );
                }
                return;
              }
              try {
                await ref
                    .read(customerRepositoryProvider)
                    .setCreditLimit(customerId, amount);
                if (ctx.mounted) Navigator.pop(ctx);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(l10n.creditLimitSaved)),
                  );
                }
              } catch (_) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(l10n.error)),
                  );
                }
              }
            },
            child: Text(l10n.save),
          ),
        ],
      ),
    ).whenComplete(controller.dispose);
  }
}

class _BalanceCard extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final bool isDark;

  const _BalanceCard({
    required this.label,
    required this.value,
    required this.color,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 10,
              color: isDark
                  ? AppColors.textSecondaryDark
                  : AppColors.textSecondaryLight,
            ),
          ),
        ],
      ),
    );
  }
}

class _TransactionTimelineItem extends StatelessWidget {
  final CustomerTransaction transaction;
  final bool isLast;
  final bool isDark;

  const _TransactionTimelineItem({
    required this.transaction,
    required this.isLast,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isCredit = transaction.isCredit;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Timeline Line
          SizedBox(
            width: 40,
            child: Column(
              children: [
                Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: isCredit ? AppColors.danger : AppColors.success,
                    shape: BoxShape.circle,
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      color: isDark
                          ? AppColors.dividerDark
                          : AppColors.dividerLight,
                    ),
                  ),
              ],
            ),
          ),

          // Content
          Expanded(
            child: Container(
              margin: const EdgeInsets.only(bottom: 16),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: isDark ? AppColors.cardDark : AppColors.cardLight,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isDark
                      ? AppColors.dividerDark
                      : AppColors.dividerLight,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: (isCredit
                                  ? AppColors.danger
                                  : AppColors.success)
                              .withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          isCredit ? '+ ${l10n.udhaar}' : '- ${l10n.payment}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: isCredit
                                ? AppColors.danger
                                : AppColors.success,
                          ),
                        ),
                      ),
                      Text(
                        DateHelper.format(transaction.date),
                        style: TextStyle(
                          fontSize: 12,
                          color: isDark
                              ? AppColors.textTertiaryDark
                              : AppColors.textTertiaryLight,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${isCredit ? '+' : '-'} ${CurrencyHelper.format(transaction.amount)}',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: isCredit ? AppColors.danger : AppColors.success,
                    ),
                  ),
                  if (transaction.itemName != null &&
                      transaction.itemName!.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      transaction.itemName!,
                      style: TextStyle(
                        fontSize: 13,
                        color: isDark
                            ? AppColors.textSecondaryDark
                            : AppColors.textSecondaryLight,
                      ),
                    ),
                  ],
                  if (transaction.paymentMethod != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      '${transaction.paymentMethod!.icon} ${switch (transaction.paymentMethod!) {
                        PaymentMethod.cash => l10n.cash,
                        PaymentMethod.upi => l10n.upi,
                        PaymentMethod.bankTransfer => l10n.bankTransfer,
                        PaymentMethod.other => l10n.other,
                      }}',
                      style: TextStyle(
                        fontSize: 12,
                        color: isDark
                            ? AppColors.textTertiaryDark
                            : AppColors.textTertiaryLight,
                      ),
                    ),
                  ],
                  if (transaction.notes != null &&
                      transaction.notes!.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      transaction.notes!,
                      style: TextStyle(
                        fontSize: 12,
                        fontStyle: FontStyle.italic,
                        color: isDark
                            ? AppColors.textTertiaryDark
                            : AppColors.textTertiaryLight,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
