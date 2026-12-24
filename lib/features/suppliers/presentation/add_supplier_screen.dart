import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hisaab_book/core/l10n/app_localizations.dart';
import '../../../core/utils/ux_helper.dart';
import '../data/supplier_repository.dart';
import '../domain/supplier.dart';
import '../../auth/data/auth_repository.dart';

class AddSupplierScreen extends ConsumerStatefulWidget {
  final String? supplierId;
  const AddSupplierScreen({super.key, this.supplierId});
  @override
  ConsumerState<AddSupplierScreen> createState() => _AddSupplierScreenState();
}

class _AddSupplierScreenState extends ConsumerState<AddSupplierScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _nicknameController = TextEditingController();
  final _contactController = TextEditingController();
  final _notesController = TextEditingController();
  bool _isLoading = false;
  bool get _isEditing => widget.supplierId != null;

  @override
  void initState() {
    super.initState();
    if (_isEditing) _loadSupplier();
  }

  Future<void> _loadSupplier() async {
    final suppliers = await ref.read(supplierRepositoryProvider).getSuppliers();
    final supplier = suppliers.where((s) => s.id == widget.supplierId).firstOrNull;
    if (supplier != null && mounted) {
      _nameController.text = supplier.name;
      _nicknameController.text = supplier.nickname ?? '';
      _contactController.text = supplier.contactNumber ?? '';
      _notesController.text = supplier.notes ?? '';
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _nicknameController.dispose();
    _contactController.dispose();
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
      final now = DateTime.now();
      if (_isEditing) {
        final suppliers = await repo.getSuppliers();
        final existing = suppliers.where((s) => s.id == widget.supplierId).firstOrNull;
        if (existing != null) {
          await repo.updateSupplier(existing.copyWith(
            name: _nameController.text.trim(),
            nickname: _nicknameController.text.trim().isEmpty ? null : _nicknameController.text.trim(),
            contactNumber: _contactController.text.trim().isEmpty ? null : _contactController.text.trim(),
            notes: _notesController.text.trim().isEmpty ? null : _notesController.text.trim(),
            updatedAt: now,
          ));
        }
      } else {
        await repo.addSupplier(Supplier(
          id: '',
          name: _nameController.text.trim(),
          nickname: _nicknameController.text.trim().isEmpty ? null : _nicknameController.text.trim(),
          contactNumber: _contactController.text.trim().isEmpty ? null : _contactController.text.trim(),
          notes: _notesController.text.trim().isEmpty ? null : _notesController.text.trim(),
          createdBy: userId,
          createdAt: now,
          updatedAt: now,
        ));
      }
      if (mounted) {
        final navigator = Navigator.of(context);
        navigator.pop();
        if (navigator.mounted) {
          SuccessDialog.show(
            navigator.context,
            message: l10n.supplierSaved,
          );
        }
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.error)));
    } finally { if (mounted) setState(() => _isLoading = false); }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(title: Text(_isEditing ? l10n.editSupplier : l10n.addSupplier)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(key: _formKey, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          TextFormField(controller: _nameController, textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(labelText: l10n.supplierName, prefixIcon: const Icon(Icons.business_outlined)),
            validator: (v) => (v == null || v.trim().isEmpty) ? l10n.enterName : null),
          const SizedBox(height: 16),
          TextFormField(controller: _nicknameController, textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(labelText: l10n.nicknameOptional, prefixIcon: const Icon(Icons.assignment_ind_outlined)),
          ),
          const SizedBox(height: 16),
          TextFormField(controller: _contactController, keyboardType: TextInputType.phone,
            decoration: InputDecoration(labelText: l10n.contactNumber, prefixIcon: const Icon(Icons.phone_outlined))),
          const SizedBox(height: 16),
          TextFormField(controller: _notesController, maxLines: 3,
            decoration: InputDecoration(labelText: l10n.notesOptional, prefixIcon: const Icon(Icons.notes_outlined), alignLabelWithHint: true)),
          const SizedBox(height: 32),
          SizedBox(height: 52, child: ElevatedButton(onPressed: _isLoading ? null : _handleSave,
            child: _isLoading ? Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white)),
              const SizedBox(width: 12),
              Text(l10n.saving),
            ]) : Text(l10n.save))),
        ])),
      ),
    );
  }
}
