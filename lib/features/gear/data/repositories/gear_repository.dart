import 'package:triptrek/core/database/database_helper.dart';
import 'package:triptrek/features/gear/data/models/gear_item_model.dart';

class GearRepository {
  final DatabaseHelper _db;
  GearRepository(this._db);

  Future<List<GearItemModel>> getAll({String? search}) async {
    final db = await _db.database;
    if (search != null && search.isNotEmpty) {
      final rows = await db.query(
        'gear_items',
        where: 'name LIKE ? OR brand LIKE ?',
        whereArgs: ['%$search%', '%$search%'],
        orderBy: 'name ASC',
      );
      return rows.map(GearItemModel.fromMap).toList();
    }
    final rows = await db.query('gear_items', orderBy: 'name ASC');
    return rows.map(GearItemModel.fromMap).toList();
  }

  Future<GearItemModel?> getById(String id) async {
    final db = await _db.database;
    final rows =
        await db.query('gear_items', where: 'id = ?', whereArgs: [id]);
    if (rows.isEmpty) return null;
    return GearItemModel.fromMap(rows.first);
  }

  Future<void> create(GearItemModel item) async {
    final db = await _db.database;
    await db.insert('gear_items', item.toMap());
  }

  Future<void> update(GearItemModel item) async {
    final db = await _db.database;
    await db.update('gear_items', item.toMap(),
        where: 'id = ?', whereArgs: [item.id]);
  }

  Future<void> delete(String id) async {
    final db = await _db.database;
    await db.delete('gear_items', where: 'id = ?', whereArgs: [id]);
  }
}
