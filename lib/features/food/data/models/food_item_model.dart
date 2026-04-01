import 'package:uuid/uuid.dart';

enum FoodCategory {
  feculent,
  proteine,
  legume,
  legumineuse,
  condiment,
  boisson,
  snack,
  petitDejeuner,
}

extension FoodCategoryExt on FoodCategory {
  String get label => switch (this) {
        FoodCategory.feculent => 'Féculents',
        FoodCategory.proteine => 'Protéines',
        FoodCategory.legume => 'Légumes',
        FoodCategory.legumineuse => 'Légumineuses',
        FoodCategory.condiment => 'Condiments',
        FoodCategory.boisson => 'Boissons',
        FoodCategory.snack => 'Snacks',
        FoodCategory.petitDejeuner => 'Petit-déjeuner',
      };

  static FoodCategory fromString(String s) => FoodCategory.values.firstWhere(
      (e) => e.name == s,
      orElse: () => FoodCategory.snack);
}

class FoodItemModel {
  final String id;
  final String trekId;
  String name;
  double quantity;
  double remainingQuantity;
  String unit;
  int weight; // grammes
  double price;
  FoodCategory category;
  bool isPacked;

  FoodItemModel({
    String? id,
    required this.trekId,
    required this.name,
    this.quantity = 1,
    double? remainingQuantity,
    this.unit = 'g',
    this.weight = 0,
    this.price = 0,
    this.category = FoodCategory.snack,
    this.isPacked = false,
  })  : id = id ?? const Uuid().v4(),
        remainingQuantity = remainingQuantity ?? quantity;

  factory FoodItemModel.fromMap(Map<String, dynamic> map) => FoodItemModel(
        id: map['id'] as String,
        trekId: map['trek_id'] as String,
        name: map['name'] as String,
        quantity: (map['quantity'] as num?)?.toDouble() ?? 1,
        remainingQuantity:
            (map['remaining_quantity'] as num?)?.toDouble() ?? 1,
        unit: map['unit'] as String? ?? 'g',
        weight: map['weight'] as int? ?? 0,
        price: (map['price'] as num?)?.toDouble() ?? 0,
        category:
            FoodCategoryExt.fromString(map['category'] as String? ?? 'snack'),
        isPacked: (map['is_packed'] as int? ?? 0) == 1,
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'trek_id': trekId,
        'name': name,
        'quantity': quantity,
        'remaining_quantity': remainingQuantity,
        'unit': unit,
        'weight': weight,
        'price': price,
        'category': category.name,
        'is_packed': isPacked ? 1 : 0,
      };

  double get usedQuantity => quantity - remainingQuantity;
  double get wasteRatio =>
      quantity > 0 ? (quantity - remainingQuantity) / quantity : 0;

  FoodItemModel copyWith({
    String? name,
    double? quantity,
    double? remainingQuantity,
    String? unit,
    int? weight,
    double? price,
    FoodCategory? category,
    bool? isPacked,
  }) =>
      FoodItemModel(
        id: id,
        trekId: trekId,
        name: name ?? this.name,
        quantity: quantity ?? this.quantity,
        remainingQuantity: remainingQuantity ?? this.remainingQuantity,
        unit: unit ?? this.unit,
        weight: weight ?? this.weight,
        price: price ?? this.price,
        category: category ?? this.category,
        isPacked: isPacked ?? this.isPacked,
      );
}
