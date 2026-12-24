import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:hisaab_book/core/l10n/app_localizations.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/utils/date_helper.dart';
import '../domain/deleted_record.dart';

final _deletedRecordsProvider = StreamProvider<List<DeletedRecord>>((ref) {
  try {
    return FirebaseFirestore.instance
        .collection(AppConstants.deletedRecordsCollection)
        .orderBy('deletedAt', descending: true)
        .snapshots()
        .map((s) => s.docs.map((d) => DeletedRecord.fromFirestore(d)).where((r) => !r.isExpired).toList());
  } catch (_) {
    // Firebase not available (offline / demo mode) — show an empty bin.
    return const Stream.empty();
  }
});

class RecycleBinScreen extends ConsumerWidget {
  const RecycleBinScreen({super.key});

  /// Human-readable label for the collection a record came from.
  String _collectionLabel(BuildContext context, String collection) {
    final l10n = AppLocalizations.of(context)!;
    switch (collection) {
      case AppConstants.customersCollection:
        return l10n.customers;
      case AppConstants.suppliersCollection:
        return l10n.suppliers;
      case AppConstants.expensesCollection:
        return l10n.expenses;
      case AppConstants.dailyReportsCollection:
        return l10n.dailyReport;
      case AppConstants.productsCollection:
        return l10n.products;
      default:
        return collection;
    }
  }

  Future<void> _confirmRestore(
    BuildContext context,
    WidgetRef ref,
    DeletedRecord record,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.restore),
        content: Text(l10n.restoreConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.cancel),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l10n.restore),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    try {
      final firestore = FirebaseFirestore.instance;
      // Restore to original collection
      await firestore.collection(record.originalCollection).doc(record.originalId).set(record.data);
      // Remove from recycle bin
      await firestore.collection(AppConstants.deletedRecordsCollection).doc(record.id).delete();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.restoreSuccess)));
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.error)));
      }
    }
  }

  Future<void> _confirmDeleteForever(
    BuildContext context,
    WidgetRef ref,
    DeletedRecord record,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.deleteForever),
        content: Text(l10n.deleteForeverConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.cancel),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l10n.delete, style: const TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    try {
      await FirebaseFirestore.instance
          .collection(AppConstants.deletedRecordsCollection)
          .doc(record.id)
          .delete();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.deleteSuccess)));
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.error)));
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final recordsAsync = ref.watch(_deletedRecordsProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.recycleBin)),
      body: recordsAsync.when(
        data: (records) {
          if (records.isEmpty) {
            return Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(Icons.delete_outline_rounded, size: 72, color: isDark ? AppColors.textTertiaryDark : AppColors.textTertiaryLight),
              const SizedBox(height: 16),
              Text(l10n.recycleBinEmpty, style: TextStyle(color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight)),
            ]));
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16), itemCount: records.length,
            itemBuilder: (context, index) {
              final record = records[index];
              return Container(
                margin: const EdgeInsets.only(bottom: 8), padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: isDark ? AppColors.cardDark : AppColors.cardLight,
                  borderRadius: BorderRadius.circular(14), border: Border.all(color: isDark ? AppColors.dividerDark : AppColors.dividerLight)),
                child: Row(children: [
                  Icon(Icons.delete_outline, color: AppColors.danger.withValues(alpha: 0.6)),
                  const SizedBox(width: 12),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(record.displayName, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)),
                    Text('${_collectionLabel(context, record.originalCollection)} • ${l10n.deletedLabel} ${DateHelper.timeAgo(record.deletedAt)}',
                      maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, color: isDark ? AppColors.textTertiaryDark : AppColors.textTertiaryLight)),
                    Text(l10n.expiresIn(record.daysRemaining),
                      style: TextStyle(fontSize: 11, color: record.daysRemaining < 7 ? AppColors.danger : AppColors.warning)),
                  ])),
                  IconButton(
                    icon: const Icon(Icons.restore_rounded, color: AppColors.success),
                    onPressed: () => _confirmRestore(context, ref, record),
                    tooltip: l10n.restore,
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_forever_rounded, color: AppColors.danger),
                    onPressed: () => _confirmDeleteForever(context, ref, record),
                    tooltip: l10n.deleteForever,
                  ),
                ]),
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text(l10n.error)),
      ),
    );
  }
}
