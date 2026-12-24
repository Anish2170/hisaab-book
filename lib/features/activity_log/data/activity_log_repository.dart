import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/constants/enums.dart';
import '../../activity_log/domain/activity_log.dart';
import '../../../core/utils/demo_data.dart';
import '../../auth/data/auth_repository.dart';

/// Provider for ActivityLogRepository
final activityLogRepositoryProvider = Provider<ActivityLogRepository>((ref) {
  final authUserId = ref.watch(customAuthStateProvider);
  if (authUserId == 'demo_user_id') {
    return MockActivityLogRepository(ref: ref);
  }
  return ActivityLogRepository(firestore: FirebaseFirestore.instance);
});

/// Provider for activity log stream
final activityLogsStreamProvider = StreamProvider<List<ActivityLog>>((ref) {
  return ref.watch(activityLogRepositoryProvider).watchLogs();
});

class ActivityLogRepository {
  final FirebaseFirestore? firestore;

  ActivityLogRepository({required this.firestore});

  /// Lazily resolved Firestore instance; only touched by real (Firebase)
  /// code paths so demo/offline mode never requires Firebase.
  FirebaseFirestore get db => firestore ?? FirebaseFirestore.instance;

  CollectionReference get _logsRef =>
      db.collection(AppConstants.activityLogsCollection);

  /// Log an activity
  Future<void> log({
    required String userId,
    required String userName,
    required ActivityAction action,
    required String targetType,
    required String targetId,
    required String targetName,
    required String details,
    double? amount,
  }) async {
    await _logsRef.add({
      'userId': userId,
      'userName': userName,
      'action': action.name,
      'targetType': targetType,
      'targetId': targetId,
      'targetName': targetName,
      'details': details,
      'amount': amount,
      'timestamp': Timestamp.now(),
    });
  }

  /// Watch all logs
  Stream<List<ActivityLog>> watchLogs({int limit = 50}) {
    return _logsRef
        .orderBy('timestamp', descending: true)
        .limit(limit)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => ActivityLog.fromFirestore(doc)).toList());
  }

  /// Get logs for a specific date range
  Future<List<ActivityLog>> getLogsByDateRange(
    DateTime start,
    DateTime end,
  ) async {
    final snapshot = await _logsRef
        .where('timestamp', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
        .where('timestamp', isLessThanOrEqualTo: Timestamp.fromDate(end))
        .orderBy('timestamp', descending: true)
        .get();
    return snapshot.docs
        .map((doc) => ActivityLog.fromFirestore(doc))
        .toList();
  }
}

class MockActivityLogRepository extends ActivityLogRepository {
  final Ref ref;
  final DemoDataStore _store = DemoDataStore.instance;

  MockActivityLogRepository({required this.ref})
      : super(firestore: null);

  @override
  Future<void> log({
    required String userId,
    required String userName,
    required ActivityAction action,
    required String targetType,
    required String targetId,
    required String targetName,
    required String details,
    double? amount,
  }) async {
    final newLog = ActivityLog(
      id: 'log_${DateTime.now().millisecondsSinceEpoch}',
      userId: userId,
      userName: userName,
      action: action,
      targetType: targetType,
      targetId: targetId,
      targetName: targetName,
      details: details,
      amount: amount,
      timestamp: DateTime.now(),
    );
    _store.activityLogs.insert(0, newLog);
    _store.notifyActivityLogs();
  }

  @override
  Stream<List<ActivityLog>> watchLogs({int limit = 50}) {
    Timer.run(() => _store.notifyActivityLogs());
    return _store.activityLogsController.stream.map(
      (logs) => logs.take(limit).toList(),
    );
  }

  @override
  Future<List<ActivityLog>> getLogsByDateRange(
    DateTime start,
    DateTime end,
  ) async {
    return _store.activityLogs
        .where((l) => l.timestamp.isAfter(start) && l.timestamp.isBefore(end))
        .toList();
  }
}

