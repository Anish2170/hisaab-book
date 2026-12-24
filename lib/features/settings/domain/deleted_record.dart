import 'package:cloud_firestore/cloud_firestore.dart';

/// Deleted record entity for recycle bin functionality
class DeletedRecord {
  final String id;
  final String originalCollection;
  final String originalId;
  final Map<String, dynamic> data;
  final String deletedBy;
  final DateTime deletedAt;
  final DateTime expiresAt;

  const DeletedRecord({
    required this.id,
    required this.originalCollection,
    required this.originalId,
    required this.data,
    required this.deletedBy,
    required this.deletedAt,
    required this.expiresAt,
  });

  factory DeletedRecord.fromFirestore(DocumentSnapshot doc) {
    final docData = doc.data() as Map<String, dynamic>;
    return DeletedRecord(
      id: doc.id,
      originalCollection: docData['originalCollection'] ?? '',
      originalId: docData['originalId'] ?? '',
      data: Map<String, dynamic>.from(docData['data'] ?? {}),
      deletedBy: docData['deletedBy'] ?? '',
      deletedAt:
          (docData['deletedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      expiresAt:
          (docData['expiresAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'originalCollection': originalCollection,
      'originalId': originalId,
      'data': data,
      'deletedBy': deletedBy,
      'deletedAt': Timestamp.fromDate(deletedAt),
      'expiresAt': Timestamp.fromDate(expiresAt),
    };
  }

  /// Days remaining before permanent deletion
  int get daysRemaining {
    final remaining = expiresAt.difference(DateTime.now()).inDays;
    return remaining > 0 ? remaining : 0;
  }

  /// Check if expired
  bool get isExpired => DateTime.now().isAfter(expiresAt);

  /// Get a readable name from the stored data
  String get displayName => data['name'] ?? data['customerName'] ?? 'Unknown';
}
