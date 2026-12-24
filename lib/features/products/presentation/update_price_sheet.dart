import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hisaab_book/core/l10n/app_localizations.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/utils/currency_helper.dart';
import '../../../core/utils/ux_helper.dart';
import '../../auth/data/auth_repository.dart';
import '../data/product_repository.dart';
import '../domain/product.dart';

/// Bottom sheet for quickly updating product prices with history tracking
class UpdatePriceSheet extends ConsumerStatefulWidget {
  final Product product;

  const UpdatePriceSheet({super.key, required this.product});

  static Future<void> show(BuildContext context, Product product) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => UpdatePriceSheet(product: product),
    );
  }

  @override
  ConsumerState<UpdatePriceSheet> createState() => _UpdatePriceSheetState();
}

class _UpdatePriceSheetState extends ConsumerState<UpdatePriceSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _sellingController;
  late final TextEditingController _costController;
  late final TextEditingController _minPriceController;
  final _noteController = TextEditingController();

  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _sellingController = TextEditingController(
      text: _formatInitialPrice(widget.product.sellingPrice),
    );
    _costController = TextEditingController(
      text: widget.product.costPrice != null
          ? _formatInitialPrice(widget.product.costPrice!)
          : '',
    );
    _minPriceController = TextEditingController(
      text: widget.product.minSellingPrice != null
          ? _formatInitialPrice(widget.product.minSellingPrice!)
          : '',
    );

    _sellingController.addListener(_onPriceChanged);
    _minPriceController.addListener(_onPriceChanged);
  }

  void _onPriceChanged() {
    setState(() {});
  }

  String _formatInitialPrice(double val) {
    if (val == val.truncateToDouble()) {
      return val.toInt().toString();
    }
    return val.toString();
  }

  @override
  void dispose() {
    _sellingController.removeListener(_onPriceChanged);
    _minPriceController.removeListener(_onPriceChanged);
    _sellingController.dispose();
    _costController.dispose();
    _minPriceController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  bool get _isBelowMinPrice {
    final selling = double.tryParse(_sellingController.text.trim());
    final minPrice = double.tryParse(_minPriceController.text.trim());
    if (selling == null || minPrice == null) return false;
    return selling < minPrice;
  }

  double? get _currentMinPrice =>
      double.tryParse(_minPriceController.text.trim());

  Future<void> _handleSave() async {
    final l10n = AppLocalizations.of(context)!;
    if (!_formKey.currentState!.validate()) return;

    final newSelling = double.parse(_sellingController.text.trim());
    final newCost = _costController.text.trim().isNotEmpty
        ? double.tryParse(_costController.text.trim())
        : null;
    final newMinPrice = _minPriceController.text.trim().isNotEmpty
        ? double.tryParse(_minPriceController.text.trim())
        : null;

    // Check if below min selling price and prompt warning confirmation
    if (newMinPrice != null && newSelling < newMinPrice) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) {
          final isDark = Theme.of(ctx).brightness == Brightness.dark;
          return AlertDialog(
            backgroundColor: isDark ? AppColors.cardDark : Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: Row(
              children: [
                const Icon(Icons.warning_amber_rounded, color: AppColors.warning),
                const SizedBox(width: 8),
                Text(
                  l10n.priceWarning,
                  style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
                ),
              ],
            ),
            content: Text(
              'Selling price (${CurrencyHelper.format(newSelling)}) is below the minimum selling price of ${CurrencyHelper.format(newMinPrice)}.\n\nDo you want to proceed anyway?',
              style: const TextStyle(fontSize: 14),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(l10n.cancel),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.warningDark,
                  foregroundColor: Colors.white,
                ),
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(l10n.continueAction),
              ),
            ],
          );
        },
      );

      if (confirmed != true) return;
    }

    setState(() => _isLoading = true);

    try {
      final authRepo = ref.read(authRepositoryProvider);
      final userId = authRepo.currentUserId ?? '';
      final userName = await authRepo.getCurrentUserName();

      final updatedProduct = widget.product.copyWith(
        sellingPrice: newSelling,
        costPrice: newCost,
        minSellingPrice: newMinPrice,
        clearCostPrice: newCost == null,
        clearMinSellingPrice: newMinPrice == null,
      );

      await ref.read(productRepositoryProvider).updateProduct(
            oldProduct: widget.product,
            updatedProduct: updatedProduct,
            userId: userId,
            userName: userName,
            priceChangeNote: _noteController.text.trim().isNotEmpty
                ? _noteController.text.trim()
                : null,
          );

      if (mounted) {
        final nav = Navigator.of(context);
        nav.pop();
        if (nav.mounted) {
          SuccessDialog.show(
            nav.context,
            message: l10n.priceUpdated,
            color: AppColors.success,
          );
        }
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.error)),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
        top: 16,
        left: 20,
        right: 20,
      ),
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.9,
      ),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Handle
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: isDark ? Colors.white24 : Colors.grey[300],
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Title
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.updatePrice,
                          style: GoogleFonts.poppins(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                          ),
                        ),
                        Text(
                          '${widget.product.name} • ${widget.product.category}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            color: isDark
                                ? AppColors.textSecondaryDark
                                : AppColors.textSecondaryLight,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Current price banner
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.cardDark : AppColors.surfaceLight,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isDark ? AppColors.dividerDark : AppColors.dividerLight,
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(child: _priceSummaryCol('${l10n.current} ${l10n.selling}', widget.product.sellingPrice, isDark, isHighlight: true)),
                    if (widget.product.costPrice != null)
                      Expanded(child: _priceSummaryCol(l10n.costPriceLabel, widget.product.costPrice!, isDark)),
                    if (widget.product.minSellingPrice != null)
                      Expanded(child: _priceSummaryCol(l10n.minPriceLabel, widget.product.minSellingPrice!, isDark)),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Selling Price Field (Required)
              TextFormField(
                controller: _sellingController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
                ],
                decoration: InputDecoration(
                  labelText: '${l10n.newSellingPrice} *',
                  hintText: 'Enter selling price',
                  prefixText: '₹ ',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  filled: true,
                  fillColor: isDark ? AppColors.cardDark : AppColors.surfaceLight,
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return l10n.sellingPriceRequired;
                  }
                  final parsed = double.tryParse(val.trim());
                  if (parsed == null || parsed < 0) {
                    return l10n.enterValidPrice;
                  }
                  return null;
                },
              ),

              // Real-time Minimum Selling Price Warning
              if (_isBelowMinPrice && _currentMinPrice != null) ...[
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: AppColors.warningSurface,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.warning.withValues(alpha: 0.5)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.warning_amber_rounded, color: AppColors.warningDark, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Selling price is below the minimum selling price of ${CurrencyHelper.format(_currentMinPrice!)}.',
                          style: const TextStyle(
                            color: AppColors.warningDark,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 12),

              // Cost Price Field (Optional)
              TextFormField(
                controller: _costController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
                ],
                decoration: InputDecoration(
                  labelText: '${l10n.costPriceLabel} (Optional)',
                  hintText: 'Enter cost price',
                  prefixText: '₹ ',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  filled: true,
                  fillColor: isDark ? AppColors.cardDark : AppColors.surfaceLight,
                ),
              ),
              const SizedBox(height: 12),

              // Minimum Selling Price Field (Optional)
              TextFormField(
                controller: _minPriceController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
                ],
                decoration: InputDecoration(
                  labelText: '${l10n.minSellingPrice} (Optional)',
                  hintText: 'Enter minimum selling price',
                  prefixText: '₹ ',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  filled: true,
                  fillColor: isDark ? AppColors.cardDark : AppColors.surfaceLight,
                ),
              ),
              const SizedBox(height: 12),

              // Note / Reason Field (Optional)
              TextFormField(
                controller: _noteController,
                maxLines: 2,
                decoration: InputDecoration(
                  labelText: '${l10n.priceChangeNote} (Optional)',
                  hintText: 'e.g., Wholesale cost adjusted, Diwali promo',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  filled: true,
                  fillColor: isDark ? AppColors.cardDark : AppColors.surfaceLight,
                ),
              ),
              const SizedBox(height: 20),

              // Save button
              SizedBox(
                height: 50,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _handleSave,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Theme.of(context).colorScheme.primary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: _isLoading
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
                            Text(
                              l10n.saving,
                              style: GoogleFonts.poppins(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        )
                      : Text(
                          l10n.savePriceUpdate,
                          style: GoogleFonts.poppins(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _priceSummaryCol(String label, double amount, bool isDark, {bool isHighlight = false}) {
    return Column(
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color: isDark ? AppColors.textTertiaryDark : AppColors.textTertiaryLight,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          CurrencyHelper.format(amount),
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: isHighlight
                ? (isDark ? AppColors.primaryLight : AppColors.primary)
                : (isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight),
          ),
        ),
      ],
    );
  }
}

