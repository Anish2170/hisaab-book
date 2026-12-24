import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_constants.dart';
import '../domain/expense.dart';
import '../../../core/utils/demo_data.dart';
import '../../auth/data/auth_repository.dart';

/// Provider for ExpenseRepository
final expenseRepositoryProvider = Provider<ExpenseRepository>((ref) {
  final authUserId = ref.watch(customAuthStateProvider);
  if (authUserId == 'demo_user_id') {
    return MockExpenseRepository(ref: ref);
  }
  return ExpenseRepository(firestore: FirebaseFirestore.instance);
});

/// Provider for expense stream
final expensesStreamProvider = StreamProvider<List<Expense>>((ref) {
  return ref.watch(expenseRepositoryProvider).watchExpenses();
});

class ExpenseRepository {
  final FirebaseFirestore? firestore;

  ExpenseRepository({required this.firestore});

  /// Lazily resolved Firestore instance; only touched by real (Firebase)
  /// code paths so demo/offline mode never requires Firebase.
  FirebaseFirestore get db => firestore ?? FirebaseFirestore.instance;

  CollectionReference get _expensesRef =>
      db.collection(AppConstants.expensesCollection);

  /// Watch all expenses (client-side filter + sort — equality + orderBy
  /// on different fields needs a composite index).
  Stream<List<Expense>> watchExpenses() {
    return _expensesRef.snapshots().map((snapshot) {
      final expenses = snapshot.docs
          .map((doc) => Expense.fromFirestore(doc))
          .where((e) => !e.isDeleted)
          .toList();
      expenses.sort((a, b) => b.date.compareTo(a.date));
      return expenses;
    });
  }

  /// Add an expense
  Future<String> addExpense(Expense expense) async {
    final doc = await _expensesRef.add(expense.toFirestore());
    return doc.id;
  }

  /// Delete an expense (soft delete)
  Future<void> deleteExpense(String expenseId) async {
    await _expensesRef.doc(expenseId).update({'isDeleted': true});
  }

  /// Get expenses by date range (client-side filter + sort).
  Future<List<Expense>> getExpensesByRange(
    DateTime start,
    DateTime end,
  ) async {
    final snapshot = await _expensesRef.get();
    final expenses = snapshot.docs
        .map((doc) => Expense.fromFirestore(doc))
        .where((e) => !e.isDeleted)
        .where((e) => !e.date.isBefore(start) && !e.date.isAfter(end))
        .toList();
    expenses.sort((a, b) => b.date.compareTo(a.date));
    return expenses;
  }

  /// Get total expenses for a date range
  Future<double> getTotalExpenses(DateTime start, DateTime end) async {
    final expenses = await getExpensesByRange(start, end);
    return expenses.fold<double>(0.0, (total, e) => total + e.amount);
  }
}

class MockExpenseRepository extends ExpenseRepository {
  final Ref ref;
  final DemoDataStore _store = DemoDataStore.instance;

  MockExpenseRepository({required this.ref}) : super(firestore: null);

  @override
  Stream<List<Expense>> watchExpenses() {
    Timer.run(() => _store.notifyExpenses());
    return _store.expensesController.stream;
  }

  @override
  Future<String> addExpense(Expense expense) async {
    final newExpense = Expense(
      id: 'e_${DateTime.now().millisecondsSinceEpoch}',
      amount: expense.amount,
      category: expense.category,
      date: expense.date,
      notes: expense.notes,
      createdBy: expense.createdBy,
      createdAt: expense.createdAt,
      isDeleted: expense.isDeleted,
    );
    _store.expenses.add(newExpense);
    _store.notifyExpenses();
    return newExpense.id;
  }

  @override
  Future<void> deleteExpense(String expenseId) async {
    _store.expenses.removeWhere((e) => e.id == expenseId);
    _store.notifyExpenses();
  }

  @override
  Future<List<Expense>> getExpensesByRange(DateTime start, DateTime end) async {
    return _store.expenses.where((e) {
      return e.date.isAfter(start.subtract(const Duration(seconds: 1))) &&
          e.date.isBefore(end.add(const Duration(seconds: 1)));
    }).toList();
  }

  @override
  Future<double> getTotalExpenses(DateTime start, DateTime end) async {
    final rangeExpenses = await getExpensesByRange(start, end);
    return rangeExpenses.fold<double>(0.0, (total, e) => total + e.amount);
  }
}
