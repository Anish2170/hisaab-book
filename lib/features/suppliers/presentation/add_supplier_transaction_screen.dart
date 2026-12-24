import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hisaab_book/core/l10n/app_localizations.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/constants/enums.dart';
import '../../../core/utils/date_helper.dart';
import '../../../core/utils/ux_helper.dart';
import '../data/supplier_repository.dart';
import '../../auth/data/auth_repository.dart';

class AddSupplierTransactionScreen extends ConsumerStatefulWidget {
  final String supplierId;
  final bool isPurchase;
  const AddSupplierTransactionScreen({super.key, required this.supplierId, required this.isPurchase});
  @override
  ConsumerState<AddSupplierTransactionScreen> createState() => _AddSupplierTransactionScreenState();
}

class _AddSupplierTransactionScreenState extends ConsumerState<AddSupplierTransactionScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _descController = TextEditingController();
  final _notesController = TextEditingController();
  DateTime _selectedDate = DateTime.now();
  PaymentMethod _paymentMethod = PaymentMethod.cash;
  bool _isLoading = false;

  @override
  void dispose() {
    _amountController.dispose();
    _descController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _handleSave() async {
    final l10n = AppLocalizations.of(context)!;
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);
    try {
      final repo = ref.read(supplierRepositoryProvider);
      final userId = ref.read(authRepositoryProvider).currentUserId ?? '';
      final amount = double.parse(_amountController.text.trim());
      if (widget.isPurchase) {
        await repo.addPurchase(supplierId: widget.supplierId, amount: amount, date: _selectedDate,
          description: _descController.text.trim().isEmpty ? null : _descController.text.trim(),
          notes: _notesController.text.trim().isEmpty ? null : _notesController.text.trim(), createdBy: userId);
      } else {
        await repo.recordPayment(supplierId: widget.supplierId, amount: amount, date: _selectedDate,
          paymentMethod: _paymentMethod,
          notes: _notesController.text.trim().isEmpty ? null : _notesController.text.trim(), createdBy: userId);
      }
      if (mounted) {
        final navigator = Navigator.of(context);
        navigator.pop();
        if (navigator.mounted) {
          SuccessDialog.show(
            navigator.context,
            message: l10n.transactionSaved,
            color: widget.isPurchase ? AppColors.warningDark : AppColors.success,
          );
        }
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.error)));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(title: Text(widget.isPurchase ? l10n.addPurchase : l10n.recordSupplierPayment)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(key: _formKey, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: widget.isPurchase ? AppColors.accentGradient : AppColors.successGradient),
              borderRadius: BorderRadius.circular(20)),
            // Dark scrim so the white amount stays readable on the amber gradient.
            foregroundDecoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.black.withValues(alpha: 0.25),
                  Colors.black.withValues(alpha: 0.0),
                ],
              ),
            ),
            child: Column(children: [
              Row(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('₹', style: TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w300)),
                const SizedBox(width: 4),
                Expanded(child: TextFormField(
                  controller: _amountController, keyboardType: TextInputType.number, textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white, fontSize: 36, fontWeight: FontWeight.w700),
                  decoration: InputDecoration(hintText: '0', hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.4), fontSize: 36, fontWeight: FontWeight.w700),
                    border: InputBorder.none, enabledBorder: InputBorder.none, focusedBorder: InputBorder.none, filled: false, contentPadding: EdgeInsets.zero),
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) return l10n.enterAmount;
                    final a = double.tryParse(v.trim());
                    if (a == null || a <= 0) return l10n.enterValidAmount;
                    return null;
                  },
                )),
              ]),
            ]),
          ),
          const SizedBox(height: 20),
          ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 4),
            leading: const Icon(Icons.calendar_today_outlined), title: Text(l10n.date),
            subtitle: Text(DateHelper.format(_selectedDate)),
            trailing: const Icon(Icons.chevron_right),
            onTap: () async { final d = await showDatePicker(context: context, initialDate: _selectedDate, firstDate: DateTime(2020), lastDate: DateTime.now()); if (d != null) setState(() => _selectedDate = d); },
          ),
          if (widget.isPurchase) ...[
            const SizedBox(height: 16),
            TextFormField(controller: _descController, decoration: InputDecoration(labelText: l10n.description, prefixIcon: const Icon(Icons.description_outlined))),
          ],
          if (!widget.isPurchase) ...[
            const SizedBox(height: 16),
            Text(l10n.paymentMethod, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
            const SizedBox(height: 10),
            Wrap(spacing: 8, children: PaymentMethod.values.map((m) {
              final sel = _paymentMethod == m;
              final label = switch (m) {
                PaymentMethod.cash => l10n.cash,
                PaymentMethod.upi => l10n.upi,
                PaymentMethod.bankTransfer => l10n.bankTransfer,
                PaymentMethod.other => l10n.other,
              };
              return ChoiceChip(label: Text('${m.icon} $label'), selected: sel,
                onSelected: (_) => setState(() => _paymentMethod = m),
                selectedColor: Theme.of(context).colorScheme.primary, labelStyle: TextStyle(color: sel ? Colors.white : null));
            }).toList()),
          ],
          const SizedBox(height: 16),
          TextFormField(controller: _notesController, maxLines: 2, decoration: InputDecoration(labelText: l10n.notesOptional, prefixIcon: const Icon(Icons.notes_outlined), alignLabelWithHint: true)),
          const SizedBox(height: 32),
          SizedBox(height: 52, child: ElevatedButton(onPressed: _isLoading ? null : _handleSave,
            style: ElevatedButton.styleFrom(backgroundColor: widget.isPurchase ? AppColors.warningDark : AppColors.success),
            child: _isLoading
                ? Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white)),
                    const SizedBox(width: 12),
                    Text(l10n.saving, style: const TextStyle(color: Colors.white)),
                  ])
                : Text(l10n.save, style: const TextStyle(color: Colors.white)))),
        ])),
      ),
    );
  }
}
