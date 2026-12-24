import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/constants/enums.dart';

/// Reminder entity for payment reminders
class Reminder {
  final String id;
  final String customerId;
  final String customerName;
  final String message;
  final ReminderType reminderType;
  final DateTime nextReminder;
  final bool isActive;
  final String createdBy;
  final DateTime createdAt;

  const Reminder({
    required this.id,
    required this.customerId,
    required this.customerName,
    required this.message,
    required this.reminderType,
    required this.nextReminder,
    this.isActive = true,
    required this.createdBy,
    required this.createdAt,
  });

  factory Reminder.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Reminder(
      id: doc.id,
      customerId: data['customerId'] ?? '',
      customerName: data['customerName'] ?? '',
      message: data['message'] ?? '',
      reminderType: ReminderType.values.firstWhere(
        (r) => r.name == data['reminderType'],
        orElse: () => ReminderType.daily,
      ),
      nextReminder:
          (data['nextReminder'] as Timestamp?)?.toDate() ?? DateTime.now(),
      isActive: data['isActive'] ?? true,
      createdBy: data['createdBy'] ?? '',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'customerId': customerId,
      'customerName': customerName,
      'message': message,
      'reminderType': reminderType.name,
      'nextReminder': Timestamp.fromDate(nextReminder),
      'isActive': isActive,
      'createdBy': createdBy,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}
