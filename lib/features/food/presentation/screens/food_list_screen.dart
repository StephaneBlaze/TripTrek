import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:triptrek/core/utils/extensions.dart';
import 'package:triptrek/core/widgets/confirm_dialog.dart';
import 'package:triptrek/core/widgets/empty_state.dart';
import 'package:triptrek/features/food/data/models/food_item_model.dart';
import 'package:triptrek/features/food/presentation/providers/food_provider.dart';

class FoodListScreen extends ConsumerStatefulWidget {
  final String trekId;
  const FoodListScreen({super.key, required this.trekId});

  @override
  ConsumerState<FoodListScreen> createState() => _FoodListScreenState();
}

class _FoodListScreenState extends ConsumerState<FoodListScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabs;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      body: Column(
        children: [
          Material(
            color: cs.surface,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: Text('Nourriture', style: TextStyle(fontSize: 15)),
                ),
                TabBar(
                  controller: _tabs,
                  tabs: const [
                    Tab(text: 'Inventaire'),
                    Tab(text: 'Optimisation'),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabs,
              children: [
                _InventoryTab(trekId: widget.trekId),
                _OptimizationTab(trekId: widget.trekId),
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddDialog(context),
        child: const Icon(Icons.add),
      ),
    );
  }

  void _showAddDialog(BuildContext context) {
    final nameCtrl = TextEditingController();
    final quantityCtrl = TextEditingController(text: '1');
    final unitWeightCtrl = TextEditingController(text: '0');
    final priceCtrl = TextEditingController(text: '0');
    FoodCategory category = FoodCategory.snack;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          titlePadding: const EdgeInsets.fromLTRB(20, 12, 8, 0),
          title: Row(
            children: [
              const Expanded(child: Text('Ajouter un aliment')),
              IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.pop(ctx),
              ),
            ],
          ),
          scrollable: true,
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<FoodCategory>(
                initialValue: category,
                decoration: const InputDecoration(labelText: 'Catégorie'),
                items: FoodCategory.values
                    .map((c) => DropdownMenuItem(value: c, child: Text(c.label)))
                    .toList(),
                onChanged: (v) => setS(() => category = v!),
              ),
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 3,
                    child: TextField(
                      controller: nameCtrl,
                      decoration: const InputDecoration(labelText: 'Nom *'),
                      autofocus: true,
                      textCapitalization: TextCapitalization.sentences,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 1,
                    child: TextField(
                      controller: quantityCtrl,
                      decoration: const InputDecoration(labelText: 'Qté'),
                      keyboardType: TextInputType.number,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: unitWeightCtrl,
                      decoration: const InputDecoration(labelText: 'Poids unitaire (g)'),
                      keyboardType: TextInputType.number,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: priceCtrl,
                      decoration: const InputDecoration(labelText: 'Prix (€)'),
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    ),
                  ),
                ],
              ),
            ],
          ),
          actions: [
            FilledButton(
              onPressed: () {
                if (nameCtrl.text.trim().isNotEmpty) {
                  final qty = (int.tryParse(quantityCtrl.text) ?? 1).toDouble();
                  final unitWeight = int.tryParse(unitWeightCtrl.text) ?? 0;
                  ref.read(foodProvider(widget.trekId).notifier).create(
                        FoodItemModel(
                          trekId: widget.trekId,
                          name: nameCtrl.text.trim(),
                          quantity: qty,
                          remainingQuantity: qty,
                          unit: 'unité',
                          weight: (qty * unitWeight).round(),
                          price: double.tryParse(priceCtrl.text) ?? 0,
                          category: category,
                        ),
                      );
                  Navigator.pop(ctx);
                }
              },
              child: const Text('Ajouter'),
            ),
          ],
        ),
      ),
    );
  }
}

