import 'package:cloud_firestore/cloud_firestore.dart';

/// Product entity for shop inventory and pricing
class Product {
  final String id;
  final String name;
  final String category;
  final double? costPrice;
  final double sellingPrice;
  final double? minSellingPrice;
  final String? notes;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String createdBy;
  final String createdByName;
  final String lastUpdatedBy;
  final String lastUpdatedByName;
  final bool isDeleted;

  const Product({
    required this.id,
    required this.name,
    required this.category,
    this.costPrice,
    required this.sellingPrice,
    this.minSellingPrice,
    this.notes,
    required this.createdAt,
    required this.updatedAt,
    required this.createdBy,
    this.createdByName = 'Owner',
    required this.lastUpdatedBy,
    this.lastUpdatedByName = 'Owner',
    this.isDeleted = false,
  });

  /// Check whether the current selling price is below the minimum selling price
  bool get hasMinPriceWarning {
    if (minSellingPrice == null) return false;
    return sellingPrice < minSellingPrice!;
  }

  /// Check whether a given price would trigger a warning
  bool isPriceBelowMin(double price) {
    if (minSellingPrice == null) return false;
    return price < minSellingPrice!;
  }

  factory Product.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    return Product.fromMap(data, doc.id);
  }

  factory Product.fromMap(Map<String, dynamic> data, String id) {
    DateTime parseDate(dynamic val) {
      if (val is Timestamp) return val.toDate();
      if (val is String) return DateTime.tryParse(val) ?? DateTime.now();
      if (val is DateTime) return val;
      return DateTime.now();
    }

    return Product(
      id: id,
      name: data['name'] as String? ?? '',
      category: data['category'] as String? ?? '',
      costPrice: (data['costPrice'] as num?)?.toDouble(),
      sellingPrice: (data['sellingPrice'] as num?)?.toDouble() ?? 0.0,
      minSellingPrice: (data['minSellingPrice'] as num?)?.toDouble(),
      notes: data['notes'] as String?,
      createdAt: parseDate(data['createdAt']),
      updatedAt: parseDate(data['updatedAt']),
      createdBy: data['createdBy'] as String? ?? '',
      createdByName: data['createdByName'] as String? ?? 'Owner',
      lastUpdatedBy: data['lastUpdatedBy'] as String? ?? '',
      lastUpdatedByName: data['lastUpdatedByName'] as String? ?? 'Owner',
      isDeleted: data['isDeleted'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      'category': category,
      'costPrice': costPrice,
      'sellingPrice': sellingPrice,
      'minSellingPrice': minSellingPrice,
      'notes': notes,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
      'createdBy': createdBy,
      'createdByName': createdByName,
      'lastUpdatedBy': lastUpdatedBy,
      'lastUpdatedByName': lastUpdatedByName,
      'isDeleted': isDeleted,
    };
  }

  Product copyWith({
    String? id,
    String? name,
    String? category,
    double? costPrice,
    double? sellingPrice,
    double? minSellingPrice,
    String? notes,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? createdBy,
    String? createdByName,
    String? lastUpdatedBy,
    String? lastUpdatedByName,
    bool? isDeleted,
    bool clearCostPrice = false,
    bool clearMinSellingPrice = false,
    bool clearNotes = false,
  }) {
    return Product(
      id: id ?? this.id,
      name: name ?? this.name,
      category: category ?? this.category,
      costPrice: clearCostPrice ? null : (costPrice ?? this.costPrice),
      sellingPrice: sellingPrice ?? this.sellingPrice,
      minSellingPrice: clearMinSellingPrice ? null : (minSellingPrice ?? this.minSellingPrice),
      notes: clearNotes ? null : (notes ?? this.notes),
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      createdBy: createdBy ?? this.createdBy,
      createdByName: createdByName ?? this.createdByName,
      lastUpdatedBy: lastUpdatedBy ?? this.lastUpdatedBy,
      lastUpdatedByName: lastUpdatedByName ?? this.lastUpdatedByName,
      isDeleted: isDeleted ?? this.isDeleted,
    );
  }
}

