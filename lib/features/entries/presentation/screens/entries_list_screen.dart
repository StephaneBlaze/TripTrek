import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:triptrek/core/widgets/confirm_dialog.dart';
import 'package:triptrek/core/widgets/empty_state.dart';
import 'package:triptrek/features/entries/presentation/providers/entries_provider.dart';
import 'package:triptrek/features/entries/presentation/widgets/entry_card.dart';

class EntriesListScreen extends ConsumerWidget {
  final String trekId;
  const EntriesListScreen({super.key, required this.trekId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entriesAsync = ref.watch(entriesProvider(trekId));

    return Scaffold(
      body: entriesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Erreur: $e')),
        data: (entries) {
          if (entries.isEmpty) {
            return EmptyState(
              icon: Icons.calendar_today_rounded,
              title: 'Aucune journée',
              subtitle: 'Ajoutez votre première journée de trek.',
              action: FilledButton.icon(
                onPressed: () =>
                    context.push('/treks/$trekId/entries/new'),
                icon: const Icon(Icons.add),
                label: const Text('Ajouter une journée'),
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: () =>
                ref.read(entriesProvider(trekId).notifier).load(),
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
              itemCount: entries.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, i) {
                final entry = entries[i];
                return EntryCard(
                  entry: entry,
                  dayNumber: i + 1,
                  onTap: () => context
                      .push('/treks/$trekId/entries/${entry.id}'),
                  onDelete: () async {
                    final confirm = await showConfirmDialog(
                      context,
                      title: 'Supprimer cette journée ?',
                    );
                    if (confirm) {
                      ref
                          .read(entriesProvider(trekId).notifier)
                          .delete(entry.id);
                    }
                  },
                );
              },
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => context.push('/treks/$trekId/entries/new'),
        child: const Icon(Icons.add),
      ),
    );
  }
}
