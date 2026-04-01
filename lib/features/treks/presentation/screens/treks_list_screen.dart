import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:triptrek/core/utils/extensions.dart';
import 'package:triptrek/core/widgets/confirm_dialog.dart';
import 'package:triptrek/core/widgets/empty_state.dart';
import 'package:triptrek/features/pack/presentation/providers/pack_provider.dart';
import 'package:triptrek/features/treks/data/models/trek_model.dart';
import 'package:triptrek/features/treks/presentation/providers/treks_provider.dart';
import 'package:triptrek/features/treks/presentation/widgets/trek_card.dart';

class TreksListScreen extends ConsumerWidget {
  const TreksListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final treksAsync = ref.watch(treksProvider);
    final weightAsync = ref.watch(gearLibraryWeightProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('TripTrek'),
        actions: [
          TextButton.icon(
            icon: const Icon(Icons.backpack_rounded),
            label: weightAsync.maybeWhen(
              data: (w) => Text(w > 0 ? w.toKg() : 'Matériel'),
              orElse: () => const Text('Matériel'),
            ),
            onPressed: () => context.push('/gear'),
          ),
        ],
      ),
      body: treksAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Erreur: $e')),
        data: (treks) {
          if (treks.isEmpty) {
            return EmptyState(
              icon: Icons.landscape_rounded,
              title: 'Aucun trek pour l\'instant',
              subtitle: 'Créez votre premier trek pour commencer l\'aventure.',
              action: FilledButton.icon(
                onPressed: () => context.push('/treks/new'),
                icon: const Icon(Icons.add),
                label: const Text('Nouveau trek'),
              ),
            );
          }

          final stats = _computeGlobalStats(treks);

          return RefreshIndicator(
            onRefresh: () => ref.read(treksProvider.notifier).load(),
            child: CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: _GlobalStatsCard(stats: stats),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
                  sliver: SliverList.separated(
                    itemCount: treks.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, i) {
                      final trek = treks[i];
                      return TrekCard(
                        trek: trek,
                        onTap: () => context.push('/treks/${trek.id}'),
                        onDelete: () async {
                          final confirm = await showConfirmDialog(
                            context,
                            title: 'Supprimer "${trek.title}" ?',
                            content:
                                'Toutes les journées, photos et données associées seront supprimées.',
                          );
                          if (confirm) {
                            ref.read(treksProvider.notifier).delete(trek.id);
                          }
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/treks/new'),
        icon: const Icon(Icons.add),
        label: const Text('Nouveau trek'),
      ),
    );
  }

  Map<String, dynamic> _computeGlobalStats(List<TrekModel> treks) {
    return {
      'total': treks.length,
      'completed': treks.where((t) => t.status == TrekStatus.completed).length,
      'distance': treks.fold(0.0, (s, t) => s + t.totalDistance),
      'cost': treks.fold(0.0, (s, t) => s + t.totalCost),
      'dplus': treks.fold(0.0, (s, t) => s + t.dPlusCumul),
    };
  }
}

class _GlobalStatsCard extends StatelessWidget {
  final Map<String, dynamic> stats;
  const _GlobalStatsCard({required this.stats});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [cs.primary, cs.primaryContainer],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Statistiques globales',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: cs.onPrimary.withValues(alpha: 0.8))),
          const SizedBox(height: 12),
          Row(
            children: [
              _Stat('Treks', '${stats['total']}', Icons.landscape_rounded,
                  cs.onPrimary),
              _Stat('Terminés', '${stats['completed']}',
                  Icons.check_circle_rounded, cs.onPrimary),
              _Stat(
                  'Distance',
                  '${(stats['distance'] as double).toStringAsFixed(0)} km',
                  Icons.route_rounded,
                  cs.onPrimary),
              _Stat(
                  'D+ total',
                  '${(stats['dplus'] as double).toStringAsFixed(0)} m',
                  Icons.terrain_rounded,
                  cs.onPrimary),
            ],
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _Stat(this.label, this.value, this.icon, this.color);

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Icon(icon, color: color.withValues(alpha: 0.8), size: 20),
          const SizedBox(height: 4),
          Text(value,
              style: TextStyle(
                  color: color, fontWeight: FontWeight.bold, fontSize: 16)),
          Text(label,
              style:
                  TextStyle(color: color.withValues(alpha: 0.7), fontSize: 10)),
        ],
      ),
    );
  }
}
