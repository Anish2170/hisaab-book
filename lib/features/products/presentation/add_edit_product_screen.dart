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

/// Screen for adding or editing a product
class AddEditProductScreen extends ConsumerStatefulWidget {
  final String? productId; // null when adding a new product

  const AddEditProductScreen({super.key, this.productId});

  @override
  ConsumerState<AddEditProductScreen> createState() =>
      _AddEditProductScreenState();
}

class _AddEditProductScreenState extends ConsumerState<AddEditProductScreen> {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _costPriceController = TextEditingController();
  final _sellingPriceController = TextEditingController();
  final _minSellingPriceController = TextEditingController();
  final _notesController = TextEditingController();
  final _priceChangeNoteController = TextEditingController();

  String? _selectedCategory;
  bool _isLoading = false;
  Product? _existingProduct;

  bool get _isEditing => widget.productId != null;

  @override
  void initState() {
    super.initState();
    _sellingPriceController.addListener(_onPriceChanged);
    _minSellingPriceController.addListener(_onPriceChanged);
    if (_isEditing) _loadProduct();
  }

  void _onPriceChanged() => setState(() {});

  Future<void> _loadProduct() async {
    final product =
        await ref.read(productRepositoryProvider).getProduct(widget.productId!);
    if (product != null && mounted) {
      setState(() {
        _existingProduct = product;
        _nameController.text = product.name;
        _selectedCategory = product.category;
        _costPriceController.text =
            product.costPrice != null ? _fmt(product.costPrice!) : '';
        _sellingPriceController.text = _fmt(product.sellingPrice);
        _minSellingPriceController.text =
            product.minSellingPrice != null ? _fmt(product.minSellingPrice!) : '';
        _notesController.text = product.notes ?? '';
      });
    }
  }

  String _fmt(double val) =>
      val == val.truncateToDouble() ? val.toInt().toString() : val.toString();

  @override
  void dispose() {
    _sellingPriceController.removeListener(_onPriceChanged);
    _minSellingPriceController.removeListener(_onPriceChanged);
    _nameController.dispose();
    _costPriceController.dispose();
    _sellingPriceController.dispose();
    _minSellingPriceController.dispose();
    _notesController.dispose();
    _priceChangeNoteController.dispose();
    super.dispose();
  }

  bool get _isBelowMinPrice {
    final selling = double.tryParse(_sellingPriceController.text.trim());
    final minPrice = double.tryParse(_minSellingPriceController.text.trim());
    if (selling == null || minPrice == null) return false;
    return selling < minPrice;
  }

  double? get _currentMinPrice =>
      double.tryParse(_minSellingPriceController.text.trim());

  bool get _isPriceModifiedWhenEditing {
    if (!_isEditing || _existingProduct == null) return false;
    final newSelling = double.tryParse(_sellingPriceController.text.trim());
    final newCost = double.tryParse(_costPriceController.text.trim());
    final newMin = double.tryParse(_minSellingPriceController.text.trim());
    return newSelling != _existingProduct!.sellingPrice ||
        newCost != _existingProduct!.costPrice ||
        newMin != _existingProduct!.minSellingPrice;
  }

  Future<void> _promptAddCategory() async {
    final l10n = AppLocalizations.of(context)!;
    final controller = TextEditingController();
    final formKey = GlobalKey<FormState>();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        final isDark = Theme.of(ctx).brightness == Brightness.dark;
        return AlertDialog(
          backgroundColor: isDark ? AppColors.cardDark : Colors.white,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text(l10n.createNewCategory,
              style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
          content: Form(
            key: formKey,
            child: TextFormField(
              controller: controller,
              autofocus: true,
              decoration: InputDecoration(
                labelText: l10n.categoryName,
                hintText: 'e.g., Biscuits, Oil, Snacks',
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? l10n.requiredField : null,
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(l10n.cancel)),
            ElevatedButton(
              onPressed: () {
                if (formKey.currentState!.validate()) Navigator.pop(ctx, true);
              },
              style: ElevatedButton.styleFrom(
                  backgroundColor: Theme.of(ctx).colorScheme.primary,
                  foregroundColor: Colors.white),
              child: Text(l10n.save),
            ),
          ],
        );
      },
    );

    if (confirmed == true && mounted) {
      final name = controller.text.trim();
      final authRepo = ref.read(authRepositoryProvider);
      final userId = authRepo.currentUserId ?? '';
      final userName = await authRepo.getCurrentUserName();
      await ref.read(productRepositoryProvider).addCategory(
            name: name,
            userId: userId,
            userName: userName,
          );
      setState(() => _selectedCategory = name);
    }
  }

