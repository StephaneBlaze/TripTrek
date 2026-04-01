import 'package:triptrek/core/database/database_helper.dart';
import 'package:triptrek/features/treks/data/models/trek_model.dart';

class TrekRepository {
  final DatabaseHelper _db;
  TrekRepository(this._db);

  Future<List<TrekModel>> getAll() async {
    final db = await _db.database;
    final rows = await db.query('treks', orderBy: 'start_date DESC');
    final treks = rows.map(TrekModel.fromMap).toList();

    for (final trek in treks) {
      await _fillStats(db, trek);
    }
    return treks;
  }

  Future<TrekModel?> getById(String id) async {
    final db = await _db.database;
    final rows = await db.query('treks', where: 'id = ?', whereArgs: [id]);
    if (rows.isEmpty) return null;
    final trek = TrekModel.fromMap(rows.first);
    await _fillStats(db, trek);
    return trek;
  }

  Future<void> _fillStats(dynamic db, TrekModel trek) async {
    final stats = await db.rawQuery('''
      SELECT COUNT(*) as count,
             SUM(distance) as total_distance,
             SUM(daily_cost) as total_cost,
             SUM(d_plus) as d_plus,
             SUM(d_minus) as d_minus
      FROM entries WHERE trek_id = ?
    ''', [trek.id]);
    if (stats.isNotEmpty) {
      final row = stats.first;
      trek.entryCount = (row['count'] as int?) ?? 0;
      trek.totalDistance = (row['total_distance'] as num?)?.toDouble() ?? 0;
      trek.dPlusCumul = (row['d_plus'] as num?)?.toDouble() ?? 0;
      trek.dMinusCumul = (row['d_minus'] as num?)?.toDouble() ?? 0;
      // Coût journées + achats réalisés + nourriture packée
      final entryCost = (row['total_cost'] as num?)?.toDouble() ?? 0;
      final shoppingRows = await db.rawQuery(
        'SELECT SUM(estimated_price) as total FROM shopping_items WHERE trek_id = ? AND is_purchased = 1',
        [trek.id],
      );
      final shoppingCost = (shoppingRows.first['total'] as num?)?.toDouble() ?? 0;
      final foodRows = await db.rawQuery(
        'SELECT SUM(price) as total FROM food_items WHERE trek_id = ?',
        [trek.id],
      );
      final foodCost = (foodRows.first['total'] as num?)?.toDouble() ?? 0;
      trek.totalCost = entryCost + shoppingCost + foodCost;
    }
  }

  Future<void> create(TrekModel trek) async {
    final db = await _db.database;
    await db.insert('treks', trek.toMap());
  }

  Future<void> update(TrekModel trek) async {
    final db = await _db.database;
    await db.update('treks', trek.toMap(),
        where: 'id = ?', whereArgs: [trek.id]);
  }

  Future<void> delete(String id) async {
    final db = await _db.database;
    await db.delete('treks', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> markCompleted(String id) async {
    final db = await _db.database;
    await db.update(
      'treks',
      {
        'status': TrekStatus.completed.name,
        'completed_at': DateTime.now().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}
