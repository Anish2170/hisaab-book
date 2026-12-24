import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hisaab_book/core/l10n/app_localizations.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/constants/enums.dart';
import '../../../core/utils/date_helper.dart';
import '../../../core/utils/ux_helper.dart';
import '../data/customer_repository.dart';
import '../../auth/data/auth_repository.dart';

/// Screen to add udhaar credit or record payment for a customer
class AddTransactionScreen extends ConsumerStatefulWidget {
  final String customerId;
  final bool isCredit;

  const AddTransactionScreen({
    super.key,
    required this.customerId,
    required this.isCredit,
  });

  @override
  ConsumerState<AddTransactionScreen> createState() =>
      _AddTransactionScreenState();
}

class _AddTransactionScreenState extends ConsumerState<AddTransactionScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _itemController = TextEditingController();
  final _notesController = TextEditingController();
  DateTime _selectedDate = DateTime.now();
  PaymentMethod _paymentMethod = PaymentMethod.cash;
  bool _isLoading = false;

  @override
  void dispose() {
    _amountController.dispose();
    _itemController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _selectDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> _handleSave() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final repo = ref.read(customerRepositoryProvider);
      final userId = ref.read(authRepositoryProvider).currentUserId ?? '';
      final amount = double.parse(_amountController.text.trim());

      if (widget.isCredit) {
        await repo.addCredit(
          customerId: widget.customerId,
          amount: amount,
          date: _selectedDate,
          itemName: _itemController.text.trim().isEmpty
              ? null
              : _itemController.text.trim(),
          notes: _notesController.text.trim().isEmpty
              ? null
              : _notesController.text.trim(),
          createdBy: userId,
        );
      } else {
        await repo.recordPayment(
          customerId: widget.customerId,
          amount: amount,
          date: _selectedDate,
          paymentMethod: _paymentMethod,
          notes: _notesController.text.trim().isEmpty
              ? null
              : _notesController.text.trim(),
          createdBy: userId,
        );
      }

      if (mounted) {
        final l10n = AppLocalizations.of(context)!;
        final navigator = Navigator.of(context);
        navigator.pop();
        if (navigator.mounted) {
          SuccessDialog.show(
            navigator.context,
            message: l10n.transactionSaved,
            color: widget.isCredit ? AppColors.danger : AppColors.success,
          );
        }
      }
    } catch (e) {
      if (mounted) {
        final l10n = AppLocalizations.of(context)!;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.error)),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isCredit ? l10n.addUdhaar : l10n.recordPayment),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Amount input with large style
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: widget.isCredit
                        ? AppColors.dangerGradient
                        : AppColors.successGradient,
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          '₹',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 28,
                            fontWeight: FontWeight.w300,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: TextFormField(
                            controller: _amountController,
                            keyboardType: TextInputType.number,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 36,
                              fontWeight: FontWeight.w700,
                            ),
                            decoration: InputDecoration(
                              hintText: '0',
                              hintStyle: TextStyle(
                                color: Colors.white.withValues(alpha: 0.4),
                                fontSize: 36,
                                fontWeight: FontWeight.w700,
                              ),
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              filled: false,
                              contentPadding: EdgeInsets.zero,
                            ),
                            validator: (v) {
                              if (v == null || v.trim().isEmpty) {
                                return l10n.enterAmount;
                              }
                              final amt = double.tryParse(v.trim());
                              if (amt == null || amt <= 0) {
                                return l10n.enterValidAmount;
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
              const SizedBox(height: 20),

              // Date Picker
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                leading: const Icon(Icons.calendar_today_outlined),
                title: Text(l10n.date),
                subtitle: Text(
                  DateHelper.format(_selectedDate),
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: _selectDate,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),

              // Item name (for credit only)
              if (widget.isCredit) ...[
                const SizedBox(height: 16),
                TextFormField(
                  controller: _itemController,
                  decoration: InputDecoration(
                    labelText: l10n.itemNameOptional,
                    prefixIcon: const Icon(Icons.shopping_bag_outlined),
                    hintText: 'e.g. Rice + Oil',
                  ),
                ),
              ],

              // Payment method (for payment only)
              if (!widget.isCredit) ...[
                const SizedBox(height: 16),
                Text(
                  l10n.paymentMethod,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  children: PaymentMethod.values.map((method) {
                    final selected = _paymentMethod == method;
                    final methodLabel = switch (method) {
                      PaymentMethod.cash => l10n.cash,
                      PaymentMethod.upi => l10n.upi,
                      PaymentMethod.bankTransfer => l10n.bankTransfer,
                      PaymentMethod.other => l10n.other,
                    };
                    return ChoiceChip(
                      label: Text(
                          '${method.icon} $methodLabel'),
                      selected: selected,
                      onSelected: (_) =>
                          setState(() => _paymentMethod = method),
                      selectedColor: Theme.of(context).colorScheme.primary,
                      labelStyle: TextStyle(
                        color: selected ? Colors.white : null,
                        fontWeight: FontWeight.w500,
                      ),
                    );
                  }).toList(),
                ),
              ],

              const SizedBox(height: 16),
              TextFormField(
                controller: _notesController,
                maxLines: 2,
                decoration: InputDecoration(
                  labelText: l10n.notesOptional,
                  prefixIcon: const Icon(Icons.notes_outlined),
                  alignLabelWithHint: true,
                ),
              ),

              const SizedBox(height: 32),
              SizedBox(
                height: 52,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _handleSave,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: widget.isCredit
                        ? AppColors.danger
                        : AppColors.success,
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
                            Text(l10n.saving,
                                style: const TextStyle(color: Colors.white)),
                          ],
                        )
                      : Text(
                          l10n.save,
                          style: const TextStyle(color: Colors.white),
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
