import 'dart:io';
import 'package:flutter/material.dart';
import 'package:triptrek/core/theme/app_theme.dart';
import 'package:triptrek/core/utils/extensions.dart';
import 'package:triptrek/features/treks/data/models/trek_model.dart';

class TrekCard extends StatelessWidget {
  final TrekModel trek;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  const TrekCard({
    super.key,
    required this.trek,
    required this.onTap,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final diffColor = AppTheme.difficultyColor(trek.difficulty.name, context);
    final statusColor = AppTheme.statusColor(trek.status.name, context);

    return Dismissible(
      key: Key(trek.id),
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
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Image de couverture
              if (trek.coverImagePath != null)
                SizedBox(
                  height: 160,
                  width: double.infinity,
                  child: Image.file(
                    File(trek.coverImagePath!),
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => _placeholder(cs),
                  ),
                )
              else
                _placeholder(cs),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            trek.title,
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.bold),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: statusColor.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            trek.status.label,
                            style: TextStyle(
                                color: statusColor,
                                fontSize: 11,
                                fontWeight: FontWeight.w600),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    if (trek.region.isNotEmpty || trek.country.isNotEmpty)
                      Text(
                        [trek.region, trek.country]
                            .where((s) => s.isNotEmpty)
                            .join(', '),
                        style: Theme.of(context)
                            .textTheme
                            .bodySmall
                            ?.copyWith(color: cs.onSurface.withValues(alpha: 0.6)),
                      ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        _statChip(Icons.calendar_today_rounded,
                            trek.startDate.toDisplayDate(), cs),
                        const SizedBox(width: 8),
                        _statChip(
                            Icons.route_rounded,
                            trek.totalDistance.toKm(),
                            cs),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: diffColor.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            trek.difficulty.label,
                            style: TextStyle(
                                color: diffColor,
                                fontSize: 11,
                                fontWeight: FontWeight.w600),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        _statChip(
                            Icons.today_rounded,
                            '${trek.entryCount} jour${trek.entryCount > 1 ? 's' : ''}',
                            cs),
                        const SizedBox(width: 8),
                        _statChip(
                            Icons.euro_rounded,
                            trek.totalCost.toEuro(),
                            cs),
                        const SizedBox(width: 8),
                        _statChip(
                            Icons.terrain_rounded,
                            'D+ ${trek.dPlusCumul.toMeter()}',
                            cs),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _placeholder(ColorScheme cs) => Container(
        height: 120,
        color: cs.primaryContainer,
        child: Center(
          child: Icon(Icons.landscape_rounded,
              size: 48, color: cs.onPrimaryContainer.withValues(alpha: 0.4)),
        ),
      );

  Widget _statChip(IconData icon, String label, ColorScheme cs) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: cs.onSurface.withValues(alpha: 0.5)),
          const SizedBox(width: 3),
          Text(label,
              style: TextStyle(
                  fontSize: 12,
                  color: cs.onSurface.withValues(alpha: 0.7))),
        ],
      );
}
