import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/constants/enums.dart';

/// Activity log entry for audit trail
class ActivityLog {
  final String id;
  final String userId;
  final String userName;
  final ActivityAction action;
  final String targetType;
  final String targetId;
  final String targetName;
  final String details;
  final double? amount;
  final DateTime timestamp;

  const ActivityLog({
    required this.id,
    required this.userId,
    required this.userName,
    required this.action,
    required this.targetType,
    required this.targetId,
    required this.targetName,
    required this.details,
    this.amount,
    required this.timestamp,
  });

  factory ActivityLog.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return ActivityLog(
      id: doc.id,
      userId: data['userId'] ?? '',
      userName: data['userName'] ?? '',
      action: ActivityAction.values.firstWhere(
        (a) => a.name == data['action'],
        orElse: () => ActivityAction.addedCredit,
      ),
      targetType: data['targetType'] ?? '',
      targetId: data['targetId'] ?? '',
      targetName: data['targetName'] ?? '',
      details: data['details'] ?? '',
      amount: data['amount']?.toDouble(),
      timestamp:
          (data['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'userName': userName,
      'action': action.name,
      'targetType': targetType,
      'targetId': targetId,
      'targetName': targetName,
      'details': details,
      'amount': amount,
      'timestamp': Timestamp.fromDate(timestamp),
    };
  }
}
