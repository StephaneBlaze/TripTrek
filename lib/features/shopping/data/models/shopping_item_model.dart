import 'package:uuid/uuid.dart';

class ShoppingItemModel {
  final String id;
  final String trekId;
  String name;
  double estimatedPrice;
  bool isPurchased;

  ShoppingItemModel({
    String? id,
    required this.trekId,
    required this.name,
    this.estimatedPrice = 0,
    this.isPurchased = false,
  }) : id = id ?? const Uuid().v4();

  factory ShoppingItemModel.fromMap(Map<String, dynamic> map) =>
      ShoppingItemModel(
        id: map['id'] as String,
        trekId: map['trek_id'] as String,
        name: map['name'] as String,
        estimatedPrice: (map['estimated_price'] as num?)?.toDouble() ?? 0,
        isPurchased: (map['is_purchased'] as int? ?? 0) == 1,
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'trek_id': trekId,
        'name': name,
        'estimated_price': estimatedPrice,
        'is_purchased': isPurchased ? 1 : 0,
      };

  ShoppingItemModel copyWith({
    String? name,
    double? estimatedPrice,
    bool? isPurchased,
  }) =>
      ShoppingItemModel(
        id: id,
        trekId: trekId,
        name: name ?? this.name,
        estimatedPrice: estimatedPrice ?? this.estimatedPrice,
        isPurchased: isPurchased ?? this.isPurchased,
      );
}
