import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hisaab_book/core/l10n/app_localizations.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/utils/currency_helper.dart';
import '../../customers/data/customer_repository.dart';
import '../../suppliers/data/supplier_repository.dart';
import '../../products/data/product_repository.dart';

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});
  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _controller = TextEditingController();
  String _query = '';

  @override
  void dispose() { _controller.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final customers = ref.watch(customersStreamProvider);
    final suppliers = ref.watch(suppliersStreamProvider);
    final products = ref.watch(productsStreamProvider);
    final q = _query.toLowerCase();

    final hasCustomerMatches = customers.maybeWhen(
      data: (list) => list.any((c) =>
          c.name.toLowerCase().contains(q) ||
          (c.nickname?.toLowerCase().contains(q) ?? false) ||
          (c.mobile?.contains(q) ?? false)),
      orElse: () => false,
    );
    final hasProductMatches = products.maybeWhen(
      data: (list) => list.any((p) =>
          p.name.toLowerCase().contains(q) ||
          p.category.toLowerCase().contains(q)),
      orElse: () => false,
    );
    final hasSupplierMatches = suppliers.maybeWhen(
      data: (list) => list.any((s) =>
          s.name.toLowerCase().contains(q) ||
          (s.nickname?.toLowerCase().contains(q) ?? false) ||
          (s.contactNumber?.contains(q) ?? false)),
      orElse: () => false,
    );
    final anyMatch = hasCustomerMatches || hasProductMatches || hasSupplierMatches;
    final allLoaded = customers.hasValue && suppliers.hasValue && products.hasValue;

    return Scaffold(
      backgroundColor: isDark ? AppColors.backgroundDark : AppColors.backgroundLight,
      appBar: AppBar(
        title: TextField(
          controller: _controller, autofocus: true,
          style: TextStyle(
            color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
          ),
          decoration: InputDecoration(
            hintText: l10n.searchPlaceholder,
            hintStyle: TextStyle(
              color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
            ),
            border: InputBorder.none,
            filled: false,
          ),
          onChanged: (v) => setState(() => _query = v),
        ),
        actions: [
          if (_query.isNotEmpty) IconButton(icon: const Icon(Icons.close), onPressed: () { _controller.clear(); setState(() => _query = ''); }),
        ],
      ),
      body: _query.isEmpty
        ? Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Container(
              width: 80, height: 80,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Icon(Icons.search_rounded, size: 40, color: isDark ? AppColors.textTertiaryDark : AppColors.textTertiaryLight),
            ),
            const SizedBox(height: 16),
            Text(l10n.searchPlaceholder, style: TextStyle(color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight)),
          ]))
        : !allLoaded
            ? const Center(child: CircularProgressIndicator())
            : !anyMatch
                ? Center(
                    child: Text(
                      l10n.noResults,
                      style: TextStyle(
                        color: isDark
                            ? AppColors.textSecondaryDark
                            : AppColors.textSecondaryLight,
                      ),
                    ),
                  )
                : ListView(padding: const EdgeInsets.all(16), children: [
            // Customer results
            customers.whenOrNull(data: (list) {
              final matches = list.where((c) => c.name.toLowerCase().contains(q) || (c.nickname?.toLowerCase().contains(q) ?? false) || (c.mobile?.contains(q) ?? false)).toList();
              if (matches.isEmpty) return const SizedBox.shrink();
              return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(l10n.customers, style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 15)),
                const SizedBox(height: 8),
                ...matches.map((c) => ListTile(
                  leading: CircleAvatar(backgroundColor: AppColors.primary.withValues(alpha: 0.12),
                    child: Text(c.initials, style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w600))),
                  title: Text(c.nickname != null && c.nickname!.isNotEmpty ? '${c.name} (${c.nickname})' : c.name), subtitle: c.mobile != null ? Text(c.mobile!) : null,
                  trailing: Text(CurrencyHelper.format(c.outstandingBalance),
                    style: TextStyle(fontWeight: FontWeight.w700, color: c.outstandingBalance > 0 ? AppColors.danger : AppColors.success)),
                  onTap: () => context.push('/customers/${c.id}'),
                )),
                const SizedBox(height: 16),
              ]);
            }) ?? const SizedBox.shrink(),
            // Product results
            products.whenOrNull(data: (list) {
              final matches = list.where((p) => p.name.toLowerCase().contains(q) || p.category.toLowerCase().contains(q)).toList();
              if (matches.isEmpty) return const SizedBox.shrink();
              return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(l10n.products, style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 15)),
                const SizedBox(height: 8),
                ...matches.map((p) {
                  const colors = [Color(0xFF0F766E), Color(0xFF0369A1), Color(0xFFE11D48), Color(0xFF7C3AED), Color(0xFF059669), Color(0xFFD97706), Color(0xFF6366F1), Color(0xFFB45309)];
                  final color = colors[p.name.isEmpty ? 0 : p.name.codeUnitAt(0) % colors.length];
                  return ListTile(
                    leading: CircleAvatar(
                      backgroundColor: color.withValues(alpha: 0.15),
                      child: Text(p.name.isNotEmpty ? p.name[0].toUpperCase() : '?', style: TextStyle(color: color, fontWeight: FontWeight.w600)),
                    ),
                    title: Text(p.name),
                    subtitle: Text(p.category),
                    trailing: Text(CurrencyHelper.format(p.sellingPrice),
                      style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.primary)),
                    onTap: () => context.push('/products/${p.id}'),
                  );
                }),
                const SizedBox(height: 16),
              ]);
            }) ?? const SizedBox.shrink(),
            // Supplier results
            suppliers.whenOrNull(data: (list) {
              final matches = list.where((s) => s.name.toLowerCase().contains(q) || (s.nickname?.toLowerCase().contains(q) ?? false) || (s.contactNumber?.contains(q) ?? false)).toList();
              if (matches.isEmpty) return const SizedBox.shrink();
              return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(l10n.suppliers, style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 15)),
                const SizedBox(height: 8),
                ...matches.map((s) => ListTile(
                  leading: CircleAvatar(backgroundColor: AppColors.warning.withValues(alpha: 0.12),
                    child: Text(s.initials, style: const TextStyle(color: AppColors.warning, fontWeight: FontWeight.w600))),
                  title: Text(s.nickname != null && s.nickname!.isNotEmpty ? '${s.name} (${s.nickname})' : s.name), subtitle: s.contactNumber != null ? Text(s.contactNumber!) : null,
                  trailing: Text(CurrencyHelper.format(s.outstandingAmount),
                    style: TextStyle(fontWeight: FontWeight.w700, color: s.outstandingAmount > 0 ? AppColors.warning : AppColors.success)),
                  onTap: () => context.push('/suppliers/${s.id}'),
                )),
              ]);
            }) ?? const SizedBox.shrink(),
          ]),
    );
  }
}