  Future<void> _handleSave() async {
    final l10n = AppLocalizations.of(context)!;
    if (!_formKey.currentState!.validate()) return;

    if (_selectedCategory == null || _selectedCategory!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.selectCategory)),
      );
      return;
    }

    final selling = double.parse(_sellingPriceController.text.trim());
    final cost = _costPriceController.text.trim().isNotEmpty
        ? double.tryParse(_costPriceController.text.trim())
        : null;
    final minSelling = _minSellingPriceController.text.trim().isNotEmpty
        ? double.tryParse(_minSellingPriceController.text.trim())
        : null;

    if (minSelling != null && selling < minSelling) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) {
          final isDark = Theme.of(ctx).brightness == Brightness.dark;
          return AlertDialog(
            backgroundColor: isDark ? AppColors.cardDark : Colors.white,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16)),
            title: Row(children: [
              const Icon(Icons.warning_amber_rounded,
                  color: AppColors.warning),
              const SizedBox(width: 8),
              Text(l10n.priceWarning,
                  style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
            ]),
            content: Text(
              'Selling price (${CurrencyHelper.format(selling)}) is below the minimum selling price of ${CurrencyHelper.format(minSelling)}.\n\nDo you want to continue?',
              style: const TextStyle(fontSize: 14),
            ),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: Text(l10n.cancel)),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.warningDark,
                    foregroundColor: Colors.white),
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
      final repo = ref.read(productRepositoryProvider);
      final authRepo = ref.read(authRepositoryProvider);
      final userId = authRepo.currentUserId ?? '';
      final userName = await authRepo.getCurrentUserName();
      final notes = _notesController.text.trim().isNotEmpty
          ? _notesController.text.trim()
          : null;

      if (_isEditing && _existingProduct != null) {
        final updated = _existingProduct!.copyWith(
          name: _nameController.text.trim(),
          category: _selectedCategory!,
          costPrice: cost,
          sellingPrice: selling,
          minSellingPrice: minSelling,
          notes: notes,
          clearCostPrice: cost == null,
          clearMinSellingPrice: minSelling == null,
          clearNotes: notes == null,
        );
        await repo.updateProduct(
          oldProduct: _existingProduct!,
          updatedProduct: updated,
          userId: userId,
          userName: userName,
          priceChangeNote: _priceChangeNoteController.text.trim().isNotEmpty
              ? _priceChangeNoteController.text.trim()
              : null,
        );
      } else {
        final newProduct = Product(
          id: '',
          name: _nameController.text.trim(),
          category: _selectedCategory!,
          costPrice: cost,
          sellingPrice: selling,
          minSellingPrice: minSelling,
          notes: notes,
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
          createdBy: userId,
          createdByName: userName,
          lastUpdatedBy: userId,
          lastUpdatedByName: userName,
        );
        await repo.addProduct(
          product: newProduct,
          userId: userId,
          userName: userName,
        );
      }

      if (mounted) {
        final nav = Navigator.of(context);
        nav.pop();
        if (nav.mounted) {
          SuccessDialog.show(nav.context,
              message: _isEditing ? l10n.productUpdated : l10n.productSaved,
              color: AppColors.success);
        }
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l10n.error)));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final categoriesAsync = ref.watch(productCategoriesStreamProvider);

    return Scaffold(
      backgroundColor:
          isDark ? AppColors.backgroundDark : AppColors.backgroundLight,
      appBar: AppBar(
        title: Text(
          _isEditing ? l10n.editProduct : l10n.addProduct,
          style: GoogleFonts.poppins(fontWeight: FontWeight.w700),
        ),
        backgroundColor:
            isDark ? AppColors.surfaceDark : AppColors.backgroundLight,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ── Section: Basic Info ───────────────────────────────
              _SectionLabel(label: l10n.basicInfo, isDark: isDark),
              const SizedBox(height: 10),

              _FormCard(
                isDark: isDark,
                children: [
                  // Product Name
                  TextFormField(
                    controller: _nameController,
                    textCapitalization: TextCapitalization.words,
                    style: GoogleFonts.poppins(fontSize: 14),
                    decoration: _fieldDecoration(
                      label: l10n.productName,
                      hint: 'e.g., Parle-G, Fortune Oil',
                      icon: Icons.shopping_bag_outlined,
                      isDark: isDark,
                      isRequired: true,
                    ),
                    validator: (val) {
                      if (val == null || val.trim().isEmpty) {
                        return l10n.requiredField;
                      }
                      return null;
                    },
                  ),

                  const SizedBox(height: 14),

                  // Category Selector
                  categoriesAsync.when(
                    data: (categories) {
                      final categoryNames =
                          categories.map((c) => c.name).toSet().toList();
                      if (_selectedCategory != null &&
                          !categoryNames.contains(_selectedCategory)) {
                        categoryNames.add(_selectedCategory!);
                      }
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              initialValue: _selectedCategory,
                              style: GoogleFonts.poppins(
                                fontSize: 14,
                                color: isDark
                                    ? AppColors.textPrimaryDark
                                    : AppColors.textPrimaryLight,
                              ),
                              decoration: _fieldDecoration(
                                label: l10n.category,
                                hint: 'Select a category',
                                icon: Icons.category_outlined,
                                isDark: isDark,
                                isRequired: true,
                              ),
                              dropdownColor: isDark
                                  ? AppColors.cardDark
                                  : Colors.white,
                              hint: Text(
                                'Select a category',
                                style: GoogleFonts.poppins(
                                  fontSize: 14,
                                  color: isDark
                                      ? AppColors.textTertiaryDark
                                      : AppColors.textTertiaryLight,
                                ),
                              ),
                              items: categoryNames
                                  .map((name) => DropdownMenuItem<String>(
                                        value: name,
                                        child: Text(name,
                                            style: GoogleFonts.poppins(
                                                fontSize: 14)),
                                      ))
                                  .toList(),
                              onChanged: (val) =>
                                  setState(() => _selectedCategory = val),
                              validator: (val) =>
                                  (val == null || val.isEmpty)
                                      ? l10n.categoryRequired
                                      : null,
                            ),
                          ),
                          const SizedBox(width: 10),
                          // Add Category Button
                          InkWell(
                            onTap: _promptAddCategory,
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              width: 52,
                              height: 52,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: Theme.of(context)
                                    .colorScheme
                                    .primary
                                    .withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .primary
                                      .withValues(alpha: 0.3),
                                ),
                              ),
                              child: Icon(
                                Icons.add_rounded,
                                color: Theme.of(context).colorScheme.primary,
                                size: 22,
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                    loading: () => const LinearProgressIndicator(),
                    error: (e, _) => Text(l10n.errorLoadingCategories),
                  ),

                  // Notes
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _notesController,
                    maxLines: 2,
                    style: GoogleFonts.poppins(fontSize: 14),
                    decoration: _fieldDecoration(
                      label: l10n.notes,
                      hint: 'Unit size, supplier notes...',
                      icon: Icons.notes_rounded,
                      isDark: isDark,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 20),

              // ── Section: Pricing ──────────────────────────────────
              _SectionLabel(label: l10n.pricing, isDark: isDark),
              const SizedBox(height: 10),

              _FormCard(
                isDark: isDark,
                children: [
                  // Selling Price (Required)
                  TextFormField(
                    controller: _sellingPriceController,
                    keyboardType: const TextInputType.numberWithOptions(
                        decimal: true),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(
                          RegExp(r'^\d*\.?\d{0,2}')),
                    ],
                    style: GoogleFonts.poppins(fontSize: 14),
                    decoration: _fieldDecoration(
                      label: l10n.sellingPrice,
                      hint: 'e.g., 10',
                      icon: Icons.sell_outlined,
                      isDark: isDark,
                      prefix: '₹  ',
                      isRequired: true,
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

                  // Min-price warning banner
                  if (_isBelowMinPrice && _currentMinPrice != null) ...[
                    const SizedBox(height: 10),
                    _WarningBanner(
                      text:
                          'Selling price is below the minimum selling price of ${CurrencyHelper.format(_currentMinPrice!)}.',
                    ),
                  ],

                  const SizedBox(height: 14),

                  // Cost Price (Optional)
                  TextFormField(
                    controller: _costPriceController,
                    keyboardType: const TextInputType.numberWithOptions(
                        decimal: true),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(
                          RegExp(r'^\d*\.?\d{0,2}')),
                    ],
                    style: GoogleFonts.poppins(fontSize: 14),
                    decoration: _fieldDecoration(
                      label: l10n.costPriceLabel,
                      hint: 'Purchase cost (e.g., 8)',
                      icon: Icons.monetization_on_outlined,
                      isDark: isDark,
                      prefix: '₹  ',
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Minimum Selling Price (Optional)
                  TextFormField(
                    controller: _minSellingPriceController,
                    keyboardType: const TextInputType.numberWithOptions(
                        decimal: true),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(
                          RegExp(r'^\d*\.?\d{0,2}')),
                    ],
                    style: GoogleFonts.poppins(fontSize: 14),
                    decoration: _fieldDecoration(
                      label: l10n.minSellingPrice,
                      hint: 'Floor price (e.g., 9)',
                      icon: Icons.trending_down_rounded,
                      isDark: isDark,
                      prefix: '₹  ',
                    ),
                  ),

                  // Price change reason (only when editing and price changed)
                  if (_isPriceModifiedWhenEditing) ...[
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _priceChangeNoteController,
                      style: GoogleFonts.poppins(fontSize: 14),
                      decoration: _fieldDecoration(
                        label: l10n.priceChangeReason,
                        hint: 'e.g., Market rate increase',
                        icon: Icons.history_edu_rounded,
                        isDark: isDark,
                      ),
                    ),
                  ],
                ],
              ),

              const SizedBox(height: 28),

              // Save Button
              SizedBox(
                height: 52,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _handleSave,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Theme.of(context).colorScheme.primary,
                    disabledBackgroundColor:
                        Theme.of(context).colorScheme.primary.withValues(alpha: 0.5),
                    elevation: 0,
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
                                  strokeWidth: 2.5, color: Colors.white),
                            ),
                            const SizedBox(width: 12),
                            Text(
                              l10n.saving,
                              style: GoogleFonts.poppins(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        )
                      : Text(
                          _isEditing ? l10n.saveChanges : l10n.saveProduct,
                          style: GoogleFonts.poppins(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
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
}

// ── Helpers ──────────────────────────────────────────────────────────────────

InputDecoration _fieldDecoration({
  required String label,
  required String hint,
  required IconData icon,
  required bool isDark,
  String? prefix,
  bool isRequired = false,
}) {
  return InputDecoration(
    labelText: isRequired ? '$label *' : '$label (Optional)',
    hintText: hint,
    prefixText: prefix,
    prefixIcon: Icon(icon, size: 20),
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
    filled: true,
    fillColor: isDark ? AppColors.cardDark : Colors.white,
    contentPadding:
        const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
  );
}

class _SectionLabel extends StatelessWidget {
  final String label;
  final bool isDark;

  const _SectionLabel({required this.label, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: GoogleFonts.poppins(
        fontSize: 13,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.5,
        color: isDark
            ? AppColors.textSecondaryDark
            : AppColors.textSecondaryLight,
      ),
    );
  }
}

class _FormCard extends StatelessWidget {
  final bool isDark;
  final List<Widget> children;

  const _FormCard({required this.isDark, required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? AppColors.dividerDark : AppColors.dividerLight,
        ),
        boxShadow: isDark
            ? null
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 10,
                  offset: const Offset(0, 2),
                ),
              ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }
}

class _WarningBanner extends StatelessWidget {
  final String text;

  const _WarningBanner({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.warningSurface,
        borderRadius: BorderRadius.circular(10),
        border:
            Border.all(color: AppColors.warning.withValues(alpha: 0.5)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.warning_amber_rounded,
              color: AppColors.warningDark, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                color: AppColors.warningDark,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
