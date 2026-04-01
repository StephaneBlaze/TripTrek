import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:triptrek/core/database/database_helper.dart';
import 'package:triptrek/features/pack/data/models/pack_item_model.dart';
import 'package:triptrek/features/pack/data/repositories/pack_repository.dart';

/// Poids total (grammes) de tous les gear items de la bibliothèque
final gearLibraryWeightProvider = FutureProvider<int>((ref) async {
  final db = await DatabaseHelper.instance.database;
  final rows = await db.rawQuery(
      'SELECT SUM(weight) as total FROM gear_items');
  return (rows.first['total'] as num?)?.toInt() ?? 0;
});

final packRepositoryProvider = Provider<PackRepository>(
  (ref) => PackRepository(DatabaseHelper.instance),
);

final packProvider = StateNotifierProvider.family<PackNotifier,
    AsyncValue<List<PackItemModel>>, String>(
  (ref, trekId) => PackNotifier(ref.read(packRepositoryProvider), trekId),
);

class PackNotifier
    extends StateNotifier<AsyncValue<List<PackItemModel>>> {
  final PackRepository _repo;
  final String trekId;

  PackNotifier(this._repo, this.trekId) : super(const AsyncValue.loading()) {
    load();
  }

  Future<void> load() async {
    state = const AsyncValue.loading();
    try {
      state = AsyncValue.data(await _repo.getByTrekId(trekId));
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> toggleItem(String gearItemId) async {
    final inPack = await _repo.isInPack(trekId, gearItemId);
    if (inPack) {
      await _repo.removeByGearAndTrek(trekId, gearItemId);
    } else {
      await _repo.add(PackItemModel(trekId: trekId, gearItemId: gearItemId));
    }
    await load();
  }

  Future<void> updateQuantity(String itemId, int quantity) async {
    final items = state.value;
    if (items == null) return;
    final item = items.firstWhere((i) => i.id == itemId);
    item.quantity = quantity;
    await _repo.update(item);
    await load();
  }

  Future<void> updateOptimization(PackItemModel item) async {
    await _repo.update(item);
    await load();
  }

  Future<void> remove(String id) async {
    await _repo.remove(id);
    await load();
  }
}
