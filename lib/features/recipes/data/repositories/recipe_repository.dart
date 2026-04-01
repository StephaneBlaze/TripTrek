import 'package:triptrek/core/database/database_helper.dart';
import 'package:triptrek/features/recipes/data/models/recipe_model.dart';
import 'package:triptrek/features/recipes/data/models/gas_cartridge_model.dart';

class RecipeRepository {
  final DatabaseHelper _db;
  RecipeRepository(this._db);

  Future<List<RecipeModel>> getByTrekId(String trekId) async {
    final db = await _db.database;
    final rows = await db.query(
      'recipes',
      where: 'trek_id = ?',
      whereArgs: [trekId],
      orderBy: 'name ASC',
    );
    final recipes = <RecipeModel>[];
    for (final row in rows) {
      final id = row['id'] as String;
      final ingredients = await _getIngredients(id);
      final history = await _getHistory(id);
      recipes.add(RecipeModel.fromMap(row,
          ingredients: ingredients, history: history));
    }
    return recipes;
  }

  Future<List<RecipeIngredient>> _getIngredients(String recipeId) async {
    final db = await _db.database;
    final rows = await db.query('recipe_ingredients',
        where: 'recipe_id = ?', whereArgs: [recipeId]);
    return rows.map(RecipeIngredient.fromMap).toList();
  }

  Future<List<RecipeHistoryEntry>> _getHistory(String recipeId) async {
    final db = await _db.database;
    final rows = await db.query('recipe_history',
        where: 'recipe_id = ?',
        whereArgs: [recipeId],
        orderBy: 'prepared_at DESC');
    return rows.map(RecipeHistoryEntry.fromMap).toList();
  }

  Future<void> create(RecipeModel recipe) async {
    final db = await _db.database;
    await db.insert('recipes', recipe.toMap());
    for (final ing in recipe.ingredients) {
      await db.insert('recipe_ingredients', ing.toMap());
    }
  }

  Future<void> update(RecipeModel recipe) async {
    final db = await _db.database;
    await db.update('recipes', recipe.toMap(),
        where: 'id = ?', whereArgs: [recipe.id]);
    await db.delete('recipe_ingredients',
        where: 'recipe_id = ?', whereArgs: [recipe.id]);
    for (final ing in recipe.ingredients) {
      await db.insert('recipe_ingredients', ing.toMap());
    }
  }

  Future<void> delete(String id) async {
    final db = await _db.database;
    await db.delete('recipes', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> addHistoryEntry(RecipeHistoryEntry entry) async {
    final db = await _db.database;
    await db.insert('recipe_history', entry.toMap());
  }

  // --- Gas cartridges ---

  Future<List<GasCartridgeModel>> getCartridges(String trekId) async {
    final db = await _db.database;
    final rows = await db.query('gas_cartridges',
        where: 'trek_id = ?',
        whereArgs: [trekId],
        orderBy: 'is_active DESC, created_at DESC');
    return rows.map(GasCartridgeModel.fromMap).toList();
  }

  Future<GasCartridgeModel?> getActiveCartridge(String trekId) async {
    final db = await _db.database;
    final rows = await db.query('gas_cartridges',
        where: 'trek_id = ? AND is_active = 1',
        whereArgs: [trekId],
        limit: 1);
    if (rows.isEmpty) return null;
    return GasCartridgeModel.fromMap(rows.first);
  }

  Future<void> createCartridge(GasCartridgeModel cartridge) async {
    final db = await _db.database;
    await db.insert('gas_cartridges', cartridge.toMap());
  }

  Future<void> updateCartridge(GasCartridgeModel cartridge) async {
    final db = await _db.database;
    await db.update('gas_cartridges', cartridge.toMap(),
        where: 'id = ?', whereArgs: [cartridge.id]);
  }

  Future<void> consumeGas(String trekId, int minutes) async {
    final db = await _db.database;
    await db.rawUpdate('''
      UPDATE gas_cartridges
      SET used_minutes = MIN(total_minutes, used_minutes + ?)
      WHERE trek_id = ? AND is_active = 1
    ''', [minutes, trekId]);
  }

  Future<void> consumeIngredients(String recipeId) async {
    final db = await _db.database;
    final ingredients = await _getIngredients(recipeId);
    for (final ing in ingredients) {
      await db.rawUpdate('''
        UPDATE food_items
        SET remaining_quantity = MAX(0, remaining_quantity - ?)
        WHERE id = ?
      ''', [ing.quantity, ing.foodItemId]);
    }
  }
}
