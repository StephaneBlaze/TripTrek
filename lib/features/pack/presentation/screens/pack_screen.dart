import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:triptrek/core/utils/extensions.dart';
import 'package:triptrek/core/widgets/empty_state.dart';
import 'package:triptrek/features/gear/data/models/gear_item_model.dart';
import 'package:triptrek/features/gear/presentation/providers/gear_provider.dart';
import 'package:triptrek/features/pack/data/models/pack_item_model.dart';
import 'package:triptrek/features/pack/presentation/providers/pack_provider.dart';
import 'package:triptrek/features/pack/presentation/screens/pack_optimization_screen.dart';

class PackScreen extends ConsumerStatefulWidget {
  final String trekId;
  const PackScreen({super.key, required this.trekId});

  @override
  ConsumerState<PackScreen> createState() => _PackScreenState();
}

class _PackScreenState extends ConsumerState<PackScreen>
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
    final packAsync = ref.watch(packProvider(widget.trekId));
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      body: Column(
        children: [
          Material(
            color: cs.surface,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: Text('Sac', style: const TextStyle(fontSize: 15)),
                ),
                TabBar(
                  controller: _tabs,
                  tabs: const [
                    Tab(text: 'Composition'),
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
                _CompositionTab(trekId: widget.trekId, packAsync: packAsync),
                PackOptimizationScreen(trekId: widget.trekId),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CompositionTab extends ConsumerWidget {
  final String trekId;
  final AsyncValue<List<PackItemModel>> packAsync;
  const _CompositionTab({required this.trekId, required this.packAsync});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gearAsync = ref.watch(gearProvider);
    final cs = Theme.of(context).colorScheme;

    return gearAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('$e')),
      data: (allGear) {
        if (allGear.isEmpty) {
          return const EmptyState(
            icon: Icons.backpack_rounded,
            title: 'Bibliothèque vide',
            subtitle:
                'Ajoutez du matériel dans la bibliothèque d\'abord.',
          );
        }

        final packItems = packAsync.value ?? [];
        final packedIds = {for (final p in packItems) p.gearItemId};

        final totalWeight =
            packItems.fold(0, (s, p) => s + p.totalWeight);
        final totalPrice =
            packItems.fold(0.0, (s, p) => s + p.totalPrice);

        return Column(
          children: [
            // Stats
            Container(
              margin: const EdgeInsets.all(16),
              padding:
                  const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
              decoration: BoxDecoration(
                color: cs.primaryContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _Stat('${packItems.length}', 'Items', cs.onPrimaryContainer),
                  _Stat(totalWeight.toKg(), 'Poids', cs.onPrimaryContainer),
                  _Stat(totalPrice.toEuro(), 'Valeur', cs.onPrimaryContainer),
                ],
              ),
            ),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
                itemCount: allGear.length,
                itemBuilder: (context, i) {
                  final gear = allGear[i];
                  final inPack = packedIds.contains(gear.id);
                  final packItem = inPack
                      ? packItems.firstWhere(
                          (p) => p.gearItemId == gear.id)
                      : null;

                  return _GearSelectTile(
                    gear: gear,
                    inPack: inPack,
                    quantity: packItem?.quantity ?? 1,
                    onToggle: () => ref
                        .read(packProvider(trekId).notifier)
                        .toggleItem(gear.id),
                    onQuantityChange: packItem != null
                        ? (q) => ref
                            .read(packProvider(trekId).notifier)
                            .updateQuantity(packItem.id, q)
                        : null,
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }
}

class _GearSelectTile extends StatelessWidget {
  final GearItemModel gear;
  final bool inPack;
  final int quantity;
  final VoidCallback onToggle;
  final void Function(int)? onQuantityChange;

  const _GearSelectTile({
    required this.gear,
    required this.inPack,
    required this.quantity,
    required this.onToggle,
    this.onQuantityChange,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: CheckboxListTile(
        value: inPack,
        onChanged: (_) => onToggle(),
        title: Text(gear.name,
            style: const TextStyle(fontWeight: FontWeight.w500)),
        subtitle: Text(
            [
              gear.weight.toGrams(),
              if (gear.brand.isNotEmpty) gear.brand,
            ].join(' · '),
            style: TextStyle(fontSize: 12)),
        secondary: inPack && onQuantityChange != null
            ? Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: const Icon(Icons.remove_circle_outline),
                    iconSize: 20,
                    onPressed: quantity > 1
                        ? () => onQuantityChange!(quantity - 1)
                        : null,
                  ),
                  Text('$quantity',
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  IconButton(
                    icon: const Icon(Icons.add_circle_outline),
                    iconSize: 20,
                    onPressed: () => onQuantityChange!(quantity + 1),
                  ),
                ],
              )
            : null,
      ),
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
                  fontSize: 16,
                  color: color)),
          Text(label,
              style: TextStyle(
                  fontSize: 11, color: color.withValues(alpha: 0.7))),
        ],
      );
}
