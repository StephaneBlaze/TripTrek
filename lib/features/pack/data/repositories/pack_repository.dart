import 'package:triptrek/core/database/database_helper.dart';
import 'package:triptrek/features/pack/data/models/pack_item_model.dart';
import 'package:triptrek/features/gear/data/models/gear_item_model.dart';

class PackRepository {
  final DatabaseHelper _db;
  PackRepository(this._db);

  Future<List<PackItemModel>> getByTrekId(String trekId) async {
    final db = await _db.database;
    final rows = await db.rawQuery('''
      SELECT p.*, g.name as g_name, g.weight as g_weight, g.price as g_price,
             g.brand as g_brand, g.model_name as g_model, g.notes as g_notes,
             g.affiliate_link as g_link
      FROM pack_items p
      LEFT JOIN gear_items g ON p.gear_item_id = g.id
      WHERE p.trek_id = ?
      ORDER BY g.name ASC
    ''', [trekId]);

    return rows.map((row) {
      GearItemModel? gear;
      if (row['g_name'] != null) {
        gear = GearItemModel(
          id: row['gear_item_id'] as String,
          name: row['g_name'] as String,
          weight: row['g_weight'] as int? ?? 0,
          price: (row['g_price'] as num?)?.toDouble() ?? 0,
          brand: row['g_brand'] as String? ?? '',
          modelName: row['g_model'] as String? ?? '',
          notes: row['g_notes'] as String? ?? '',
          affiliateLink: row['g_link'] as String? ?? '',
        );
      }
      return PackItemModel.fromMap(row, gearItem: gear);
    }).toList();
  }

  Future<bool> isInPack(String trekId, String gearItemId) async {
    final db = await _db.database;
    final rows = await db.query(
      'pack_items',
      where: 'trek_id = ? AND gear_item_id = ?',
      whereArgs: [trekId, gearItemId],
    );
    return rows.isNotEmpty;
  }

  Future<void> add(PackItemModel item) async {
    final db = await _db.database;
    await db.insert('pack_items', item.toMap());
  }

  Future<void> update(PackItemModel item) async {
    final db = await _db.database;
    await db.update('pack_items', item.toMap(),
        where: 'id = ?', whereArgs: [item.id]);
  }

  Future<void> remove(String id) async {
    final db = await _db.database;
    await db.delete('pack_items', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> removeByGearAndTrek(String trekId, String gearItemId) async {
    final db = await _db.database;
    await db.delete('pack_items',
        where: 'trek_id = ? AND gear_item_id = ?',
        whereArgs: [trekId, gearItemId]);
  }

  /// Retourne les items optimisés (keepForNext = true) d'un trek source,
  /// indépendamment de la jointure gear.
  Future<List<PackItemModel>> getOptimizedItemsToKeep(String trekId) async {
    final db = await _db.database;
    final rows = await db.rawQuery('''
      SELECT p.*, g.name as g_name, g.weight as g_weight, g.price as g_price,
             g.brand as g_brand, g.model_name as g_model, g.notes as g_notes,
             g.affiliate_link as g_link
      FROM pack_items p
      LEFT JOIN gear_items g ON p.gear_item_id = g.id
      WHERE p.trek_id = ? AND p.keep_for_next = 1
    ''', [trekId]);

    return rows.map((row) {
      GearItemModel? gear;
      if (row['g_name'] != null) {
        gear = GearItemModel(
          id: row['gear_item_id'] as String,
          name: row['g_name'] as String,
          weight: row['g_weight'] as int? ?? 0,
          price: (row['g_price'] as num?)?.toDouble() ?? 0,
          brand: row['g_brand'] as String? ?? '',
          modelName: row['g_model'] as String? ?? '',
          notes: row['g_notes'] as String? ?? '',
          affiliateLink: row['g_link'] as String? ?? '',
        );
      }
      return PackItemModel.fromMap(row, gearItem: gear);
    }).toList();
  }

  Future<void> copyOptimizedPack(
      String sourceTrekId, String targetTrekId) async {
    final items = await getOptimizedItemsToKeep(sourceTrekId);
    for (final item in items) {
      final already = await isInPack(targetTrekId, item.gearItemId);
      if (!already) {
        await add(PackItemModel(
          trekId: targetTrekId,
          gearItemId: item.gearItemId,
          quantity: item.quantity,
        ));
      }
    }
  }

  Future<bool> hasOptimizedItems(String trekId) async {
    final db = await _db.database;
    final rows = await db.query(
      'pack_items',
      where: 'trek_id = ? AND keep_for_next = 1',
      whereArgs: [trekId],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  /// Retourne l'ID du dernier trek terminé qui contient des items optimisés (keep_for_next = 1).
  Future<String?> getLastCompletedTrekIdWithOptimizedItems() async {
    final db = await _db.database;
    final rows = await db.rawQuery('''
      SELECT t.id FROM treks t
      INNER JOIN pack_items p ON p.trek_id = t.id AND p.keep_for_next = 1
      WHERE t.status = 'completed'
      ORDER BY t.completed_at DESC
      LIMIT 1
    ''');
    if (rows.isEmpty) return null;
    return rows.first['id'] as String?;
  }
}
