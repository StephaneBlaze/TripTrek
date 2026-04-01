import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:triptrek/core/database/database_helper.dart';
import 'package:triptrek/features/food/presentation/providers/food_provider.dart';
import 'package:triptrek/features/recipes/data/models/recipe_model.dart';
import 'package:triptrek/features/recipes/data/models/gas_cartridge_model.dart';
import 'package:triptrek/features/recipes/data/repositories/recipe_repository.dart';

final recipeRepositoryProvider = Provider<RecipeRepository>(
  (ref) => RecipeRepository(DatabaseHelper.instance),
);

final recipesProvider = StateNotifierProvider.family<RecipesNotifier,
    AsyncValue<List<RecipeModel>>, String>(
  (ref, trekId) =>
      RecipesNotifier(ref.read(recipeRepositoryProvider), trekId, ref),
);

class RecipesNotifier extends StateNotifier<AsyncValue<List<RecipeModel>>> {
  final RecipeRepository _repo;
  final String trekId;
  final Ref _ref;

  RecipesNotifier(this._repo, this.trekId, this._ref)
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

  Future<void> create(RecipeModel recipe) async {
    await _repo.create(recipe);
    await load();
  }

  Future<void> update(RecipeModel recipe) async {
    await _repo.update(recipe);
    await load();
  }

  Future<void> delete(String id) async {
    await _repo.delete(id);
    await load();
  }

  Future<void> cook(String recipeId, int cookingTime,
      {bool useGas = true}) async {
    if (useGas) {
      await _repo.consumeGas(trekId, cookingTime);
      _ref.invalidate(gasCartridgesProvider(trekId));
    }
    await _repo.consumeIngredients(recipeId);
    await _repo.addHistoryEntry(RecipeHistoryEntry(
      recipeId: recipeId,
      trekId: trekId,
      preparedAt: DateTime.now(),
      gasUsedMinutes: useGas ? cookingTime : 0,
    ));
    _ref.invalidate(foodProvider(trekId));
    await load();
  }
}

final gasCartridgesProvider = StateNotifierProvider.family<
    GasCartridgesNotifier, AsyncValue<List<GasCartridgeModel>>, String>(
  (ref, trekId) =>
      GasCartridgesNotifier(ref.read(recipeRepositoryProvider), trekId),
);

class GasCartridgesNotifier
    extends StateNotifier<AsyncValue<List<GasCartridgeModel>>> {
  final RecipeRepository _repo;
  final String trekId;

  GasCartridgesNotifier(this._repo, this.trekId)
      : super(const AsyncValue.loading()) {
    load();
  }

  Future<void> load() async {
    state = const AsyncValue.loading();
    try {
      state = AsyncValue.data(await _repo.getCartridges(trekId));
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> addCartridge(GasCartridgeModel cartridge) async {
    await _repo.createCartridge(cartridge);
    await load();
  }

  Future<void> deactivate(GasCartridgeModel cartridge) async {
    cartridge.isActive = false;
    await _repo.updateCartridge(cartridge);
    await load();
  }
}
