import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:triptrek/core/database/database_helper.dart';
import 'package:triptrek/features/food/data/models/food_item_model.dart';
import 'package:triptrek/features/food/data/repositories/food_repository.dart';

final foodRepositoryProvider = Provider<FoodRepository>(
  (ref) => FoodRepository(DatabaseHelper.instance),
);

final foodProvider = StateNotifierProvider.family<FoodNotifier,
    AsyncValue<List<FoodItemModel>>, String>(
  (ref, trekId) => FoodNotifier(ref.read(foodRepositoryProvider), trekId),
);

class FoodNotifier extends StateNotifier<AsyncValue<List<FoodItemModel>>> {
  final FoodRepository _repo;
  final String trekId;

  FoodNotifier(this._repo, this.trekId) : super(const AsyncValue.loading()) {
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

  Future<void> create(FoodItemModel item) async {
    await _repo.create(item);
    await load();
  }

  Future<void> update(FoodItemModel item) async {
    await _repo.update(item);
    await load();
  }

  Future<void> togglePacked(FoodItemModel item) async {
    final updated = item.copyWith(isPacked: !item.isPacked);
    await _repo.update(updated);
    await load();
  }

  Future<void> delete(String id) async {
    await _repo.delete(id);
    await load();
  }
}
