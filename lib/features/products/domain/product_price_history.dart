import 'package:cloud_firestore/cloud_firestore.dart';

/// Price history log entry for tracking price updates over time
class ProductPriceHistory {
  final String id;
  final String productId;
  final double? oldSellingPrice;
  final double newSellingPrice;
  final double? oldCostPrice;
  final double? newCostPrice;
  final double? oldMinSellingPrice;
  final double? newMinSellingPrice;
  final String changedByUserId;
  final String changedByName;
  final DateTime timestamp;
  final String? note;

  const ProductPriceHistory({
    required this.id,
    required this.productId,
    this.oldSellingPrice,
    required this.newSellingPrice,
    this.oldCostPrice,
    this.newCostPrice,
    this.oldMinSellingPrice,
    this.newMinSellingPrice,
    required this.changedByUserId,
    required this.changedByName,
    required this.timestamp,
    this.note,
  });

  factory ProductPriceHistory.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    return ProductPriceHistory.fromMap(data, doc.id);
  }

  factory ProductPriceHistory.fromMap(Map<String, dynamic> data, String id) {
    DateTime parseDate(dynamic val) {
      if (val is Timestamp) return val.toDate();
      if (val is String) return DateTime.tryParse(val) ?? DateTime.now();
      if (val is DateTime) return val;
      return DateTime.now();
    }

    return ProductPriceHistory(
      id: id,
      productId: data['productId'] as String? ?? '',
      oldSellingPrice: (data['oldSellingPrice'] as num?)?.toDouble(),
      newSellingPrice: (data['newSellingPrice'] as num?)?.toDouble() ?? 0.0,
      oldCostPrice: (data['oldCostPrice'] as num?)?.toDouble(),
      newCostPrice: (data['newCostPrice'] as num?)?.toDouble(),
      oldMinSellingPrice: (data['oldMinSellingPrice'] as num?)?.toDouble(),
      newMinSellingPrice: (data['newMinSellingPrice'] as num?)?.toDouble(),
      changedByUserId: data['changedByUserId'] as String? ?? '',
      changedByName: data['changedByName'] as String? ?? 'User',
      timestamp: parseDate(data['timestamp']),
      note: data['note'] as String?,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'productId': productId,
      'oldSellingPrice': oldSellingPrice,
      'newSellingPrice': newSellingPrice,
      'oldCostPrice': oldCostPrice,
      'newCostPrice': newCostPrice,
      'oldMinSellingPrice': oldMinSellingPrice,
      'newMinSellingPrice': newMinSellingPrice,
      'changedByUserId': changedByUserId,
      'changedByName': changedByName,
      'timestamp': Timestamp.fromDate(timestamp),
      'note': note,
    };
  }
}

