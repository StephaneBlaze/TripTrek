import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:gpx/gpx.dart';
import 'package:latlong2/latlong.dart';

class GpxMapWidget extends StatelessWidget {
  final List<String> gpxContents;
  final double height;
  final bool interactive;

  const GpxMapWidget({
    super.key,
    required this.gpxContents,
    this.height = 200,
    this.interactive = true,
  });

  static List<LatLng> parsePoints(String content) {
    try {
      final gpx = GpxReader().fromString(content);
      final pts = <LatLng>[];
      for (final trk in gpx.trks) {
        for (final seg in trk.trksegs) {
          for (final pt in seg.trkpts) {
            if (pt.lat != null && pt.lon != null) {
              pts.add(LatLng(pt.lat!, pt.lon!));
            }
          }
        }
      }
      return pts;
    } catch (_) {
      return [];
    }
  }

  static LatLngBounds? computeBounds(List<LatLng> pts) {
    if (pts.isEmpty) return null;
    var minLat = pts.first.latitude;
    var maxLat = pts.first.latitude;
    var minLng = pts.first.longitude;
    var maxLng = pts.first.longitude;
    for (final p in pts) {
      if (p.latitude < minLat) minLat = p.latitude;
      if (p.latitude > maxLat) maxLat = p.latitude;
      if (p.longitude < minLng) minLng = p.longitude;
      if (p.longitude > maxLng) maxLng = p.longitude;
    }
    return LatLngBounds(LatLng(minLat, minLng), LatLng(maxLat, maxLng));
  }

  @override
  Widget build(BuildContext context) {
    final colors = [
      Colors.blue, Colors.orange, Colors.green, Colors.purple, Colors.red,
    ];

    final tracks = gpxContents.asMap().entries.map((e) {
      return (points: parsePoints(e.value), color: colors[e.key % colors.length]);
    }).where((t) => t.points.isNotEmpty).toList();

    if (tracks.isEmpty) return const SizedBox.shrink();

    final allPts = tracks.expand((t) => t.points).toList();
    final bounds = computeBounds(allPts);
    if (bounds == null) return const SizedBox.shrink();

    final polylines = tracks
        .map((t) => Polyline(points: t.points, color: t.color, strokeWidth: 3.5))
        .toList();

    final markers = <Marker>[];
    for (final track in tracks) {
      markers.add(_dot(track.points.first, Colors.green));
      if (track.points.length > 1) markers.add(_dot(track.points.last, Colors.red));
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        height: height,
        child: FlutterMap(
          options: MapOptions(
            initialCameraFit: CameraFit.bounds(
              bounds: bounds,
              padding: const EdgeInsets.all(24),
            ),
            interactionOptions: InteractionOptions(
              flags: interactive ? InteractiveFlag.all : InteractiveFlag.none,
            ),
          ),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.triptrek.app',
            ),
            PolylineLayer(polylines: polylines),
            MarkerLayer(markers: markers),
          ],
        ),
      ),
    );
  }

  Marker _dot(LatLng point, Color color) => Marker(
        point: point,
        width: 16,
        height: 16,
        child: Container(
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 2),
          ),
        ),
      );
}