class _InventoryTab extends ConsumerWidget {
  final String trekId;
  const _InventoryTab({required this.trekId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final foodAsync = ref.watch(foodProvider(trekId));
    final cs = Theme.of(context).colorScheme;

    return foodAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('$e')),
      data: (items) {
        if (items.isEmpty) {
          return const EmptyState(
            icon: Icons.restaurant_rounded,
            title: 'Inventaire vide',
            subtitle: 'Ajoutez des aliments pour gérer votre ravitaillement.',
          );
        }

        // Grouper par catégorie
        final byCategory = <FoodCategory, List<FoodItemModel>>{};
        for (final item in items) {
          byCategory.putIfAbsent(item.category, () => []).add(item);
        }

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
          children: byCategory.entries.map((entry) {
            final cat = entry.key;
            final catItems = entry.value;
            final catWeight =
                catItems.fold(0, (s, i) => s + i.weight);
            final catPrice =
                catItems.fold(0.0, (s, i) => s + i.price);

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    children: [
                      Text(cat.label,
                          style: Theme.of(context)
                              .textTheme
                              .titleSmall
                              ?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: cs.primary)),
                      const Spacer(),
                      Text(
                          '${catWeight.toGrams()} · ${catPrice.toEuro()}',
                          style: TextStyle(
                              fontSize: 11,
                              color: cs.onSurface.withValues(alpha: 0.5))),
                    ],
                  ),
                ),
                ...catItems.map((item) => Dismissible(
                      key: Key(item.id),
                      direction: DismissDirection.endToStart,
                      background: Container(
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.only(right: 20),
                        decoration: BoxDecoration(
                          color: cs.error,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(Icons.delete_rounded, color: cs.onError),
                      ),
                      confirmDismiss: (_) => showConfirmDialog(context,
                          title: 'Supprimer "${item.name}" ?'),
                      onDismissed: (_) =>
                          ref.read(foodProvider(trekId).notifier).delete(item.id),
                      child: Card(
                        margin: const EdgeInsets.only(bottom: 6),
                        child: ListTile(
                          dense: true,
                          leading: Switch(
                            value: item.isPacked,
                            onChanged: (_) => ref
                                .read(foodProvider(trekId).notifier)
                                .togglePacked(item),
                          ),
                          title: Text(item.name,
                              style: TextStyle(
                                  fontWeight: FontWeight.w500,
                                  decoration: item.isPacked
                                      ? null
                                      : null)),
                          subtitle: Text(
                              '${item.quantity} ${item.unit} · reste ${item.remainingQuantity} ${item.unit}',
                              style: const TextStyle(fontSize: 11)),
                          trailing: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(item.weight.toGrams(),
                                  style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold)),
                              Text(item.price.toEuro(),
                                  style: TextStyle(
                                      fontSize: 11,
                                      color: cs.onSurface
                                          .withValues(alpha: 0.5))),
                            ],
                          ),
                        ),
                      ),
                    )),
                const Divider(),
              ],
            );
          }).toList(),
        );
      },
    );
  }
}

class _OptimizationTab extends ConsumerWidget {
  final String trekId;
  const _OptimizationTab({required this.trekId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final foodAsync = ref.watch(foodProvider(trekId));
    final cs = Theme.of(context).colorScheme;

    return foodAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('$e')),
      data: (items) {
        if (items.isEmpty) {
          return const EmptyState(
            icon: Icons.analytics_rounded,
            title: 'Aucune donnée',
            subtitle: 'Ajoutez des aliments pour accéder à l\'optimisation.',
          );
        }

        final usedItems =
            items.where((i) => i.usedQuantity > 0).toList();
        final wastedWeight =
            items.fold(0, (s, i) => s + (i.remainingQuantity * i.weight / i.quantity).round());
        final wastedPrice = items.fold(
            0.0, (s, i) => s + (i.remainingQuantity / i.quantity * i.price));

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [cs.primary, cs.primaryContainer],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Rapport alimentaire',
                      style: TextStyle(
                          color: cs.onPrimary,
                          fontWeight: FontWeight.bold,
                          fontSize: 16)),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _Stat('${usedItems.length}/${items.length}',
                          'Consommés', cs.onPrimary),
                      _Stat(wastedWeight.toGrams(), 'Gaspillage poids',
                          cs.onPrimary),
                      _Stat(wastedPrice.toEuro(), 'Gaspillage prix',
                          cs.onPrimary),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Text('Détail par aliment',
                style: Theme.of(context)
                    .textTheme
                    .titleSmall
                    ?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            ...items.map((item) {
              final pct = item.quantity > 0
                  ? (item.usedQuantity / item.quantity).clamp(0.0, 1.0)
                  : 0.0;
              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                              child: Text(item.name,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w600))),
                          Text(
                              '${item.usedQuantity.toStringAsFixed(1)}/${item.quantity} ${item.unit}',
                              style: TextStyle(
                                  fontSize: 12,
                                  color: cs.onSurface.withValues(alpha: 0.6))),
                        ],
                      ),
                      const SizedBox(height: 6),
                      LinearProgressIndicator(
                        value: pct,
                        backgroundColor: cs.surfaceContainerLow,
                        color: pct > 0.9
                            ? Colors.green
                            : pct > 0.5
                                ? Colors.orange
                                : cs.error,
                      ),
                    ],
                  ),
                ),
              );
            }),
          ],
        );
      },
    );
  }
}

class _Stat extends StatelessWidget {
  final String value;
  final String label;
  final Color color;
  const _Stat(this.value, this.label, this.color);

  @override
  Widget build(BuildContext context) => Column(
        children: [
          Text(value,
              style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                  color: color)),
          Text(label,
              style: TextStyle(
                  fontSize: 10, color: color.withValues(alpha: 0.8))),
        ],
      );
}
