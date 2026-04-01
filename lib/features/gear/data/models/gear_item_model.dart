import 'package:uuid/uuid.dart';

class GearItemModel {
  final String id;
  final String name;
  final int weight; // grammes
  final double price;
  final String brand;
  final String modelName;
  final String notes;
  final String affiliateLink;

  GearItemModel({
    String? id,
    required this.name,
    this.weight = 0,
    this.price = 0,
    this.brand = '',
    this.modelName = '',
    this.notes = '',
    this.affiliateLink = '',
  }) : id = id ?? const Uuid().v4();

  factory GearItemModel.fromMap(Map<String, dynamic> map) => GearItemModel(
        id: map['id'] as String,
        name: map['name'] as String,
        weight: map['weight'] as int? ?? 0,
        price: (map['price'] as num?)?.toDouble() ?? 0,
        brand: map['brand'] as String? ?? '',
        modelName: map['model_name'] as String? ?? '',
        notes: map['notes'] as String? ?? '',
        affiliateLink: map['affiliate_link'] as String? ?? '',
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'weight': weight,
        'price': price,
        'brand': brand,
        'model_name': modelName,
        'notes': notes,
        'affiliate_link': affiliateLink,
      };

  GearItemModel copyWith({
    String? name,
    int? weight,
    double? price,
    String? brand,
    String? modelName,
    String? notes,
    String? affiliateLink,
  }) =>
      GearItemModel(
        id: id,
        name: name ?? this.name,
        weight: weight ?? this.weight,
        price: price ?? this.price,
        brand: brand ?? this.brand,
        modelName: modelName ?? this.modelName,
        notes: notes ?? this.notes,
        affiliateLink: affiliateLink ?? this.affiliateLink,
      );
}
