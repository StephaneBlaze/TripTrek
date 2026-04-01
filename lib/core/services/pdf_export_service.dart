import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:gpx/gpx.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:triptrek/core/utils/extensions.dart';
import 'package:triptrek/features/entries/data/models/entry_model.dart';
import 'package:triptrek/features/entries/data/repositories/entry_repository.dart';
import 'package:triptrek/features/pack/data/models/pack_item_model.dart';
import 'package:triptrek/features/pack/data/repositories/pack_repository.dart';
import 'package:triptrek/features/treks/data/models/trek_model.dart';

class _Fonts {
  final pw.Font regular;
  final pw.Font bold;
  final pw.Font italic;
  const _Fonts(this.regular, this.bold, this.italic);
}

class PdfExportService {
  final EntryRepository entryRepo;
  final PackRepository packRepo;

  PdfExportService({required this.entryRepo, required this.packRepo});

  static final _green = PdfColor.fromHex('#2E7D32');
  static final _greenDark = PdfColor.fromHex('#1B5E20');
  static final _greenLight = PdfColor.fromHex('#C8E6C9');
  static final _greenAccent = PdfColor.fromHex('#66BB6A');
  static final _grey = PdfColor.fromHex('#757575');
  static final _greyLight = PdfColor.fromHex('#BDBDBD');
  static final _lightGrey = PdfColor.fromHex('#F5F5F5');

  Future<Uint8List> generate(TrekModel trek) async {
    final entries = await entryRepo.getByTrekId(trek.id);
    final packItems = await packRepo.getByTrekId(trek.id);

    // OpenSans : couverture Unicode complète (€, →, accents, —, •, etc.)
    final fonts = _Fonts(
      await PdfGoogleFonts.openSansRegular(),
      await PdfGoogleFonts.openSansBold(),
      await PdfGoogleFonts.openSansItalic(),
    );

    final theme = pw.ThemeData.withFont(
      base: fonts.regular,
      bold: fonts.bold,
      italic: fonts.italic,
    );

    final pdf =
        pw.Document(title: trek.title, author: 'TripTrek', theme: theme);

    pdf.addPage(await _coverPage(trek, fonts));

    for (int i = 0; i < entries.length; i++) {
      pdf.addPage(await _entryPage(entries[i], i + 1, entries.length, fonts));
    }

    if (packItems.isNotEmpty) {
      pdf.addPage(_packPage(packItems, fonts));
    }

    return pdf.save();
  }

  // ─── Header de marque TripTrek ──────────────────────────────────────────────

  pw.Widget _triptrekHeader(_Fonts f) => pw.Container(
        decoration: pw.BoxDecoration(
          gradient: pw.LinearGradient(
            colors: [_greenDark, _green, _greenAccent],
            begin: pw.Alignment.centerLeft,
            end: pw.Alignment.centerRight,
          ),
          borderRadius: pw.BorderRadius.circular(10),
        ),
        padding: const pw.EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        child: pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.center,
          children: [
            // Logo montagne géométrique
            pw.SizedBox(
              width: 38,
              height: 38,
              child: pw.CustomPaint(
                size: const PdfPoint(38, 38),
                painter: (canvas, size) {
                  // Pic arrière (gauche) — vert clair
                  canvas
                    ..setFillColor(PdfColor.fromHex('#A5D6A7'))
                    ..moveTo(0, 0)
                    ..lineTo(20, 32)
                    ..lineTo(40, 0)
                    ..fillPath();
                  // Pic avant (droite) — blanc
                  canvas
                    ..setFillColor(PdfColors.white)
                    ..moveTo(14, 0)
                    ..lineTo(28, 26)
                    ..lineTo(42, 0)
                    ..fillPath();
                  // Neige au sommet
                  canvas
                    ..setFillColor(PdfColors.white)
                    ..moveTo(14, 0)
                    ..lineTo(18, 8)
                    ..lineTo(22, 0)
                    ..fillPath();
                },
              ),
            ),
            pw.SizedBox(width: 14),
            // Nom de l'app
            pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              mainAxisAlignment: pw.MainAxisAlignment.center,
              children: [
                pw.RichText(
                  text: pw.TextSpan(children: [
                    pw.TextSpan(
                      text: 'TRIP',
                      style: pw.TextStyle(
                        font: f.bold,
                        color: PdfColors.white,
                        fontSize: 22,
                        letterSpacing: 2,
                      ),
                    ),
                    pw.TextSpan(
                      text: 'TREK',
                      style: pw.TextStyle(
                        font: f.bold,
                        color: _greenLight,
                        fontSize: 22,
                        letterSpacing: 2,
                      ),
                    ),
                  ]),
                ),
                pw.Text(
                  'Carnet de Trek Numerique',
                  style: pw.TextStyle(
                    font: f.italic,
                    color: PdfColors.white,
                    fontSize: 9,
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ),
            pw.Spacer(),
            // Date de génération
            pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.end,
              mainAxisAlignment: pw.MainAxisAlignment.center,
              children: [
                pw.Text(
                  'Genere le',
                  style: pw.TextStyle(
                      font: f.regular, color: _greenLight, fontSize: 8),
                ),
                pw.Text(
                  DateTime.now().toDisplayDate(),
                  style: pw.TextStyle(
                      font: f.bold, color: PdfColors.white, fontSize: 10),
                ),
              ],
            ),
          ],
        ),
      );

