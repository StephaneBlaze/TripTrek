import 'package:triptrek/core/database/database_helper.dart';
import 'package:triptrek/features/food/data/models/food_item_model.dart';

class FoodRepository {
  final DatabaseHelper _db;
  FoodRepository(this._db);

  Future<List<FoodItemModel>> getByTrekId(String trekId) async {
    final db = await _db.database;
    final rows = await db.query(
      'food_items',
      where: 'trek_id = ?',
      whereArgs: [trekId],
      orderBy: 'category ASC, name ASC',
    );
    return rows.map(FoodItemModel.fromMap).toList();
  }

  Future<List<FoodItemModel>> getPackedByTrekId(String trekId) async {
    final db = await _db.database;
    final rows = await db.query(
      'food_items',
      where: 'trek_id = ? AND is_packed = 1',
      whereArgs: [trekId],
      orderBy: 'name ASC',
    );
    return rows.map(FoodItemModel.fromMap).toList();
  }

  Future<void> create(FoodItemModel item) async {
    final db = await _db.database;
    await db.insert('food_items', item.toMap());
  }

  Future<void> update(FoodItemModel item) async {
    final db = await _db.database;
    await db.update('food_items', item.toMap(),
        where: 'id = ?', whereArgs: [item.id]);
  }

  Future<void> delete(String id) async {
    final db = await _db.database;
    await db.delete('food_items', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> decrementQuantity(String id, double used) async {
    final db = await _db.database;
    await db.rawUpdate('''
      UPDATE food_items
      SET remaining_quantity = MAX(0, remaining_quantity - ?)
      WHERE id = ?
    ''', [used, id]);
  }
}
