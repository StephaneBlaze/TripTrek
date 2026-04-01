import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:triptrek/core/database/database_helper.dart';
import 'package:triptrek/features/treks/data/models/trek_model.dart';
import 'package:triptrek/features/treks/data/repositories/trek_repository.dart';

final _dbProvider = Provider<DatabaseHelper>((ref) => DatabaseHelper.instance);

final trekRepositoryProvider = Provider<TrekRepository>(
  (ref) => TrekRepository(ref.read(_dbProvider)),
);

final treksProvider =
    StateNotifierProvider<TreksNotifier, AsyncValue<List<TrekModel>>>(
  (ref) => TreksNotifier(ref.read(trekRepositoryProvider)),
);

class TreksNotifier extends StateNotifier<AsyncValue<List<TrekModel>>> {
  final TrekRepository _repo;

  TreksNotifier(this._repo) : super(const AsyncValue.loading()) {
    load();
  }

  Future<void> load() async {
    state = const AsyncValue.loading();
    try {
      state = AsyncValue.data(await _repo.getAll());
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> create(TrekModel trek) async {
    await _repo.create(trek);
    await load();
  }

  Future<void> update(TrekModel trek) async {
    await _repo.update(trek);
    await load();
  }

  Future<void> delete(String id) async {
    await _repo.delete(id);
    await load();
  }

  Future<void> markCompleted(String id) async {
    await _repo.markCompleted(id);
    await load();
  }
}

// Provider pour un trek spécifique
final trekByIdProvider =
    FutureProvider.family<TrekModel?, String>((ref, id) async {
  final repo = ref.read(trekRepositoryProvider);
  return repo.getById(id);
});
