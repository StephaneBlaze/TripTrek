import 'package:triptrek/core/database/database_helper.dart';
import 'package:triptrek/features/entries/data/models/entry_model.dart';

class EntryRepository {
  final DatabaseHelper _db;
  EntryRepository(this._db);

  Future<List<EntryModel>> getByTrekId(String trekId) async {
    final db = await _db.database;
    final rows = await db.query(
      'entries',
      where: 'trek_id = ?',
      whereArgs: [trekId],
      orderBy: 'date ASC',
    );
    final entries = <EntryModel>[];
    for (final row in rows) {
      final photos = await _getPhotos(row['id'] as String);
      entries.add(EntryModel.fromMap(row, photos: photos));
    }
    return entries;
  }

  Future<EntryModel?> getById(String id) async {
    final db = await _db.database;
    final rows = await db.query('entries', where: 'id = ?', whereArgs: [id]);
    if (rows.isEmpty) return null;
    final photos = await _getPhotos(id);
    return EntryModel.fromMap(rows.first, photos: photos);
  }

  Future<List<EntryPhoto>> _getPhotos(String entryId) async {
    final db = await _db.database;
    final rows = await db.query(
      'entry_photos',
      where: 'entry_id = ?',
      whereArgs: [entryId],
      orderBy: 'sort_order ASC',
    );
    return rows.map(EntryPhoto.fromMap).toList();
  }

  Future<void> create(EntryModel entry) async {
    final db = await _db.database;
    await db.insert('entries', entry.toMap());
    for (final photo in entry.photos) {
      await db.insert('entry_photos', photo.toMap());
    }
  }

  Future<void> update(EntryModel entry) async {
    final db = await _db.database;
    await db.update('entries', entry.toMap(),
        where: 'id = ?', whereArgs: [entry.id]);
    await db.delete('entry_photos',
        where: 'entry_id = ?', whereArgs: [entry.id]);
    for (final photo in entry.photos) {
      await db.insert('entry_photos', photo.toMap());
    }
  }

  Future<void> addPhoto(EntryPhoto photo) async {
    final db = await _db.database;
    await db.insert('entry_photos', photo.toMap());
  }

  Future<void> deletePhoto(String photoId) async {
    final db = await _db.database;
    await db.delete('entry_photos', where: 'id = ?', whereArgs: [photoId]);
  }

  Future<void> delete(String id) async {
    final db = await _db.database;
    await db.delete('entries', where: 'id = ?', whereArgs: [id]);
  }
}
