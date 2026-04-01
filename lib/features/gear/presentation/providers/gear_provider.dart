import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:triptrek/core/database/database_helper.dart';
import 'package:triptrek/features/gear/data/models/gear_item_model.dart';
import 'package:triptrek/features/gear/data/repositories/gear_repository.dart';

final gearRepositoryProvider = Provider<GearRepository>(
  (ref) => GearRepository(DatabaseHelper.instance),
);

final gearSearchProvider = StateProvider<String>((ref) => '');

final gearProvider =
    StateNotifierProvider<GearNotifier, AsyncValue<List<GearItemModel>>>(
  (ref) => GearNotifier(ref.read(gearRepositoryProvider)),
);

class GearNotifier extends StateNotifier<AsyncValue<List<GearItemModel>>> {
  final GearRepository _repo;

  GearNotifier(this._repo) : super(const AsyncValue.loading()) {
    load();
  }

  Future<void> load({String? search}) async {
    state = const AsyncValue.loading();
    try {
      state = AsyncValue.data(await _repo.getAll(search: search));
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> create(GearItemModel item) async {
    await _repo.create(item);
    await load();
  }

  Future<void> update(GearItemModel item) async {
    await _repo.update(item);
    await load();
  }

  Future<void> delete(String id) async {
    await _repo.delete(id);
    await load();
  }
}
