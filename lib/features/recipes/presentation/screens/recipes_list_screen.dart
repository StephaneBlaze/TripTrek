import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:triptrek/core/utils/extensions.dart';
import 'package:triptrek/core/widgets/confirm_dialog.dart';
import 'package:triptrek/core/widgets/empty_state.dart';
import 'package:triptrek/features/food/presentation/providers/food_provider.dart';
import 'package:triptrek/features/recipes/data/models/gas_cartridge_model.dart';
import 'package:triptrek/features/recipes/presentation/providers/recipes_provider.dart';
import 'package:triptrek/features/recipes/presentation/screens/recipe_form_screen.dart';

class RecipesListScreen extends ConsumerWidget {
  final String trekId;
  const RecipesListScreen({super.key, required this.trekId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recipesAsync = ref.watch(recipesProvider(trekId));
    final cartridgesAsync = ref.watch(gasCartridgesProvider(trekId));
    final foodItems = ref.watch(foodProvider(trekId)).value ?? [];
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      body: Column(
        children: [
          Material(
            color: cs.surface,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
              child: Row(
                children: [
                  const Expanded(
                    child: Text('Recettes', style: TextStyle(fontSize: 15)),
                  ),
                  TextButton.icon(
                    icon: const Icon(Icons.local_fire_department_rounded),
                    label: cartridgesAsync.maybeWhen(
                      data: (cartridges) {
                        final active = cartridges.where((c) => c.isActive).firstOrNull;
                        return Text(active != null
                            ? 'Cartouche ${active.type.label}'
                            : 'Cartouche');
                      },
                      orElse: () => const Text('Cartouche'),
                    ),
                    onPressed: () => _showGasDialog(context, ref, cartridgesAsync),
                  ),
                ],
              ),
            ),
          ),
          Expanded(child: Column(
        children: [
          // Cartouche active
          cartridgesAsync.maybeWhen(
            data: (cartridges) {
              final active =
                  cartridges.where((c) => c.isActive).firstOrNull;
              if (active == null) return const SizedBox.shrink();
              return _GasCard(cartridge: active, trekId: trekId, ref: ref);
            },
            orElse: () => const SizedBox.shrink(),
          ),
          Expanded(
            child: recipesAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('$e')),
              data: (recipes) {
                if (recipes.isEmpty) {
                  return EmptyState(
                    icon: Icons.menu_book_rounded,
                    title: 'Aucune recette',
                    subtitle: 'Créez vos recettes de trek.',
                    action: FilledButton.icon(
                      onPressed: () => _showRecipeForm(context, trekId),
                      icon: const Icon(Icons.add),
                      label: const Text('Créer une recette'),
                    ),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
                  itemCount: recipes.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, i) {
                    final recipe = recipes[i];
                    return Dismissible(
                      key: Key(recipe.id),
                      direction: DismissDirection.endToStart,
                      background: Container(
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.only(right: 20),
                        decoration: BoxDecoration(
                          color: cs.error,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Icon(Icons.delete_rounded, color: cs.onError),
                      ),
                      confirmDismiss: (_) => showConfirmDialog(context,
                          title: 'Supprimer "${recipe.name}" ?'),
                      onDismissed: (_) => ref
                          .read(recipesProvider(trekId).notifier)
                          .delete(recipe.id),
                      child: Card(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Titre + actions
                              Row(
                                children: [
                                  CircleAvatar(
                                    backgroundColor: cs.primaryContainer,
                                    radius: 18,
                                    child: Icon(Icons.menu_book_rounded,
                                        color: cs.onPrimaryContainer, size: 18),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(recipe.name,
                                        style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 15)),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.edit_outlined, size: 18),
                                    onPressed: () => _showRecipeForm(
                                        context, trekId, recipe: recipe),
                                  ),
                                  IconButton(
                                    icon: Icon(Icons.delete_outline_rounded,
                                        size: 18, color: cs.error),
                                    onPressed: () async {
                                      final ok = await showConfirmDialog(context,
                                          title: 'Supprimer "${recipe.name}" ?');
                                      if (ok) {
                                        ref
                                            .read(recipesProvider(trekId).notifier)
                                            .delete(recipe.id);
                                      }
                                    },
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              // Infos
                              Wrap(
                                spacing: 12,
                                children: [
                                  _InfoChip(
                                    icon: Icons.local_fire_department_rounded,
                                    label: recipe.cookingTime.toMinutes(),
                                    color: Colors.orange,
                                  ),
                                  _InfoChip(
                                    icon: Icons.restaurant_rounded,
                                    label:
                                        '${recipe.ingredients.length} ingrédient${recipe.ingredients.length > 1 ? 's' : ''}',
                                    color: cs.primary,
                                  ),
                                  if (recipe.history.isNotEmpty)
                                    _InfoChip(
                                      icon: Icons.history_rounded,
                                      label:
                                          'Cuisiné ${recipe.history.length}×',
                                      color: cs.secondary,
                                    ),
                                ],
                              ),
                              if (recipe.ingredients.isNotEmpty) ...[
                                const SizedBox(height: 8),
                                Text(
                                  recipe.ingredients
                                      .map((i) =>
                                          '${i.foodName} (${i.quantity} ${i.unit})')
                                      .join(' · '),
                                  style: TextStyle(
                                      fontSize: 12,
                                      color: cs.onSurface.withValues(alpha: 0.55)),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                              const SizedBox(height: 10),
                              // Boutons cuisiner
                              cartridgesAsync.maybeWhen(
                                data: (cartridges) {
                                  final hasActive = cartridges.any((c) => c.isActive);
                                  final emptyIngredients = recipe.ingredients.where((ing) {
                                    final food = foodItems.where((f) => f.id == ing.foodItemId).firstOrNull;
                                    return food != null && food.remainingQuantity <= 0;
                                  }).toList();

                                  Future<void> tryCook({required bool useGas}) async {
                                    if (emptyIngredients.isNotEmpty) {
                                      if (!context.mounted) return;
                                      await showDialog<void>(
                                        context: context,
                                        builder: (ctx) => AlertDialog(
                                          title: const Text('Stock insuffisant'),
                                          content: Text(
                                            'Ces ingrédients sont épuisés :\n${emptyIngredients.map((i) => '• ${i.foodName}').join('\n')}',
                                          ),
                                          actions: [
                                            TextButton(
                                              onPressed: () => Navigator.pop(ctx),
                                              child: const Text('OK'),
                                            ),
                                          ],
                                        ),
                                      );
                                      return;
                                    }
                                    final confirm = await showConfirmDialog(
                                      context,
                                      title: 'Cuisiner "${recipe.name}" ?',
                                      content: useGas
                                          ? 'Consommera ${recipe.cookingTime.toMinutes()} de gaz.'
                                          : 'Les ingrédients seront consommés.',
                                      confirmLabel: 'Cuisiner',
                                    );
                                    if (confirm) {
                                      ref
                                          .read(recipesProvider(trekId).notifier)
                                          .cook(recipe.id, recipe.cookingTime, useGas: useGas);
                                    }
                                  }

                                  return Row(
                                    children: [
                                      Expanded(
                                        child: FilledButton.tonal(
                                          onPressed: hasActive ? () => tryCook(useGas: true) : null,
                                          child: Row(
                                            mainAxisAlignment: MainAxisAlignment.center,
                                            children: [
                                              const Icon(Icons.local_fire_department_rounded, size: 16),
                                              const SizedBox(width: 4),
                                              Text(hasActive
                                                  ? 'Gaz · ${recipe.cookingTime.toMinutes()}'
                                                  : 'Pas de cartouche'),
                                            ],
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: OutlinedButton(
                                          onPressed: () => tryCook(useGas: false),
                                          child: const Text('Sans gaz'),
                                        ),
                                      ),
                                    ],
                                  );
                                },
                                orElse: () => const SizedBox.shrink(),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      )),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showRecipeForm(context, trekId),
        child: const Icon(Icons.add),
      ),
    );
  }

  void _showRecipeForm(BuildContext context, String trekId,
      {dynamic recipe}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) =>
          RecipeFormScreen(trekId: trekId, existingRecipe: recipe),
    );
  }

  void _showGasDialog(BuildContext context, WidgetRef ref,
      AsyncValue<List<GasCartridgeModel>> cartridgesAsync) {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => _GasManagementSheet(
          trekId: trekId, cartridgesAsync: cartridgesAsync, ref: ref),
    );
  }
}

class _GasCard extends StatelessWidget {
  final GasCartridgeModel cartridge;
  final String trekId;
  final WidgetRef ref;

  const _GasCard(
      {required this.cartridge, required this.trekId, required this.ref});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final pct = 1.0 - cartridge.usagePercent;
    final color = cartridge.isLow ? cs.error : Colors.green;

    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cs.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
            color: cartridge.isLow
                ? cs.error.withValues(alpha: 0.5)
                : cs.outline.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.local_fire_department_rounded, color: color, size: 18),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Cartouche ${cartridge.type.label} (${cartridge.totalMinutes.toMinutes()} total)',
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                  ),
                  Text(
                    '${cartridge.usedMinutes.toMinutes()} utilisé · ${cartridge.remainingMinutes.toMinutes()} restant',
                    style: TextStyle(fontSize: 11, color: color),
                  ),
                ],
              ),
              const Spacer(),
              if (cartridge.isLow)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: cs.error,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text('Niveau bas',
                      style: TextStyle(
                          color: cs.onError,
                          fontSize: 10,
                          fontWeight: FontWeight.bold)),
                ),
            ],
          ),
          const SizedBox(height: 8),
          LinearProgressIndicator(
            value: pct,
            backgroundColor: cs.surfaceContainerHigh,
            color: color,
            borderRadius: BorderRadius.circular(4),
          ),
        ],
      ),
    );
  }
}

