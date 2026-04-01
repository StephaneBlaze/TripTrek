import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:triptrek/core/database/database_helper.dart';
import 'package:triptrek/features/shopping/data/models/shopping_item_model.dart';
import 'package:triptrek/features/shopping/data/repositories/shopping_repository.dart';

final shoppingRepositoryProvider = Provider<ShoppingRepository>(
  (ref) => ShoppingRepository(DatabaseHelper.instance),
);

final shoppingProvider = StateNotifierProvider.family<ShoppingNotifier,
    AsyncValue<List<ShoppingItemModel>>, String>(
  (ref, trekId) =>
      ShoppingNotifier(ref.read(shoppingRepositoryProvider), trekId),
);

class ShoppingNotifier
    extends StateNotifier<AsyncValue<List<ShoppingItemModel>>> {
  final ShoppingRepository _repo;
  final String trekId;

  ShoppingNotifier(this._repo, this.trekId)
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

  Future<void> create(ShoppingItemModel item) async {
    await _repo.create(item);
    await load();
  }

  Future<void> togglePurchased(ShoppingItemModel item) async {
    final updated = item.copyWith(isPurchased: !item.isPurchased);
    await _repo.update(updated);
    await load();
  }

  /// Marque l'article comme acheté et met à jour le prix réel payé si fourni.
  Future<void> markPurchased(ShoppingItemModel item,
      {double? actualPrice}) async {
    final updated = item.copyWith(
      isPurchased: true,
      estimatedPrice: actualPrice ?? item.estimatedPrice,
    );
    await _repo.update(updated);
    await load();
  }

  Future<void> delete(String id) async {
    await _repo.delete(id);
    await load();
  }

  Future<void> deletePurchased() async {
    await _repo.deletePurchased(trekId);
    await load();
  }
}
