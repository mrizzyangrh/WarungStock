import 'package:cloud_firestore/cloud_firestore.dart';

/// Model representasi data inventaris warung pada Firestore.
/// Path dokumen Firestore: `users/{uid}/items/{itemId}`
class ItemModel {
  final String id;
  final String name;
  final int stock;
  final double price;
  final String category;
  final String unit;
  final int lowStockThreshold;
  final String? photoBase64;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const ItemModel({
    required this.id,
    required this.name,
    required this.stock,
    required this.price,
    this.category = 'Sembako',
    this.unit = 'unit',
    this.lowStockThreshold = 5,
    this.photoBase64,
    this.createdAt,
    this.updatedAt,
  });

  /// Factory untuk membuat ItemModel dari data DocumentSnapshot Firestore.
  factory ItemModel.fromFirestore(DocumentSnapshot doc) {
    final raw = doc.data();
    final data = raw is Map<String, dynamic> ? raw : <String, dynamic>{};
    return ItemModel.fromMap(data, doc.id);
  }

  /// Factory untuk membuat ItemModel dari Map data dengan id dokumen eksplisit.
  factory ItemModel.fromMap(Map<String, dynamic> data, String id) {
    final rawCategory = (data['category'] as String?)?.trim();
    final rawUnit = (data['unit'] as String?)?.trim();
    final rawPhoto = (data['photoBase64'] as String?)?.trim();

    return ItemModel(
      id: id,
      name: (data['name'] as String?)?.trim() ?? '',
      stock: (data['stock'] is num) ? (data['stock'] as num).toInt() : 0,
      price: (data['price'] is num) ? (data['price'] as num).toDouble() : 0.0,
      category: (rawCategory != null && rawCategory.isNotEmpty)
          ? rawCategory
          : 'Sembako',
      unit: (rawUnit != null && rawUnit.isNotEmpty) ? rawUnit : 'unit',
      lowStockThreshold: (data['lowStockThreshold'] is num)
          ? (data['lowStockThreshold'] as num).toInt()
          : 5,
      photoBase64: (rawPhoto != null && rawPhoto.isNotEmpty) ? rawPhoto : null,
      createdAt: _parseDateTime(data['createdAt']),
      updatedAt: _parseDateTime(data['updatedAt']),
    );
  }

  /// Konversi data model ke Map untuk penyimpanan Firestore.
  Map<String, dynamic> toMap() {
    return {
      'name': name.trim(),
      'stock': stock,
      'price': price,
      'category': category.trim(),
      'unit': unit.trim(),
      'lowStockThreshold': lowStockThreshold,
      if (photoBase64 != null && photoBase64!.isNotEmpty)
        'photoBase64': photoBase64,
      if (createdAt != null) 'createdAt': Timestamp.fromDate(createdAt!),
      if (updatedAt != null) 'updatedAt': Timestamp.fromDate(updatedAt!),
    };
  }

  /// Helper untuk membuat salinan instance dengan beberapa properti yang diubah.
  ItemModel copyWith({
    String? id,
    String? name,
    int? stock,
    double? price,
    String? category,
    String? unit,
    int? lowStockThreshold,
    String? photoBase64,
    bool clearPhoto = false,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return ItemModel(
      id: id ?? this.id,
      name: name ?? this.name,
      stock: stock ?? this.stock,
      price: price ?? this.price,
      category: category ?? this.category,
      unit: unit ?? this.unit,
      lowStockThreshold: lowStockThreshold ?? this.lowStockThreshold,
      photoBase64: clearPhoto ? null : (photoBase64 ?? this.photoBase64),
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  static DateTime? _parseDateTime(dynamic value) {
    if (value is Timestamp) {
      return value.toDate();
    } else if (value is DateTime) {
      return value;
    } else if (value is String) {
      return DateTime.tryParse(value);
    } else if (value is int) {
      return DateTime.fromMillisecondsSinceEpoch(value);
    }
    return null;
  }
}
