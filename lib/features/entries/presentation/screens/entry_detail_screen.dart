import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:photo_view/photo_view.dart';
import 'package:photo_view/photo_view_gallery.dart';
import 'package:triptrek/core/utils/extensions.dart';
import 'package:triptrek/core/widgets/confirm_dialog.dart';
import 'package:triptrek/features/entries/data/models/entry_model.dart';
import 'package:triptrek/features/entries/presentation/providers/entries_provider.dart';

// Provider pour charger un entry par id
final _entryByIdProvider =
    FutureProvider.family<EntryModel?, (String, String)>((ref, args) async {
  final repo = ref.read(entryRepositoryProvider);
  return repo.getById(args.$2);
});

class EntryDetailScreen extends ConsumerWidget {
  final String trekId;
  final String entryId;

  const EntryDetailScreen(
      {super.key, required this.trekId, required this.entryId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entryAsync = ref.watch(_entryByIdProvider((trekId, entryId)));

    return entryAsync.when(
      loading: () =>
          const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (e, _) => Scaffold(body: Center(child: Text('Erreur: $e'))),
      data: (entry) {
        if (entry == null) {
          return const Scaffold(
              body: Center(child: Text('Journée introuvable')));
        }
        return _EntryDetailBody(
            trekId: trekId, entry: entry, onRefresh: () {
          ref.invalidate(_entryByIdProvider((trekId, entryId)));
        });
      },
    );
  }
}

class _EntryDetailBody extends ConsumerWidget {
  final String trekId;
  final EntryModel entry;
  final VoidCallback onRefresh;

