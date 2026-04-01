import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:triptrek/core/utils/extensions.dart';
import 'package:triptrek/core/widgets/empty_state.dart';
import 'package:triptrek/features/pack/data/models/pack_item_model.dart';
import 'package:triptrek/features/pack/presentation/providers/pack_provider.dart';

class PackOptimizationScreen extends ConsumerWidget {
  final String trekId;
  const PackOptimizationScreen({super.key, required this.trekId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final packAsync = ref.watch(packProvider(trekId));

    return packAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('$e')),
      data: (items) {
        if (items.isEmpty) {
          return const EmptyState(
            icon: Icons.analytics_rounded,
            title: 'Sac vide',
            subtitle:
                'Composez votre sac dans l\'onglet Composition pour accéder à l\'optimisation.',
          );
        }

        final unusedItems = items.where((i) => i.isUsed == false).toList();
        final wastedWeight = unusedItems.fold(0, (s, i) => s + i.totalWeight);

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
          children: [
            // Résumé
            _SummaryCard(
              total: items.length,
              unused: unusedItems.length,
              wastedWeight: wastedWeight,
            ),
            const SizedBox(height: 16),

            Text('Évaluation par item',
                style: Theme.of(context)
                    .textTheme
                    .titleSmall
                    ?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),

            ...items.map((item) => _OptimizationTile(
                  item: item,
                  onUpdate: (updated) => ref
                      .read(packProvider(trekId).notifier)
                      .updateOptimization(updated),
                )),
          ],
        );
      },
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final int total;
  final int unused;
  final int wastedWeight;
  const _SummaryCard(
      {required this.total,
      required this.unused,
      required this.wastedWeight});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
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
          Text('Rapport d\'optimisation',
              style: TextStyle(
                  color: cs.onPrimary,
                  fontWeight: FontWeight.bold,
                  fontSize: 16)),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _Stat('$total', 'Items totaux', cs.onPrimary),
              _Stat('$unused', 'Non utilisés', cs.onPrimary),
              _Stat(wastedWeight.toKg(), 'Poids évitable',
                  cs.onPrimary),
            ],
          ),
        ],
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
                  fontWeight: FontWeight.bold, fontSize: 18, color: color)),
          Text(label,
              style: TextStyle(
                  fontSize: 10, color: color.withValues(alpha: 0.8))),
        ],
      );
}

class _OptimizationTile extends StatelessWidget {
  final PackItemModel item;
  final void Function(PackItemModel) onUpdate;

  const _OptimizationTile({required this.item, required this.onUpdate});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final name = item.gearItem?.name ?? '—';
    final weight = item.totalWeight.toGrams();

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.backpack_rounded, size: 16, color: cs.primary),
                const SizedBox(width: 8),
                Expanded(
                    child: Text(name,
                        style: const TextStyle(fontWeight: FontWeight.w600))),
                Text(weight,
                    style: TextStyle(
                        fontSize: 12,
                        color: cs.onSurface.withValues(alpha: 0.5))),
              ],
            ),
            const SizedBox(height: 8),
            // Utilisé ?
            _TriChoice(
              label: 'Utilisé ?',
              value: item.isUsed,
              onChanged: (v) => onUpdate(
                  item..isUsed = v),
            ),
            // Utile ?
            _TriChoice(
              label: 'Utile ?',
              value: item.isUseful,
              onChanged: (v) => onUpdate(item..isUseful = v),
            ),
            // À garder ?
            _TriChoice(
              label: 'À garder ?',
              value: item.keepForNext,
              onChanged: (v) => onUpdate(item..keepForNext = v),
            ),
          ],
        ),
      ),
    );
  }
}

class _TriChoice extends StatelessWidget {
  final String label;
  final bool? value;
  final void Function(bool?) onChanged;

  const _TriChoice(
      {required this.label, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 100,
          child: Text(label,
              style: const TextStyle(fontSize: 13)),
        ),
        _Btn('Oui', true, value == true, () => onChanged(true)),
        const SizedBox(width: 6),
        _Btn('Non', false, value == false, () => onChanged(false)),
        const SizedBox(width: 6),
        _Btn('—', null, value == null, () => onChanged(null)),
      ],
    );
  }
}

class _Btn extends StatelessWidget {
  final String label;
  final bool? val;
  final bool selected;
  final VoidCallback onTap;
  const _Btn(this.label, this.val, this.selected, this.onTap);

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    Color bg = selected
        ? (val == true
            ? Colors.green
            : val == false
                ? cs.error
                : cs.outline)
        : cs.surfaceContainerLow;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding:
            const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(label,
            style: TextStyle(
                color: selected ? Colors.white : cs.onSurface,
                fontSize: 12,
                fontWeight: FontWeight.w500)),
      ),
    );
  }
}
