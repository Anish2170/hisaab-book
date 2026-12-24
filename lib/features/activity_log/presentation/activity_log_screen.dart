import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hisaab_book/core/l10n/app_localizations.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/utils/date_helper.dart';
import '../../../core/utils/currency_helper.dart';
import '../../../core/constants/enums.dart';
import '../data/activity_log_repository.dart';

const _avatarColors = [
  Color(0xFF0F766E),
  Color(0xFF0369A1),
  Color(0xFFE11D48),
  Color(0xFF7C3AED),
  Color(0xFF059669),
  Color(0xFFD97706),
  Color(0xFF6366F1),
  Color(0xFFB45309),
];

Color _avatarColorFor(String name) {
  if (name.isEmpty) return _avatarColors[0];
  return _avatarColors[name.codeUnitAt(0) % _avatarColors.length];
}

/// Localized action text (uses "ने ..." phrasing in Hindi so
/// "Papa ने उधार डाला ₹500 → Parle-G" reads naturally).
String _actionText(ActivityAction action, AppLocalizations l10n) {
  return switch (action) {
    ActivityAction.addedCredit => l10n.addedCredit,
    ActivityAction.recordedPayment => l10n.recordedPayment,
    ActivityAction.addedCustomer => l10n.activityAddedCustomer,
    ActivityAction.editedCustomer => l10n.activityEditedCustomer,
    ActivityAction.deletedCustomer => l10n.activityDeletedCustomer,
    ActivityAction.addedSupplier => l10n.activityAddedSupplier,
    ActivityAction.editedSupplier => l10n.activityEditedSupplier,
    ActivityAction.deletedSupplier => l10n.activityDeletedSupplier,
    ActivityAction.addedPurchase => l10n.activityAddedPurchase,
    ActivityAction.recordedSupplierPayment =>
      l10n.activityRecordedSupplierPayment,
    ActivityAction.addedExpense => l10n.activityAddedExpense,
    ActivityAction.editedExpense => l10n.activityEditedExpense,
    ActivityAction.deletedExpense => l10n.activityDeletedExpense,
    ActivityAction.editedTransaction => l10n.editedTransaction,
    ActivityAction.deletedTransaction => l10n.activityDeletedTransaction,
    ActivityAction.restoredRecord => l10n.restoredRecord,
    ActivityAction.addedDailyReport => l10n.activityAddedDailyReport,
    ActivityAction.editedDailyReport => l10n.activityEditedDailyReport,
    ActivityAction.addedProduct => l10n.activityAddedProduct,
    ActivityAction.editedProduct => l10n.activityEditedProduct,
    ActivityAction.deletedProduct => l10n.activityDeletedProduct,
    ActivityAction.updatedProductPrice => l10n.activityUpdatedProductPrice,
    ActivityAction.addedCategory => l10n.activityAddedCategory,
    ActivityAction.editedCategory => l10n.activityEditedCategory,
    ActivityAction.deletedCategory => l10n.activityDeletedCategory,
  };
}

class ActivityLogScreen extends ConsumerWidget {
  const ActivityLogScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final logsAsync = ref.watch(activityLogsStreamProvider);

    return Scaffold(
      backgroundColor: isDark ? AppColors.backgroundDark : AppColors.backgroundLight,
      appBar: AppBar(
        title: Text(
          l10n.activityLog,
          style: GoogleFonts.poppins(fontWeight: FontWeight.w700),
        ),
      ),
      body: logsAsync.when(
        data: (logs) {
          if (logs.isEmpty) {
            return Center(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 32),
                padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 40),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.cardDark : AppColors.cardLight,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isDark ? AppColors.dividerDark : AppColors.dividerLight,
                  ),
                  boxShadow: isDark
                      ? []
                      : [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.04),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.history_rounded,
                      size: 72,
                      color: isDark
                          ? AppColors.textTertiaryDark
                          : AppColors.textTertiaryLight,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      l10n.noActivityLogs,
                      style: TextStyle(
                        fontSize: 15,
                        color: isDark
                            ? AppColors.textTertiaryDark
                            : AppColors.textTertiaryLight,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: logs.length,
            itemBuilder: (context, index) {
              final log = logs[index];
              final avatarColor = _avatarColorFor(log.userName);

              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.cardDark : AppColors.cardLight,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: isDark ? AppColors.dividerDark : AppColors.dividerLight,
                  ),
                  boxShadow: isDark
                      ? []
                      : [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.04),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CircleAvatar(
                      radius: 18,
                      backgroundColor: avatarColor.withValues(alpha: 0.12),
                      child: Text(
                        log.userName.isNotEmpty
                            ? log.userName[0].toUpperCase()
                            : '?',
                        style: TextStyle(
                          color: avatarColor,
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          RichText(
                            text: TextSpan(
                              style: TextStyle(
                                fontSize: 14,
                                color: isDark
                                    ? AppColors.textPrimaryDark
                                    : AppColors.textPrimaryLight,
                              ),
                              children: [
                                TextSpan(
                                  text: log.userName,
                                  style: const TextStyle(fontWeight: FontWeight.w600),
                                ),
                                TextSpan(text: ' ${_actionText(log.action, l10n)} '),
                                if (log.amount != null &&
                                    log.action != ActivityAction.updatedProductPrice)
                                  TextSpan(
                                    text: CurrencyHelper.format(log.amount!),
                                    style: const TextStyle(fontWeight: FontWeight.w600),
                                  ),
                                if (log.targetName.isNotEmpty)
                                  TextSpan(
                                    text: ' → ${log.targetName}',
                                    style: const TextStyle(fontWeight: FontWeight.w500),
                                  ),
                              ],
                            ),
                          ),
                          if (log.details.isNotEmpty) ...[
                            const SizedBox(height: 3),
                            Text(
                              log.details,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: isDark
                                    ? AppColors.primaryLight
                                    : AppColors.primary,
                              ),
                            ),
                          ],
                          const SizedBox(height: 4),
                          Text(
                            DateHelper.formatDateTime(log.timestamp),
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
                  ],
                ),
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
      ),
    );
  }
}
