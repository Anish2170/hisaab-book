import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hisaab_book/core/l10n/app_localizations.dart';
import '../../../core/constants/enums.dart';
import '../../../core/utils/date_helper.dart';
import '../../../core/utils/ux_helper.dart';
import '../data/expense_repository.dart';
import '../domain/expense.dart';
import '../../auth/data/auth_repository.dart';

class AddExpenseScreen extends ConsumerStatefulWidget {
  const AddExpenseScreen({super.key});
  @override
  ConsumerState<AddExpenseScreen> createState() => _AddExpenseScreenState();
}

class _AddExpenseScreenState extends ConsumerState<AddExpenseScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _notesController = TextEditingController();
  DateTime _selectedDate = DateTime.now();
  ExpenseCategory _category = ExpenseCategory.shopExpense;
  bool _isLoading = false;

  @override
  void dispose() { _amountController.dispose(); _notesController.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.addExpense)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(key: _formKey, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          TextFormField(controller: _amountController, keyboardType: TextInputType.number,
            decoration: InputDecoration(labelText: l10n.amount, prefixIcon: const Icon(Icons.currency_rupee), prefixText: '₹ '),
            validator: (v) { if (v == null || v.trim().isEmpty) return l10n.enterAmount; if (double.tryParse(v) == null) return l10n.invalidAmount; return null; }),
          const SizedBox(height: 16),
          Text(l10n.category, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
          const SizedBox(height: 10),
          Wrap(spacing: 8, runSpacing: 8, children: ExpenseCategory.values.map((cat) {
            final sel = _category == cat;
            final label = switch (cat) {
              ExpenseCategory.personal => l10n.personal,
              ExpenseCategory.shopExpense => l10n.shopExpense,
              ExpenseCategory.emergency => l10n.emergency,
              ExpenseCategory.miscellaneous => l10n.miscellaneous,
            };
            return ChoiceChip(label: Text('${cat.icon} $label'), selected: sel,
              onSelected: (_) => setState(() => _category = cat),
              selectedColor: Theme.of(context).colorScheme.primary, labelStyle: TextStyle(color: sel ? Colors.white : null));
          }).toList()),
          const SizedBox(height: 16),
          ListTile(contentPadding: const EdgeInsets.symmetric(horizontal: 4),
            leading: const Icon(Icons.calendar_today_outlined), title: Text(l10n.date),
            subtitle: Text(DateHelper.format(_selectedDate)),
            trailing: const Icon(Icons.chevron_right),
            onTap: () async { final d = await showDatePicker(context: context, initialDate: _selectedDate, firstDate: DateTime(2020), lastDate: DateTime.now()); if (d != null) setState(() => _selectedDate = d); }),
          const SizedBox(height: 16),
          TextFormField(controller: _notesController, maxLines: 2, decoration: InputDecoration(labelText: l10n.notesOptional, prefixIcon: const Icon(Icons.notes_outlined), alignLabelWithHint: true)),
          const SizedBox(height: 32),
          SizedBox(height: 52, child: ElevatedButton(onPressed: _isLoading ? null : () async {
            final l10n = AppLocalizations.of(context)!;
            if (!_formKey.currentState!.validate()) return;
            setState(() => _isLoading = true);
            try {
              final repo = ref.read(expenseRepositoryProvider);
              final userId = ref.read(authRepositoryProvider).currentUserId ?? '';
              await repo.addExpense(Expense(id: '', amount: double.parse(_amountController.text.trim()),
                category: _category, date: _selectedDate, notes: _notesController.text.trim().isEmpty ? null : _notesController.text.trim(),
                createdBy: userId, createdAt: DateTime.now()));
              if (context.mounted) {
                final navigator = Navigator.of(context);
                navigator.pop();
                if (navigator.mounted) {
                  SuccessDialog.show(
                    navigator.context,
                    message: l10n.expenseSaved,
                  );
                }
              }
            } catch (_) { if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.error))); }
            finally { if (mounted) setState(() => _isLoading = false); }
          }, child: _isLoading ? Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white)),
            const SizedBox(width: 12),
            Text(l10n.saving),
          ]) : Text(l10n.save))),
        ])),
      ),
    );
  }
}
