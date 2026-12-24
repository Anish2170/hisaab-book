import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/constants/enums.dart';

/// Customer entity for the digital ledger
class Customer {
  final String id;
  final String name;
  final String? nickname;
  final String? mobile;
  final String? photoPath;
  final String? notes;
  final double totalCredit;
  final double totalPaid;
  final double outstandingBalance;
  final double? creditLimit;
  final RiskStatus riskStatus;
  final DateTime? lastTransactionDate;
  final String createdBy;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Customer({
    required this.id,
    required this.name,
    this.nickname,
    this.mobile,
    this.photoPath,
    this.notes,
    this.totalCredit = 0,
    this.totalPaid = 0,
    this.outstandingBalance = 0,
    this.creditLimit,
    this.riskStatus = RiskStatus.safe,
    this.lastTransactionDate,
    required this.createdBy,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Customer.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Customer(
      id: doc.id,
      name: data['name'] ?? '',
      nickname: data['nickname'],
      mobile: data['mobile'],
      photoPath: data['photoPath'],
      notes: data['notes'],
      totalCredit: (data['totalCredit'] ?? 0).toDouble(),
      totalPaid: (data['totalPaid'] ?? 0).toDouble(),
      outstandingBalance: (data['outstandingBalance'] ?? 0).toDouble(),
      creditLimit: data['creditLimit']?.toDouble(),
      riskStatus: RiskStatus.values.firstWhere(
        (r) => r.name == data['riskStatus'],
        orElse: () => RiskStatus.safe,
      ),
      lastTransactionDate:
          (data['lastTransactionDate'] as Timestamp?)?.toDate(),
      createdBy: data['createdBy'] ?? '',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      'nickname': nickname,
      'mobile': mobile,
      'photoPath': photoPath,
      'notes': notes,
      'totalCredit': totalCredit,
      'totalPaid': totalPaid,
      'outstandingBalance': outstandingBalance,
      'creditLimit': creditLimit,
      'riskStatus': riskStatus.name,
      'lastTransactionDate': lastTransactionDate != null
          ? Timestamp.fromDate(lastTransactionDate!)
          : null,
      'createdBy': createdBy,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  Customer copyWith({
    String? name,
    String? nickname,
    String? mobile,
    String? photoPath,
    String? notes,
    double? totalCredit,
    double? totalPaid,
    double? outstandingBalance,
    double? creditLimit,
    RiskStatus? riskStatus,
    DateTime? lastTransactionDate,
    DateTime? updatedAt,
  }) {
    return Customer(
      id: id,
      name: name ?? this.name,
      nickname: nickname ?? this.nickname,
      mobile: mobile ?? this.mobile,
      photoPath: photoPath ?? this.photoPath,
      notes: notes ?? this.notes,
      totalCredit: totalCredit ?? this.totalCredit,
      totalPaid: totalPaid ?? this.totalPaid,
      outstandingBalance: outstandingBalance ?? this.outstandingBalance,
      creditLimit: creditLimit ?? this.creditLimit,
      riskStatus: riskStatus ?? this.riskStatus,
      lastTransactionDate: lastTransactionDate ?? this.lastTransactionDate,
      createdBy: createdBy,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  /// Check if customer has exceeded credit limit
  bool get isOverCreditLimit =>
      creditLimit != null && outstandingBalance > creditLimit!;

  /// Get initials for avatar
  String get initials {
    final parts = name.trim().split(' ');
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return name.isNotEmpty ? name[0].toUpperCase() : '?';
  }
}
