import 'dart:io';
import 'package:flutter/material.dart';
import 'package:triptrek/core/utils/extensions.dart';
import 'package:triptrek/core/widgets/gpx_map_widget.dart';
import 'package:triptrek/features/entries/data/models/entry_model.dart';

class EntryCard extends StatelessWidget {
  final EntryModel entry;
  final int dayNumber;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  const EntryCard({
    super.key,
    required this.entry,
    required this.dayNumber,
    required this.onTap,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final displayPhotos = entry.photos.take(2).toList();

    return Dismissible(
      key: Key(entry.id),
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
      confirmDismiss: (_) async => true,
      onDismissed: (_) => onDelete(),
      child: Card(
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Photos (max 2) en ligne
              if (displayPhotos.isNotEmpty)
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(16)),
                  child: displayPhotos.length == 1
                      ? Image.file(
                          File(displayPhotos[0].imagePath),
                          height: 120,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) =>
                              const SizedBox.shrink(),
                        )
                      : Row(
                          children: displayPhotos.asMap().entries.map((e) {
                            final isFirst = e.key == 0;
                            return Expanded(
                              child: Padding(
                                padding: EdgeInsets.only(
                                    right: isFirst ? 1 : 0,
                                    left: isFirst ? 0 : 1),
                                child: Image.file(
                                  File(e.value.imagePath),
                                  height: 120,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) =>
                                      const SizedBox.shrink(),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Numéro de jour
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: cs.primaryContainer,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Center(
                        child: Text('J$dayNumber',
                            style: TextStyle(
                                color: cs.onPrimaryContainer,
                                fontWeight: FontWeight.bold,
                                fontSize: 14)),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            entry.date.toDisplayDate(),
                            style: Theme.of(context)
                                .textTheme
                                .labelSmall
                                ?.copyWith(
                                    color: cs.onSurface
                                        .withValues(alpha: 0.5)),
                          ),
                          const SizedBox(height: 2),
                          if (entry.startLocation.isNotEmpty ||
                              entry.endLocation.isNotEmpty)
                            Text(
                              [entry.startLocation, entry.endLocation]
                                  .where((s) => s.isNotEmpty)
                                  .join(' → '),
                              style: Theme.of(context)
                                  .textTheme
                                  .titleSmall
                                  ?.copyWith(fontWeight: FontWeight.w600),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 4,
                            children: [
                              if (entry.distance > 0)
                                _chip(Icons.route_rounded,
                                    entry.distance.toKm(), cs),
                              if (entry.dPlus > 0)
                                _chip(Icons.trending_up_rounded,
                                    'D+ ${entry.dPlus.toMeter()}', cs),
                              if (entry.dailyCost > 0)
                                _chip(Icons.euro_rounded,
                                    entry.dailyCost.toEuro(), cs),
                              _chip(
                                  entry.accommodationType ==
                                          AccommodationType.refuge
                                      ? Icons.house_rounded
                                      : entry.accommodationType ==
                                              AccommodationType.camping
                                          ? Icons.cabin_rounded
                                          : Icons.bedtime_rounded,
                                  entry.accommodationType.label,
                                  cs),
                              if (entry.photos.length > 2)
                                _chip(Icons.photo_library_rounded,
                                    '+${entry.photos.length - 2} photos',
                                    cs),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              // Carte GPX — AbsorbPointer pour laisser les tuiles charger
              // sans capturer les gestes de scroll
              if (entry.gpxContent != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                  child: AbsorbPointer(
                    child: GpxMapWidget(
                      gpxContents: [entry.gpxContent!],
                      height: 130,
                      interactive: true, // tuiles chargées normalement
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _chip(IconData icon, String label, ColorScheme cs) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: cs.primary),
          const SizedBox(width: 3),
          Text(label,
              style: TextStyle(
                  fontSize: 11,
                  color: cs.onSurface.withValues(alpha: 0.7))),
        ],
      );
}
