import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gpx/gpx.dart';
import 'package:latlong2/latlong.dart';
import 'package:triptrek/core/widgets/empty_state.dart';
import 'package:triptrek/features/entries/data/models/entry_model.dart';
import 'package:triptrek/features/entries/presentation/providers/entries_provider.dart';

class MapScreen extends ConsumerWidget {
  final String trekId;
  const MapScreen({super.key, required this.trekId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entriesAsync = ref.watch(entriesProvider(trekId));
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('Carte du trek'),
      ),
      body: entriesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('$e')),
        data: (entries) {
          final withGpx =
              entries.where((e) => e.gpxContent != null).toList();

          if (withGpx.isEmpty) {
            return const EmptyState(
              icon: Icons.map_rounded,
              title: 'Aucune trace GPX',
              subtitle:
                  'Importez des fichiers GPX dans vos journées pour afficher les tracés.',
            );
          }

          final tracks = _buildTracks(withGpx);
          final allPoints =
              tracks.expand((t) => t.points).toList();

          if (allPoints.isEmpty) {
            return const EmptyState(
              icon: Icons.map_rounded,
              title: 'Traces vides',
              subtitle: 'Les fichiers GPX ne contiennent pas de points.',
            );
          }

          final bounds = _computeBounds(allPoints);

          return FlutterMap(
            options: MapOptions(
              initialCameraFit: CameraFit.bounds(
                bounds: bounds,
                padding: const EdgeInsets.all(40),
              ),
            ),
            children: [
              TileLayer(
                urlTemplate:
                    'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.triptrek.app',
              ),
              PolylineLayer(polylines: tracks),
              MarkerLayer(
                markers: _buildMarkers(withGpx, cs),
              ),
            ],
          );
        },
      ),
    );
  }

  List<Polyline> _buildTracks(List<EntryModel> entries) {
    final colors = [
      Colors.blue,
      Colors.orange,
      Colors.green,
      Colors.purple,
      Colors.red,
      Colors.teal,
    ];

    return entries.asMap().entries.map((e) {
      final index = e.key;
      final entry = e.value;
      final points = _parseGpxPoints(entry.gpxContent!);
      return Polyline(
        points: points,
        color: colors[index % colors.length],
        strokeWidth: 3.5,
      );
    }).toList();
  }

  List<LatLng> _parseGpxPoints(String gpxContent) {
    try {
      final gpx = GpxReader().fromString(gpxContent);
      final points = <LatLng>[];
      for (final trk in gpx.trks) {
        for (final seg in trk.trksegs) {
          for (final pt in seg.trkpts) {
            if (pt.lat != null && pt.lon != null) {
              points.add(LatLng(pt.lat!, pt.lon!));
            }
          }
        }
      }
      return points;
    } catch (_) {
      return [];
    }
  }

  List<Marker> _buildMarkers(
      List<EntryModel> entries, ColorScheme cs) {
    final markers = <Marker>[];
    for (final entry in entries) {
      final points = _parseGpxPoints(entry.gpxContent!);
      if (points.isEmpty) continue;

      // Marqueur départ
      markers.add(Marker(
        point: points.first,
        width: 24,
        height: 24,
        child: Container(
          decoration: const BoxDecoration(
            color: Colors.green,
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.trip_origin_rounded,
              color: Colors.white, size: 14),
        ),
      ));

      // Marqueur arrivée
      markers.add(Marker(
        point: points.last,
        width: 24,
        height: 24,
        child: Container(
          decoration: const BoxDecoration(
            color: Colors.red,
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.place_rounded,
              color: Colors.white, size: 14),
        ),
      ));
    }
    return markers;
  }

  LatLngBounds _computeBounds(List<LatLng> points) {
    double minLat = points.first.latitude;
    double maxLat = points.first.latitude;
    double minLng = points.first.longitude;
    double maxLng = points.first.longitude;

    for (final p in points) {
      if (p.latitude < minLat) minLat = p.latitude;
      if (p.latitude > maxLat) maxLat = p.latitude;
      if (p.longitude < minLng) minLng = p.longitude;
      if (p.longitude > maxLng) maxLng = p.longitude;
    }

    return LatLngBounds(
      LatLng(minLat, minLng),
      LatLng(maxLat, maxLng),
    );
  }
}
