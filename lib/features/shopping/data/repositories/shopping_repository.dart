import 'package:triptrek/core/database/database_helper.dart';
import 'package:triptrek/features/shopping/data/models/shopping_item_model.dart';

class ShoppingRepository {
  final DatabaseHelper _db;
  ShoppingRepository(this._db);

  Future<List<ShoppingItemModel>> getByTrekId(String trekId) async {
    final db = await _db.database;
    final rows = await db.query(
      'shopping_items',
      where: 'trek_id = ?',
      whereArgs: [trekId],
      orderBy: 'is_purchased ASC, name ASC',
    );
    return rows.map(ShoppingItemModel.fromMap).toList();
  }

  Future<void> create(ShoppingItemModel item) async {
    final db = await _db.database;
    await db.insert('shopping_items', item.toMap());
  }

  Future<void> update(ShoppingItemModel item) async {
    final db = await _db.database;
    await db.update('shopping_items', item.toMap(),
        where: 'id = ?', whereArgs: [item.id]);
  }

  Future<void> delete(String id) async {
    final db = await _db.database;
    await db.delete('shopping_items', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> deletePurchased(String trekId) async {
    final db = await _db.database;
    await db.delete('shopping_items',
        where: 'trek_id = ? AND is_purchased = 1', whereArgs: [trekId]);
  }
}
