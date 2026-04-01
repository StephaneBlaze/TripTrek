import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:triptrek/core/database/database_helper.dart';
import 'package:triptrek/features/entries/data/models/entry_model.dart';
import 'package:triptrek/features/entries/data/repositories/entry_repository.dart';
import 'package:triptrek/features/treks/presentation/providers/treks_provider.dart';

final entryRepositoryProvider = Provider<EntryRepository>(
  (ref) => EntryRepository(DatabaseHelper.instance),
);

final entriesProvider = StateNotifierProvider.family<EntriesNotifier,
    AsyncValue<List<EntryModel>>, String>(
  (ref, trekId) =>
      EntriesNotifier(ref.read(entryRepositoryProvider), trekId, ref),
);

class EntriesNotifier extends StateNotifier<AsyncValue<List<EntryModel>>> {
  final EntryRepository _repo;
  final String trekId;
  final Ref _ref;

  EntriesNotifier(this._repo, this.trekId, this._ref)
      : super(const AsyncValue.loading()) {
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

  Future<void> create(EntryModel entry) async {
    await _repo.create(entry);
    await load();
    _refreshTrekStats();
  }

  Future<void> update(EntryModel entry) async {
    await _repo.update(entry);
    await load();
    _refreshTrekStats();
  }

  Future<void> delete(String id) async {
    await _repo.delete(id);
    await load();
    _refreshTrekStats();
  }

  void _refreshTrekStats() {
    _ref.invalidate(trekByIdProvider(trekId));
    _ref.invalidate(treksProvider);
  }
}
