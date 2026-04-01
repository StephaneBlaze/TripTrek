import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:triptrek/core/utils/extensions.dart';
import 'package:triptrek/core/widgets/confirm_dialog.dart';
import 'package:triptrek/core/widgets/empty_state.dart';
import 'package:triptrek/features/gear/presentation/providers/gear_provider.dart';

class GearListScreen extends ConsumerWidget {
  const GearListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gearAsync = ref.watch(gearProvider);
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Bibliothèque de matériel'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(60),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Rechercher...',
                prefixIcon: const Icon(Icons.search_rounded),
                isDense: true,
                filled: true,
                fillColor: cs.surface,
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onChanged: (v) =>
                  ref.read(gearProvider.notifier).load(search: v),
            ),
          ),
        ),
      ),
      body: gearAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Erreur: $e')),
        data: (items) {
          if (items.isEmpty) {
            return EmptyState(
              icon: Icons.backpack_rounded,
              title: 'Aucun équipement',
              subtitle: 'Ajoutez votre matériel pour constituer votre sac.',
              action: FilledButton.icon(
                onPressed: () => context.push('/gear/new'),
                icon: const Icon(Icons.add),
                label: const Text('Ajouter un équipement'),
              ),
            );
          }

          final totalWeight = items.fold(0, (s, i) => s + i.weight);
          final totalValue = items.fold(0.0, (s, i) => s + i.price);

          return Column(
            children: [
              // Stats bar
              Container(
                margin: const EdgeInsets.all(16),
                padding: const EdgeInsets.symmetric(
                    vertical: 12, horizontal: 16),
                decoration: BoxDecoration(
                  color: cs.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _Stat('${items.length}', 'Items',
                        Icons.inventory_2_rounded),
                    _Stat(totalWeight.toKg(), 'Poids total',
                        Icons.scale_rounded),
                    _Stat(totalValue.toEuro(), 'Valeur',
                        Icons.euro_rounded),
                  ],
                ),
              ),
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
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
                      confirmDismiss: (_) async =>
                          showConfirmDialog(context,
                              title: 'Supprimer "${item.name}" ?'),
                      onDismissed: (_) =>
                          ref.read(gearProvider.notifier).delete(item.id),
                      child: Card(
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: cs.primaryContainer,
                            child: Icon(Icons.backpack_rounded,
                                color: cs.onPrimaryContainer, size: 20),
                          ),
                          title: Text(item.name,
                              style: const TextStyle(
                                  fontWeight: FontWeight.w600)),
                          subtitle: Text(
                              [
                                if (item.brand.isNotEmpty) item.brand,
                                if (item.modelName.isNotEmpty) item.modelName,
                              ].join(' · '),
                              maxLines: 1),
                          trailing: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(item.weight.toGrams(),
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13)),
                              Text(item.price.toEuro(),
                                  style: TextStyle(
                                      fontSize: 11,
                                      color: cs.onSurface
                                          .withValues(alpha: 0.5))),
                            ],
                          ),
                          onTap: () => context.push('/gear/${item.id}/edit'),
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
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/gear/new'),
        icon: const Icon(Icons.add),
        label: const Text('Ajouter'),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  final String value;
  final String label;
  final IconData icon;
  const _Stat(this.value, this.label, this.icon);

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Column(
      children: [
        Icon(icon, size: 18, color: cs.primary),
        const SizedBox(height: 2),
        Text(value,
            style:
                const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
        Text(label,
            style: TextStyle(
                fontSize: 10, color: cs.onSurface.withValues(alpha: 0.5))),
      ],
    );
  }
}