  // Petit header compact pour les pages intérieures
  pw.Widget _pageHeader(String title, _Fonts f) => pw.Row(
        children: [
          pw.Container(width: 4, height: 20, color: _green),
          pw.SizedBox(width: 8),
          pw.Text(
            'TRIPTREK',
            style: pw.TextStyle(
                font: f.bold, fontSize: 8, color: _green, letterSpacing: 1.5),
          ),
          pw.SizedBox(width: 8),
          pw.Container(width: 1, height: 12, color: _greyLight),
          pw.SizedBox(width: 8),
          pw.Expanded(
            child: pw.Text(
              title,
              style: pw.TextStyle(font: f.regular, fontSize: 9, color: _grey),
              overflow: pw.TextOverflow.clip,
            ),
          ),
        ],
      );

  // ─── Page de couverture ─────────────────────────────────────────────────────

  Future<pw.Page> _coverPage(TrekModel trek, _Fonts f) async {
    pw.ImageProvider? coverImage;
    if (trek.coverImagePath != null) {
      final file = File(trek.coverImagePath!);
      if (await file.exists()) {
        coverImage = pw.MemoryImage(await file.readAsBytes());
      }
    }

    return pw.Page(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(32),
      build: (_) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          _triptrekHeader(f),
          pw.SizedBox(height: 28),
          if (coverImage != null) ...[
            pw.ClipRRect(
              horizontalRadius: 8,
              verticalRadius: 8,
              child:
                  pw.Image(coverImage, height: 190, fit: pw.BoxFit.cover),
            ),
            pw.SizedBox(height: 20),
          ],
          pw.Text(
            trek.title,
            style: pw.TextStyle(font: f.bold, fontSize: 30, color: _green),
          ),
          pw.SizedBox(height: 6),
          if (trek.region.isNotEmpty || trek.country.isNotEmpty)
            pw.Text(
              [trek.region, trek.country]
                  .where((s) => s.isNotEmpty)
                  .join('  \u2022  '),
              style:
                  pw.TextStyle(font: f.regular, fontSize: 14, color: _grey),
            ),
          pw.SizedBox(height: 4),
          pw.Text(
            trek.startDate.toDisplayDate() +
                (trek.endDate != null
                    ? '  \u2192  ${trek.endDate!.toDisplayDate()}'
                    : ''),
            style:
                pw.TextStyle(font: f.regular, fontSize: 13, color: _grey),
          ),
          pw.SizedBox(height: 10),
          pw.Row(children: [
            _badge(trek.difficulty.label, _green, f),
            pw.SizedBox(width: 8),
            _badge(trek.status.label, _grey, f),
          ]),
          pw.SizedBox(height: 24),
          pw.Container(
            padding:
                const pw.EdgeInsets.symmetric(vertical: 16, horizontal: 8),
            decoration: pw.BoxDecoration(
              color: _lightGrey,
              borderRadius: pw.BorderRadius.circular(10),
              border: pw.Border.all(color: _greenLight, width: 1),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
              children: [
                _statItem('Journees', '${trek.entryCount}', f),
                _statDivider(),
                _statItem('Distance', trek.totalDistance.toKm(), f),
                _statDivider(),
                _statItem('D+', trek.dPlusCumul.toMeter(), f),
                _statDivider(),
                _statItem('D-', trek.dMinusCumul.toMeter(), f),
                _statDivider(),
                _statItem('Cout total', trek.totalCost.toEuro(), f),
              ],
            ),
          ),
          pw.Spacer(),
          pw.Divider(color: _greyLight, thickness: 0.5),
          pw.SizedBox(height: 4),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text('TRIPTREK \u2014 Carnet de Trek Numerique',
                  style: pw.TextStyle(
                      font: f.italic, fontSize: 8, color: _greyLight)),
              pw.Text('triptrek.app',
                  style: pw.TextStyle(
                      font: f.bold, fontSize: 8, color: _greenAccent)),
            ],
          ),
        ],
      ),
    );
  }

  // ─── Page d'une étape ───────────────────────────────────────────────────────

  Future<pw.Page> _entryPage(
      EntryModel entry, int dayNum, int totalDays, _Fonts f) async {
    final photos = <pw.ImageProvider>[];
    for (final photo in entry.photos.take(3)) {
      final file = File(photo.imagePath);
      if (await file.exists()) {
        photos.add(pw.MemoryImage(await file.readAsBytes()));
      }
    }

    return pw.Page(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(32),
      build: (_) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          _pageHeader(entry.date.toDisplayDate(), f),
          pw.SizedBox(height: 10),
          pw.Container(
            padding:
                const pw.EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: pw.BoxDecoration(
              color: _green,
              borderRadius: pw.BorderRadius.circular(8),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(
                  'JOUR $dayNum / $totalDays',
                  style: pw.TextStyle(
                      font: f.bold,
                      color: PdfColors.white,
                      fontSize: 12,
                      letterSpacing: 1),
                ),
                pw.Text(
                  entry.date.toDisplayDate(),
                  style: pw.TextStyle(
                      font: f.regular, color: _greenLight, fontSize: 11),
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 10),
          if (entry.startLocation.isNotEmpty ||
              entry.endLocation.isNotEmpty)
            pw.Text(
              [entry.startLocation, entry.endLocation]
                  .where((s) => s.isNotEmpty)
                  .join('  \u2192  '),
              style: pw.TextStyle(font: f.bold, fontSize: 17),
            ),
          pw.SizedBox(height: 10),
          // Métriques
          pw.Container(
            padding: const pw.EdgeInsets.symmetric(vertical: 12, horizontal: 8),
            decoration: pw.BoxDecoration(
              color: _lightGrey,
              borderRadius: pw.BorderRadius.circular(6),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
              children: [
                _statItem('Distance', entry.distance.toKm(), f),
                _statDivider(),
                _statItem('D+', entry.dPlus.toMeter(), f),
                _statDivider(),
                _statItem('D-', entry.dMinus.toMeter(), f),
                _statDivider(),
                _statItem('Alt. min', entry.altMin.toMeter(), f),
                _statDivider(),
                _statItem('Alt. max', entry.altMax.toMeter(), f),
                _statDivider(),
                _statItem('Cout', entry.dailyCost.toEuro(), f),
              ],
            ),
          ),
          pw.SizedBox(height: 10),
          if (entry.weather.isNotEmpty)
            _detailRow('Meteo', entry.weather, f),
          if (entry.villages.isNotEmpty)
            _detailRow('Villages', entry.villages, f),
          _detailRow(
            'Hebergement',
            [
              entry.accommodationType.label,
              if (entry.accommodationName != null) entry.accommodationName!,
              if (entry.accommodationPrice != null)
                '(${entry.accommodationPrice!.toEuro()})',
            ].join('  \u2014  '),
            f,
          ),
          if (entry.hasWater && entry.waterDesc != null)
            _detailRow('Eau', entry.waterDesc!, f),
          if (entry.hasResupply && entry.resupplyDesc != null)
            _detailRow('Ravitaillement', entry.resupplyDesc!, f),
          if (entry.notes.isNotEmpty) ...[
            pw.SizedBox(height: 8),
            pw.Container(
              padding: const pw.EdgeInsets.all(10),
              decoration: pw.BoxDecoration(
                border:
                    pw.Border(left: pw.BorderSide(color: _green, width: 3)),
                color: _lightGrey,
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text('Notes',
                      style: pw.TextStyle(
                          font: f.bold, fontSize: 9, color: _green)),
                  pw.SizedBox(height: 4),
                  pw.Text(entry.notes,
                      style: pw.TextStyle(font: f.regular, fontSize: 10)),
                ],
              ),
            ),
          ],
          // Tracé GPX
          if (entry.gpxContent != null &&
              entry.gpxContent!.isNotEmpty) ...[
            pw.SizedBox(height: 10),
            _gpxMap(entry.gpxContent!, f),
          ],
          // Photos
          if (photos.isNotEmpty) ...[
            pw.SizedBox(height: 10),
            pw.Row(
              children: photos
                  .map((img) => pw.Expanded(
                        child: pw.Padding(
                          padding: const pw.EdgeInsets.symmetric(horizontal: 3),
                          child: pw.ClipRRect(
                            horizontalRadius: 4,
                            verticalRadius: 4,
                            child: pw.Image(img,
                                height: 100, fit: pw.BoxFit.cover),
                          ),
                        ),
                      ))
                  .toList(),
            ),
          ],
          pw.Spacer(),
          pw.Divider(color: _greyLight, thickness: 0.5),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text('TRIPTREK',
                  style: pw.TextStyle(
                      font: f.bold, fontSize: 8, color: _greenAccent)),
              pw.Text('Jour $dayNum / $totalDays',
                  style: pw.TextStyle(
                      font: f.regular, fontSize: 8, color: _grey)),
            ],
          ),
        ],
      ),
    );
  }

  // ─── Page équipement ────────────────────────────────────────────────────────

  pw.Page _packPage(List<PackItemModel> items, _Fonts f) {
    final totalWeight =
        items.fold<int>(0, (sum, i) => sum + i.totalWeight);

    return pw.Page(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(32),
      build: (_) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          _pageHeader('Equipement', f),
          pw.SizedBox(height: 10),
          pw.Container(
            padding:
                const pw.EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: pw.BoxDecoration(
              color: _green,
              borderRadius: pw.BorderRadius.circular(8),
            ),
            child: pw.Text(
              'LISTE DU SAC',
              style: pw.TextStyle(
                  font: f.bold,
                  color: PdfColors.white,
                  fontSize: 13,
                  letterSpacing: 1),
            ),
          ),
          pw.SizedBox(height: 12),
          pw.Container(
            padding:
                const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            color: _lightGrey,
            child: pw.Row(
              children: [
                pw.Expanded(
                  child: pw.Text('Article',
                      style: pw.TextStyle(
                          font: f.bold, fontSize: 9, color: _grey)),
                ),
                pw.SizedBox(
                  width: 80,
                  child: pw.Text('Marque',
                      style: pw.TextStyle(
                          font: f.bold, fontSize: 9, color: _grey)),
                ),
                pw.SizedBox(
                  width: 30,
                  child: pw.Text('Qte',
                      textAlign: pw.TextAlign.center,
                      style: pw.TextStyle(
                          font: f.bold, fontSize: 9, color: _grey)),
                ),
                pw.SizedBox(
                  width: 60,
                  child: pw.Text('Poids',
                      textAlign: pw.TextAlign.right,
                      style: pw.TextStyle(
                          font: f.bold, fontSize: 9, color: _grey)),
                ),
              ],
            ),
          ),
          pw.Divider(color: _greyLight, thickness: 0.5),
          ...items.asMap().entries.map((e) {
            final item = e.value;
            final isEven = e.key.isEven;
            return pw.Container(
              color: isEven ? PdfColors.white : _lightGrey,
              padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 5),
              child: pw.Row(
                children: [
                  pw.Expanded(
                    child: pw.Text(item.gearItem?.name ?? '\u2014',
                        style: pw.TextStyle(font: f.regular, fontSize: 10)),
                  ),
                  pw.SizedBox(
                    width: 80,
                    child: pw.Text(item.gearItem?.brand ?? '',
                        style: pw.TextStyle(
                            font: f.regular, fontSize: 9, color: _grey),
                        overflow: pw.TextOverflow.clip),
                  ),
                  pw.SizedBox(
                    width: 30,
                    child: pw.Text('x${item.quantity}',
                        textAlign: pw.TextAlign.center,
                        style: pw.TextStyle(
                            font: f.regular, fontSize: 10, color: _grey)),
                  ),
                  pw.SizedBox(
                    width: 60,
                    child: pw.Text(item.totalWeight.toKg(),
                        textAlign: pw.TextAlign.right,
                        style:
                            pw.TextStyle(font: f.regular, fontSize: 10)),
                  ),
                ],
              ),
            );
          }),
          pw.SizedBox(height: 10),
          pw.Container(
            padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 10),
            decoration: pw.BoxDecoration(
              color: _green,
              borderRadius: pw.BorderRadius.circular(6),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text('POIDS TOTAL DU SAC',
                    style: pw.TextStyle(
                        font: f.bold, color: PdfColors.white, fontSize: 11)),
                pw.Text(totalWeight.toKg(),
                    style: pw.TextStyle(
                        font: f.bold, color: _greenLight, fontSize: 14)),
              ],
            ),
          ),
          pw.Spacer(),
          pw.Divider(color: _greyLight, thickness: 0.5),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text('TRIPTREK',
                  style: pw.TextStyle(
                      font: f.bold, fontSize: 8, color: _greenAccent)),
              pw.Text(DateTime.now().toDisplayDate(),
                  style: pw.TextStyle(
                      font: f.regular, fontSize: 8, color: _grey)),
            ],
          ),
        ],
      ),
    );
  }

  // ─── Tracé GPX ──────────────────────────────────────────────────────────────

  pw.Widget _gpxMap(String gpxContent, _Fonts f) {
    // Extraction des points depuis le GPX
    List<({double lat, double lon})> points = [];
    try {
      final gpxData = GpxReader().fromString(gpxContent);
      points = gpxData.trks
          .expand((t) => t.trksegs.expand((s) => s.trkpts))
          .where((p) => p.lat != null && p.lon != null)
          .map((p) => (lat: p.lat!, lon: p.lon!))
          .toList();
    } catch (_) {
      return pw.SizedBox.shrink();
    }

    if (points.length < 2) return pw.SizedBox.shrink();

    // Limitation du nombre de points pour les performances PDF
    if (points.length > 600) {
      final step = (points.length / 600).ceil();
      final sampled = [for (int i = 0; i < points.length; i += step) points[i]];
      if (sampled.last != points.last) sampled.add(points.last);
      points = sampled;
    }

    final minLat = points.map((p) => p.lat).reduce(min);
    final maxLat = points.map((p) => p.lat).reduce(max);
    final minLon = points.map((p) => p.lon).reduce(min);
    final maxLon = points.map((p) => p.lon).reduce(max);
    final latRange = maxLat - minLat;
    final lonRange = maxLon - minLon;

    const mapH = 120.0;
    const pad = 16.0;

    // Snapshot des variables pour le closure du painter
    final pts = points;

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Row(
          children: [
            pw.Container(width: 2, height: 12, color: _green),
            pw.SizedBox(width: 6),
            pw.Text('Trace GPS',
                style:
                    pw.TextStyle(font: f.bold, fontSize: 9, color: _green)),
            pw.SizedBox(width: 12),
            // Légende départ / arrivée
            _legendeDot(_green, f, 'Depart'),
            pw.SizedBox(width: 10),
            _legendeDot(_greenDark, f, 'Arrivee'),
          ],
        ),
        pw.SizedBox(height: 4),
        pw.LayoutBuilder(
          builder: (context, constraints) {
            final mapW = constraints?.maxWidth ?? 500.0;

            double toX(double lon) {
              if (lonRange < 1e-10) return mapW / 2;
              return pad + (lon - minLon) / lonRange * (mapW - 2 * pad);
            }

            double toY(double lat) {
              // PDF y=0 en bas — lat croissante = nord = haut
              if (latRange < 1e-10) return mapH / 2;
              return pad + (lat - minLat) / latRange * (mapH - 2 * pad);
            }

            return pw.Container(
              width: mapW,
              height: mapH,
              decoration: pw.BoxDecoration(
                borderRadius: pw.BorderRadius.circular(6),
                border: pw.Border.all(color: _greenLight, width: 1),
              ),
              child: pw.ClipRRect(
                horizontalRadius: 6,
                verticalRadius: 6,
                child: pw.CustomPaint(
                  size: PdfPoint(mapW, mapH),
                  painter: (canvas, size) {
                    // Fond
                    canvas
                      ..setFillColor(_lightGrey)
                      ..drawRect(0, 0, size.x, size.y)
                      ..fillPath();

                    // Grille légère
                    canvas
                      ..setStrokeColor(_greyLight)
                      ..setLineWidth(0.3);
                    for (int i = 1; i < 4; i++) {
                      final gx = size.x * i / 4;
                      canvas
                        ..moveTo(gx, 0)
                        ..lineTo(gx, size.y)
                        ..strokePath();
                    }
                    for (int i = 1; i < 3; i++) {
                      final gy = size.y * i / 3;
                      canvas
                        ..moveTo(0, gy)
                        ..lineTo(size.x, gy)
                        ..strokePath();
                    }

                    // Ombre portée du tracé
                    canvas
                      ..setStrokeColor(_greenLight)
                      ..setLineWidth(4.0);
                    bool first = true;
                    for (final pt in pts) {
                      final x = toX(pt.lon);
                      final y = toY(pt.lat);
                      if (first) {
                        canvas.moveTo(x, y);
                        first = false;
                      } else {
                        canvas.lineTo(x, y);
                      }
                    }
                    canvas.strokePath();

                    // Tracé principal
                    canvas
                      ..setStrokeColor(_green)
                      ..setLineWidth(2.0);
                    first = true;
                    for (final pt in pts) {
                      final x = toX(pt.lon);
                      final y = toY(pt.lat);
                      if (first) {
                        canvas.moveTo(x, y);
                        first = false;
                      } else {
                        canvas.lineTo(x, y);
                      }
                    }
                    canvas.strokePath();

                    // Marqueur départ
                    final sx = toX(pts.first.lon);
                    final sy = toY(pts.first.lat);
                    canvas
                      ..setFillColor(PdfColors.white)
                      ..drawEllipse(sx, sy, 6, 6)
                      ..fillPath()
                      ..setFillColor(_green)
                      ..drawEllipse(sx, sy, 3.5, 3.5)
                      ..fillPath();

                    // Marqueur arrivée
                    final ex = toX(pts.last.lon);
                    final ey = toY(pts.last.lat);
                    canvas
                      ..setFillColor(PdfColors.white)
                      ..drawEllipse(ex, ey, 6, 6)
                      ..fillPath()
                      ..setFillColor(_greenDark)
                      ..drawEllipse(ex, ey, 3.5, 3.5)
                      ..fillPath();
                  },
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  pw.Widget _legendeDot(PdfColor color, _Fonts f, String label) => pw.Row(
        children: [
          pw.Container(
            width: 8,
            height: 8,
            decoration: pw.BoxDecoration(
              color: color,
              shape: pw.BoxShape.circle,
            ),
          ),
          pw.SizedBox(width: 4),
          pw.Text(label,
              style: pw.TextStyle(font: f.regular, fontSize: 8, color: _grey)),
        ],
      );

  // ─── Widgets helpers ────────────────────────────────────────────────────────

  pw.Widget _badge(String text, PdfColor color, _Fonts f) => pw.Container(
        padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: pw.BoxDecoration(
          color: color,
          borderRadius: pw.BorderRadius.circular(4),
        ),
        child: pw.Text(text,
            style: pw.TextStyle(
                font: f.bold, color: PdfColors.white, fontSize: 10)),
      );

  pw.Widget _statItem(String label, String value, _Fonts f) => pw.Column(
        children: [
          pw.Text(value,
              style: pw.TextStyle(font: f.bold, fontSize: 11)),
          pw.SizedBox(height: 2),
          pw.Text(label,
              style:
                  pw.TextStyle(font: f.regular, fontSize: 8, color: _grey)),
        ],
      );

  pw.Widget _statDivider() =>
      pw.Container(width: 0.5, height: 28, color: _greyLight);

  pw.Widget _detailRow(String label, String value, _Fonts f) => pw.Padding(
        padding: const pw.EdgeInsets.symmetric(vertical: 3),
        child: pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.SizedBox(
              width: 95,
              child: pw.Text(label,
                  style: pw.TextStyle(
                      font: f.regular, fontSize: 10, color: _grey)),
            ),
            pw.Expanded(
              child: pw.Text(value,
                  style: pw.TextStyle(font: f.regular, fontSize: 10)),
            ),
          ],
        ),
      );
}