  const _EntryDetailBody(
      {required this.trekId,
      required this.entry,
      required this.onRefresh});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(entry.date.toDisplayDate()),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_rounded),
            onPressed: () => context
                .push('/treks/$trekId/entries/${entry.id}/edit')
                .then((_) => onRefresh()),
          ),
          IconButton(
            icon: Icon(Icons.delete_rounded, color: cs.error),
            onPressed: () async {
              final confirm = await showConfirmDialog(context,
                  title: 'Supprimer cette journée ?');
              if (!confirm) return;
              await ref
                  .read(entriesProvider(trekId).notifier)
                  .delete(entry.id);
              if (context.mounted) context.pop();
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Itinéraire
          if (entry.startLocation.isNotEmpty || entry.endLocation.isNotEmpty)
            _section(
              context,
              'Itinéraire',
              Icons.route_rounded,
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (entry.startLocation.isNotEmpty)
                    _row(Icons.trip_origin_rounded, 'Départ',
                        entry.startLocation, cs),
                  if (entry.endLocation.isNotEmpty)
                    _row(Icons.place_rounded, 'Arrivée',
                        entry.endLocation, cs),
                ],
              ),
            ),

          // Stats
          _section(
            context,
            'Statistiques',
            Icons.bar_chart_rounded,
            Wrap(
              spacing: 12,
              runSpacing: 8,
              children: [
                _statChip('Distance', entry.distance.toKm(),
                    Icons.route_rounded, cs),
                _statChip('D+', entry.dPlus.toMeter(),
                    Icons.trending_up_rounded, cs),
                _statChip('D-', entry.dMinus.toMeter(),
                    Icons.trending_down_rounded, cs),
                _statChip('Alt. min', entry.altMin.toMeter(),
                    Icons.arrow_downward_rounded, cs),
                _statChip('Alt. max', entry.altMax.toMeter(),
                    Icons.arrow_upward_rounded, cs),
                _statChip('Coût', entry.dailyCost.toEuro(),
                    Icons.euro_rounded, cs),
              ],
            ),
          ),

          // Hébergement
          _section(
            context,
            'Hébergement',
            Icons.hotel_rounded,
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _row(Icons.home_rounded, 'Type',
                    entry.accommodationType.label, cs),
                if (entry.accommodationName != null &&
                    entry.accommodationName!.isNotEmpty)
                  _row(Icons.label_rounded, 'Nom',
                      entry.accommodationName!, cs),
                if (entry.accommodationPrice != null)
                  _row(Icons.euro_rounded, 'Prix',
                      entry.accommodationPrice!.toEuro(), cs),
              ],
            ),
          ),

          // Météo
          if (entry.weather.isNotEmpty)
            _section(
              context,
              'Météo',
              Icons.wb_sunny_rounded,
              Text(entry.weather),
            ),

          // Villages
          if (entry.villages.isNotEmpty)
            _section(
              context,
              'Villages traversés',
              Icons.location_city_rounded,
              Text(entry.villages),
            ),

          // Points d'eau
          _section(
            context,
            'Points d\'eau',
            Icons.water_drop_rounded,
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                        entry.hasWater
                            ? Icons.check_circle_rounded
                            : Icons.cancel_rounded,
                        color: entry.hasWater ? Colors.blue : cs.error,
                        size: 18),
                    const SizedBox(width: 8),
                    Text(entry.hasWater ? 'Disponible' : 'Non disponible'),
                  ],
                ),
                if (entry.waterDesc != null && entry.waterDesc!.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(entry.waterDesc!,
                        style: Theme.of(context).textTheme.bodySmall),
                  ),
              ],
            ),
          ),

          // Ravitaillement
          _section(
            context,
            'Ravitaillement',
            Icons.shopping_bag_rounded,
            Row(
              children: [
                Icon(
                    entry.hasResupply
                        ? Icons.check_circle_rounded
                        : Icons.cancel_rounded,
                    color: entry.hasResupply ? Colors.green : cs.error,
                    size: 18),
                const SizedBox(width: 8),
                Text(entry.hasResupply ? 'Oui' : 'Non'),
              ],
            ),
          ),

          // Notes
          if (entry.notes.isNotEmpty)
            _section(
              context,
              'Notes',
              Icons.notes_rounded,
              Text(entry.notes),
            ),

          // Photos
          if (entry.photos.isNotEmpty)
            _section(
              context,
              'Photos (${entry.photos.length})',
              Icons.photo_library_rounded,
              _PhotoGrid(photos: entry.photos),
            ),

          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _section(BuildContext context, String title, IconData icon,
      Widget content) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 16, color: cs.primary),
                const SizedBox(width: 8),
                Text(title,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold)),
              ],
            ),
            const SizedBox(height: 12),
            content,
          ],
        ),
      ),
    );
  }

  Widget _row(
          IconData icon, String label, String value, ColorScheme cs) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Row(
          children: [
            Icon(icon, size: 14, color: cs.onSurface.withValues(alpha: 0.5)),
            const SizedBox(width: 8),
            Text('$label: ',
                style: TextStyle(
                    color: cs.onSurface.withValues(alpha: 0.6),
                    fontSize: 13)),
            Expanded(
                child: Text(value,
                    style: const TextStyle(fontWeight: FontWeight.w500))),
          ],
        ),
      );

  Widget _statChip(
      String label, String value, IconData icon, ColorScheme cs) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: cs.primaryContainer.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Icon(icon, size: 16, color: cs.primary),
          const SizedBox(height: 2),
          Text(value,
              style: const TextStyle(
                  fontWeight: FontWeight.bold, fontSize: 13)),
          Text(label, style: TextStyle(fontSize: 10, color: cs.onSurface.withValues(alpha: 0.5))),
        ],
      ),
    );
  }
}

class _PhotoGrid extends StatelessWidget {
  final List<EntryPhoto> photos;
  const _PhotoGrid({required this.photos});

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 4,
        mainAxisSpacing: 4,
      ),
      itemCount: photos.length,
      itemBuilder: (context, i) {
        return GestureDetector(
          onTap: () => _openGallery(context, i),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.file(File(photos[i].imagePath),
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                    color: Colors.grey.shade200,
                    child: const Icon(Icons.broken_image_rounded))),
          ),
        );
      },
    );
  }

  void _openGallery(BuildContext context, int initial) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            backgroundColor: Colors.black,
            foregroundColor: Colors.white,
          ),
          body: PhotoViewGallery.builder(
            itemCount: photos.length,
            pageController: PageController(initialPage: initial),
            builder: (_, i) => PhotoViewGalleryPageOptions(
              imageProvider: FileImage(File(photos[i].imagePath)),
              minScale: PhotoViewComputedScale.contained,
            ),
          ),
        ),
      ),
    );
  }
}
