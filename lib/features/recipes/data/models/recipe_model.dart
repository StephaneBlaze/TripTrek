import 'package:uuid/uuid.dart';

class RecipeIngredient {
  final String id;
  final String recipeId;
  final String foodItemId;
  String foodName;
  double quantity;
  String unit;

  RecipeIngredient({
    String? id,
    required this.recipeId,
    required this.foodItemId,
    required this.foodName,
    this.quantity = 1,
    this.unit = 'g',
  }) : id = id ?? const Uuid().v4();

  factory RecipeIngredient.fromMap(Map<String, dynamic> map) =>
      RecipeIngredient(
        id: map['id'] as String,
        recipeId: map['recipe_id'] as String,
        foodItemId: map['food_item_id'] as String,
        foodName: map['food_name'] as String? ?? '',
        quantity: (map['quantity'] as num?)?.toDouble() ?? 1,
        unit: map['unit'] as String? ?? 'g',
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'recipe_id': recipeId,
        'food_item_id': foodItemId,
        'food_name': foodName,
        'quantity': quantity,
        'unit': unit,
      };
}

class RecipeHistoryEntry {
  final String id;
  final String recipeId;
  final String trekId;
  final String? entryId;
  final DateTime preparedAt;
  final int gasUsedMinutes;

  RecipeHistoryEntry({
    String? id,
    required this.recipeId,
    required this.trekId,
    this.entryId,
    required this.preparedAt,
    this.gasUsedMinutes = 0,
  }) : id = id ?? const Uuid().v4();

  factory RecipeHistoryEntry.fromMap(Map<String, dynamic> map) =>
      RecipeHistoryEntry(
        id: map['id'] as String,
        recipeId: map['recipe_id'] as String,
        trekId: map['trek_id'] as String,
        entryId: map['entry_id'] as String?,
        preparedAt: DateTime.parse(map['prepared_at'] as String),
        gasUsedMinutes: map['gas_used_minutes'] as int? ?? 0,
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'recipe_id': recipeId,
        'trek_id': trekId,
        'entry_id': entryId,
        'prepared_at': preparedAt.toIso8601String(),
        'gas_used_minutes': gasUsedMinutes,
      };
}

class RecipeModel {
  final String id;
  final String trekId;
  String name;
  int cookingTime; // minutes
  String instructions;
  String? photoPath;
  List<RecipeIngredient> ingredients;
  List<RecipeHistoryEntry> history;

  RecipeModel({
    String? id,
    required this.trekId,
    required this.name,
    this.cookingTime = 10,
    this.instructions = '',
    this.photoPath,
    this.ingredients = const [],
    this.history = const [],
  }) : id = id ?? const Uuid().v4();

  factory RecipeModel.fromMap(
    Map<String, dynamic> map, {
    List<RecipeIngredient> ingredients = const [],
    List<RecipeHistoryEntry> history = const [],
  }) =>
      RecipeModel(
        id: map['id'] as String,
        trekId: map['trek_id'] as String,
        name: map['name'] as String,
        cookingTime: map['cooking_time'] as int? ?? 10,
        instructions: map['instructions'] as String? ?? '',
        photoPath: map['photo_path'] as String?,
        ingredients: ingredients,
        history: history,
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'trek_id': trekId,
        'name': name,
        'cooking_time': cookingTime,
        'instructions': instructions,
        'photo_path': photoPath,
      };

  RecipeModel copyWith({
    String? name,
    int? cookingTime,
    String? instructions,
    String? photoPath,
    List<RecipeIngredient>? ingredients,
  }) =>
      RecipeModel(
        id: id,
        trekId: trekId,
        name: name ?? this.name,
        cookingTime: cookingTime ?? this.cookingTime,
        instructions: instructions ?? this.instructions,
        photoPath: photoPath ?? this.photoPath,
        ingredients: ingredients ?? this.ingredients,
        history: history,
      );
}
