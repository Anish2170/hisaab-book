import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/utils/date_helper.dart';
import '../domain/daily_report.dart';
import '../../../core/utils/demo_data.dart';
import '../../auth/data/auth_repository.dart';
import '../../../core/constants/enums.dart';
import '../../customers/data/customer_repository.dart';

/// Provider for DailyReportRepository
final dailyReportRepositoryProvider = Provider<DailyReportRepository>((ref) {
  final authUserId = ref.watch(customAuthStateProvider);
  if (authUserId == 'demo_user_id') {
    return MockDailyReportRepository(ref: ref);
  }
  return DailyReportRepository(firestore: FirebaseFirestore.instance);
});

/// Provider for today's report
final todayReportProvider = StreamProvider<DailyReport?>((ref) {
  final dateKey = DateHelper.formatKey(DateTime.now());
  final reportDocStream = ref.watch(dailyReportRepositoryProvider).watchReport(dateKey);

  final customerRepo = ref.watch(customerRepositoryProvider);
  final todayStart = DateHelper.startOfDay(DateTime.now());
  final todayEnd = DateHelper.endOfDay(DateTime.now());
  final creditGivenStream = customerRepo
      .watchAllTransactionsByRange(todayStart, todayEnd)
      .map((txns) => txns
          .where((t) => t.type == TransactionType.credit)
          .fold<double>(0.0, (accumulated, t) => accumulated + t.amount));

  final controller = StreamController<DailyReport?>();
  
  DailyReport? currentReport;
  double currentCredit = 0.0;

  void emit() {
    if (controller.isClosed) return;
    final report = currentReport ?? DailyReport(
      id: dateKey,
      date: DateTime.now(),
      cashSales: 0.0,
      upiSales: 0.0,
      creditSales: 0.0,
      updatedAt: DateTime.now(),
    );
    controller.add(report.copyWith(creditSales: currentCredit));
  }

  final sub1 = reportDocStream.listen(
    (r) {
      currentReport = r;
      emit();
    },
    onError: (e) {
      if (!controller.isClosed) controller.addError(e);
    },
  );

  final sub2 = creditGivenStream.listen(
    (c) {
      currentCredit = c;
      emit();
    },
    onError: (e) {
      if (!controller.isClosed) controller.addError(e);
    },
  );

  ref.onDispose(() {
    sub1.cancel();
    sub2.cancel();
    controller.close();
  });

  return controller.stream;
});

class DailyReportRepository {
  final FirebaseFirestore? firestore;

  DailyReportRepository({required this.firestore});

  /// Lazily resolved Firestore instance; only touched by real (Firebase)
  /// code paths so demo/offline mode never requires Firebase.
  FirebaseFirestore get db => firestore ?? FirebaseFirestore.instance;

  CollectionReference get _reportsRef =>
      db.collection(AppConstants.dailyReportsCollection);

  /// Watch a report by date key
  Stream<DailyReport?> watchReport(String dateKey) {
    return _reportsRef.doc(dateKey).snapshots().map(
        (doc) => doc.exists ? DailyReport.fromFirestore(doc) : null);
  }

  /// Save or update a daily report
  Future<void> saveReport(DailyReport report) async {
    await _reportsRef.doc(report.id).set(
      report.toFirestore(),
      SetOptions(merge: true),
    );
  }

  /// Get reports for a date range
  Future<List<DailyReport>> getReportsByRange(
    DateTime start,
    DateTime end,
  ) async {
    final snapshot = await _reportsRef
        .where('date', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
        .where('date', isLessThanOrEqualTo: Timestamp.fromDate(end))
        .orderBy('date', descending: true)
        .get();
    return snapshot.docs
        .map((doc) => DailyReport.fromFirestore(doc))
        .toList();
  }

  /// Get total sales for a date range
  Future<double> getTotalSales(DateTime start, DateTime end) async {
    final reports = await getReportsByRange(start, end);
    return reports.fold<double>(0.0, (total, r) => total + r.totalSales);
  }
}

class MockDailyReportRepository extends DailyReportRepository {
  final Ref ref;
  final DemoDataStore _store = DemoDataStore.instance;

  MockDailyReportRepository({required this.ref}) : super(firestore: null);

  @override
  Stream<DailyReport?> watchReport(String dateKey) {
    final controller = _store.reportControllers.putIfAbsent(
      dateKey,
      () => StreamController<DailyReport?>.broadcast(),
    );
    Timer.run(() {
      controller.add(_store.dailyReports[dateKey]);
    });
    return controller.stream;
  }

  @override
  Future<void> saveReport(DailyReport report) async {
    _store.dailyReports[report.id] = report;
    if (_store.reportControllers.containsKey(report.id)) {
      _store.reportControllers[report.id]!.add(report);
    }
  }

  @override
  Future<List<DailyReport>> getReportsByRange(DateTime start, DateTime end) async {
    return _store.dailyReports.values.where((r) {
      return r.date.isAfter(start.subtract(const Duration(seconds: 1))) &&
          r.date.isBefore(end.add(const Duration(seconds: 1)));
    }).toList()
      ..sort((a, b) => b.date.compareTo(a.date));
  }

  @override
  Future<double> getTotalSales(DateTime start, DateTime end) async {
    final reports = await getReportsByRange(start, end);
    return reports.fold<double>(0.0, (total, r) => total + r.totalSales);
  }
}