class _GasManagementSheet extends StatelessWidget {
  final String trekId;
  final AsyncValue<List<GasCartridgeModel>> cartridgesAsync;
  final WidgetRef ref;

  const _GasManagementSheet(
      {required this.trekId,
      required this.cartridgesAsync,
      required this.ref});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Gestion des cartouches',
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            cartridgesAsync.maybeWhen(
              data: (cartridges) => Column(
                children: cartridges.map((c) {
                  return ListTile(
                    leading: Icon(
                        Icons.local_fire_department_rounded,
                        color: c.isActive ? Colors.orange : Colors.grey),
                    title: Text(c.type.label),
                    subtitle: Text(
                        '${c.usedMinutes.toMinutes()} / ${c.totalMinutes.toMinutes()}'),
                    trailing: c.isActive
                        ? TextButton(
                            onPressed: () {
                              ref
                                  .read(gasCartridgesProvider(trekId)
                                      .notifier)
                                  .deactivate(c);
                              Navigator.pop(context);
                            },
                            child: const Text('Terminer'))
                        : const Icon(Icons.check, color: Colors.grey),
                  );
                }).toList(),
              ),
              orElse: () => const SizedBox.shrink(),
            ),
            const Divider(),
            Text('Nouvelle cartouche',
                style: Theme.of(context).textTheme.labelMedium),
            const SizedBox(height: 8),
            Row(
              children: GasCartridgeType.values.map((t) {
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: OutlinedButton(
                      onPressed: () {
                        ref
                            .read(gasCartridgesProvider(trekId).notifier)
                            .addCartridge(GasCartridgeModel(
                          trekId: trekId,
                          type: t,
                          totalMinutes: t.totalMinutes,
                        ));
                        Navigator.pop(context);
                      },
                      child: Text(t.label,
                          style: const TextStyle(fontSize: 12)),
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _InfoChip({
    required this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: color),
        const SizedBox(width: 4),
        Text(label,
            style: TextStyle(
                fontSize: 12,
                color: color,
                fontWeight: FontWeight.w500)),
      ],
    );
  }
}
