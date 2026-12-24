import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hisaab_book/core/l10n/app_localizations.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/utils/currency_helper.dart';
import '../../../core/utils/date_helper.dart';
import '../../../core/utils/ux_helper.dart';
import '../../auth/data/auth_repository.dart';
import '../data/supplier_repository.dart';

/// Supplier profile screen
class SupplierProfileScreen extends ConsumerWidget {
  final String supplierId;
  const SupplierProfileScreen({super.key, required this.supplierId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final supplierAsync = ref.watch(supplierStreamProvider(supplierId));
    final txnAsync = ref.watch(supplierTransactionsProvider(supplierId));

    return supplierAsync.when(
      data: (supplier) {
        if (supplier == null) {
          return Scaffold(appBar: AppBar(), body: Center(child: Text(l10n.supplierNotFound)));
        }
        return Scaffold(
          body: CustomScrollView(
            slivers: [
              SliverAppBar(
                expandedHeight: 200,
                pinned: true,
                systemOverlayStyle: SystemUiOverlayStyle.light,
                flexibleSpace: FlexibleSpaceBar(
                  background: Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: AppColors.accentGradient,
                      ),
                    ),
                    // Dark scrim so the white header text stays readable on
                    // the amber gradient.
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
                            Row(children: [
                              CircleAvatar(
                                radius: 28,
                                backgroundColor: Colors.white.withValues(alpha: 0.2),
                                child: Text(supplier.initials,
                                    style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w700)),
                              ),
                              const SizedBox(width: 14),
                              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                  Text(
                                    supplier.nickname != null && supplier.nickname!.isNotEmpty
                                        ? '${supplier.name} (${supplier.nickname})'
                                        : supplier.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700),
                                  ),
                                if (supplier.contactNumber != null)
                                  Text(supplier.contactNumber!, style: TextStyle(color: Colors.white.withValues(alpha: 0.85))),
                              ])),
                            ]),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                actions: [
                  IconButton(icon: const Icon(Icons.edit_outlined, color: Colors.white), onPressed: () => context.push('/suppliers/$supplierId/edit')),
                  IconButton(
                    icon: const Icon(Icons.delete_outline, color: Colors.white),
                    onPressed: () async {
                      final confirmed = await showDialog<bool>(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          title: Text(l10n.deleteConfirmTitle),
                          content: Text(l10n.deleteConfirmMessage),
                          actions: [
                            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(l10n.cancel)),
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger),
                              onPressed: () => Navigator.pop(ctx, true),
                              child: Text(l10n.delete, style: const TextStyle(color: Colors.white)),
                            ),
                          ],
                        ),
                      );
                      if (confirmed == true && context.mounted) {
                        final navigator = Navigator.of(context);
                        try {
                          await ref
                              .read(supplierRepositoryProvider)
                              .deleteSupplier(
                                supplierId,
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
                    },
                  ),
                ],
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(children: [
                    Row(children: [
                      Expanded(child: _InfoCard(label: l10n.totalPayable, value: CurrencyHelper.format(supplier.totalPayable), color: AppColors.warning, isDark: isDark)),
                      const SizedBox(width: 12),
                      Expanded(child: _InfoCard(label: l10n.totalPaid, value: CurrencyHelper.format(supplier.totalPaid), color: AppColors.success, isDark: isDark)),
                      const SizedBox(width: 12),
                      Expanded(child: _InfoCard(label: l10n.outstandingAmount, value: CurrencyHelper.format(supplier.outstandingAmount), color: AppColors.danger, isDark: isDark)),
                    ]),
                    const SizedBox(height: 16),
                    Row(children: [
                      Expanded(child: ElevatedButton.icon(
                        onPressed: () => context.push('/suppliers/$supplierId/add-purchase'),
                        style: ElevatedButton.styleFrom(backgroundColor: AppColors.warning, padding: const EdgeInsets.symmetric(vertical: 14)),
                        icon: const Icon(Icons.add_shopping_cart, color: Colors.white, size: 18),
                        label: Text(l10n.addPurchase, style: const TextStyle(color: Colors.white)),
                      )),
                      const SizedBox(width: 12),
                      Expanded(child: ElevatedButton.icon(
                        onPressed: () => context.push('/suppliers/$supplierId/record-payment'),
                        style: ElevatedButton.styleFrom(backgroundColor: AppColors.success, padding: const EdgeInsets.symmetric(vertical: 14)),
                        icon: const Icon(Icons.payments_outlined, color: Colors.white, size: 18),
                        label: Text(l10n.recordPayment, style: const TextStyle(color: Colors.white)),
                      )),
                    ]),
                    const SizedBox(height: 24),
                    Align(alignment: Alignment.centerLeft, child: Text(l10n.transactionHistory, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600))),
                  ]),
                ),
              ),
              txnAsync.when(
                data: (transactions) {
                  if (transactions.isEmpty) {
                    return SliverToBoxAdapter(child: Padding(padding: const EdgeInsets.all(40), child: Center(child: Text(l10n.noTransactions))));
                  }
                  return SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    sliver: SliverList(delegate: SliverChildBuilderDelegate((context, index) {
                      final txn = transactions[index];
                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: isDark ? AppColors.cardDark : AppColors.cardLight,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: isDark ? AppColors.dividerDark : AppColors.dividerLight),
                        ),
                        child: Row(children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: (txn.isPurchase ? AppColors.warning : AppColors.success).withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(txn.isPurchase ? Icons.shopping_cart_outlined : Icons.payments_outlined,
                                color: txn.isPurchase ? AppColors.warning : AppColors.success, size: 20),
                          ),
                          const SizedBox(width: 12),
                          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(txn.isPurchase ? l10n.purchase : l10n.payment, style: const TextStyle(fontWeight: FontWeight.w600)),
                            if (txn.description != null) Text(txn.description!, style: TextStyle(fontSize: 12, color: isDark ? AppColors.textTertiaryDark : AppColors.textTertiaryLight)),
                            Text(DateHelper.format(txn.date), style: TextStyle(fontSize: 12, color: isDark ? AppColors.textTertiaryDark : AppColors.textTertiaryLight)),
                          ])),
                          Text(
                            '${txn.isPurchase ? '+' : '-'} ${CurrencyHelper.format(txn.amount)}',
                            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: txn.isPurchase ? AppColors.warning : AppColors.success),
                          ),
                        ]),
                      );
                    }, childCount: transactions.length)),
                  );
                },
                loading: () => const SliverToBoxAdapter(child: Center(child: CircularProgressIndicator())),
                error: (e, _) => SliverToBoxAdapter(child: Center(child: Text(l10n.error))),
              ),
              const SliverPadding(padding: EdgeInsets.only(bottom: 40)),
            ],
          ),
        );
      },
      loading: () => Scaffold(appBar: AppBar(), body: const Center(child: CircularProgressIndicator())),
      error: (e, _) => Scaffold(appBar: AppBar(), body: Center(child: Text(l10n.error))),
    );
  }
}

class _InfoCard extends StatelessWidget {
  final String label, value;
  final Color color;
  final bool isDark;
  const _InfoCard({required this.label, required this.value, required this.color, required this.isDark});
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(12), border: Border.all(color: color.withValues(alpha: 0.2))),
      child: Column(children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(value, maxLines: 1, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: color)),
        ),
        const SizedBox(height: 4),
        Text(label, textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 10, color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight)),
      ]),
    );
  }
}
