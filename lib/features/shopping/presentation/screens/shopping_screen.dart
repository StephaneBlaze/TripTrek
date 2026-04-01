import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:triptrek/core/utils/extensions.dart';
import 'package:triptrek/core/widgets/empty_state.dart';
import 'package:triptrek/features/shopping/data/models/shopping_item_model.dart';
import 'package:triptrek/features/shopping/presentation/providers/shopping_provider.dart';

class ShoppingScreen extends ConsumerWidget {
  final String trekId;
  const ShoppingScreen({super.key, required this.trekId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shoppingAsync = ref.watch(shoppingProvider(trekId));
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
                    child: Text('Achats', style: TextStyle(fontSize: 15)),
                  ),
                  shoppingAsync.maybeWhen(
                    data: (items) => items.any((i) => i.isPurchased)
                        ? TextButton.icon(
                            onPressed: () => ref
                                .read(shoppingProvider(trekId).notifier)
                                .deletePurchased(),
                            icon: const Icon(Icons.delete_sweep_rounded),
                            label: const Text('Nettoyer'),
                          )
                        : const SizedBox.shrink(),
                    orElse: () => const SizedBox.shrink(),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: shoppingAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('$e')),
        data: (items) {
          final spent = items
              .where((i) => i.isPurchased)
              .fold(0.0, (s, i) => s + i.estimatedPrice);
          final estimated = items
              .where((i) => !i.isPurchased && i.estimatedPrice > 0)
              .fold(0.0, (s, i) => s + i.estimatedPrice);

          return Column(
            children: [
              // Résumé
              Container(
                margin: const EdgeInsets.all(16),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: cs.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _Stat('${items.where((i) => !i.isPurchased).length}',
                        'À acheter', cs),
                    _Stat(spent.toEuro(), 'Dépensé', cs),
                    _Stat(estimated.toEuro(), 'Budget prévu', cs),
                  ],
                ),
              ),
              if (items.isEmpty)
                const Expanded(
                  child: EmptyState(
                    icon: Icons.shopping_cart_rounded,
                    title: 'Liste vide',
                    subtitle: 'Ajoutez des articles à acheter.',
                  ),
                )
              else
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
                    itemCount: items.length,
                    itemBuilder: (context, i) {
                      final item = items[i];
                      return Dismissible(
                        key: Key(item.id),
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
                        onDismissed: (_) => ref
                            .read(shoppingProvider(trekId).notifier)
                            .delete(item.id),
                        child: Card(
                          margin: const EdgeInsets.only(bottom: 8),
                          child: ListTile(
                            leading: Checkbox(
                              value: item.isPurchased,
                              onChanged: (_) {
                                if (!item.isPurchased) {
                                  _showPurchaseDialog(context, ref, item);
                                } else {
                                  ref
                                      .read(shoppingProvider(trekId).notifier)
                                      .togglePurchased(item);
                                }
                              },
                            ),
                            title: Text(
                              item.name,
                              style: TextStyle(
                                decoration: item.isPurchased
                                    ? TextDecoration.lineThrough
                                    : null,
                                color: item.isPurchased
                                    ? cs.onSurface.withValues(alpha: 0.4)
                                    : null,
                              ),
                            ),
                            subtitle: item.estimatedPrice > 0 && !item.isPurchased
                                ? Text('Estimé : ${item.estimatedPrice.toEuro()}',
                                    style: TextStyle(fontSize: 11, color: cs.onSurface.withValues(alpha: 0.5)))
                                : null,
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (item.estimatedPrice > 0)
                                  Text(item.estimatedPrice.toEuro(),
                                      style: TextStyle(
                                          color: item.isPurchased
                                              ? cs.onSurface.withValues(alpha: 0.4)
                                              : cs.primary,
                                          fontWeight: FontWeight.w600)),
                                IconButton(
                                  icon: Icon(Icons.delete_outline_rounded,
                                      size: 18, color: cs.error),
                                  onPressed: () => ref
                                      .read(shoppingProvider(trekId).notifier)
                                      .delete(item.id),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
            ],
          );
        },
      ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddDialog(context, ref),
        child: const Icon(Icons.add),
      ),
    );
  }

  void _showAddDialog(BuildContext context, WidgetRef ref) {
    final nameCtrl = TextEditingController();
    final priceCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        titlePadding: const EdgeInsets.fromLTRB(20, 12, 8, 0),
        title: Row(
          children: [
            const Expanded(child: Text('Ajouter un article')),
            IconButton(
              icon: const Icon(Icons.close),
              onPressed: () => Navigator.pop(ctx),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'Nom de l\'article *'),
              autofocus: true,
              textCapitalization: TextCapitalization.sentences,
            ),
            const SizedBox(height: 8),
            TextField(
              controller: priceCtrl,
              decoration: const InputDecoration(
                labelText: 'Prix estimé (€)',
                helperText: 'Facultatif',
              ),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
            ),
          ],
        ),
        actions: [
          FilledButton(
            onPressed: () {
              if (nameCtrl.text.trim().isNotEmpty) {
                ref.read(shoppingProvider(trekId).notifier).create(
                      ShoppingItemModel(
                        trekId: trekId,
                        name: nameCtrl.text.trim(),
                        estimatedPrice: double.tryParse(priceCtrl.text) ?? 0,
                      ),
                    );
                Navigator.pop(ctx);
              }
            },
            child: const Text('Ajouter'),
          ),
        ],
      ),
    );
  }

  void _showPurchaseDialog(
      BuildContext context, WidgetRef ref, ShoppingItemModel item) {
    final priceCtrl = TextEditingController(
      text: item.estimatedPrice > 0 ? item.estimatedPrice.toStringAsFixed(2) : '',
    );

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        titlePadding: const EdgeInsets.fromLTRB(20, 12, 8, 0),
        title: Row(
          children: [
            Expanded(child: Text('Acheté : ${item.name}')),
            IconButton(
              icon: const Icon(Icons.close),
              onPressed: () => Navigator.pop(ctx),
            ),
          ],
        ),
        content: TextField(
          controller: priceCtrl,
          decoration: const InputDecoration(
            labelText: 'Prix payé (€)',
            helperText: 'Facultatif',
          ),
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          autofocus: true,
        ),
        actions: [
          FilledButton(
            onPressed: () {
              final price = double.tryParse(priceCtrl.text);
              ref.read(shoppingProvider(trekId).notifier).markPurchased(
                    item,
                    actualPrice: price,
                  );
              Navigator.pop(ctx);
            },
            child: const Text('Confirmer'),
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  final String value;
  final String label;
  final ColorScheme cs;
  const _Stat(this.value, this.label, this.cs);

  @override
  Widget build(BuildContext context) => Column(
        children: [
          Text(value,
              style: const TextStyle(
                  fontWeight: FontWeight.bold, fontSize: 16)),
          Text(label,
              style: TextStyle(
                  fontSize: 11,
                  color: cs.onSurface.withValues(alpha: 0.5))),
        ],
      );
}
