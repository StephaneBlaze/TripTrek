import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:gpx/gpx.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:uuid/uuid.dart';
import 'package:triptrek/core/utils/extensions.dart';
import 'package:triptrek/core/widgets/gpx_map_widget.dart';
import 'package:triptrek/features/entries/data/models/entry_model.dart';
import 'package:triptrek/features/entries/presentation/providers/entries_provider.dart';

class EntryFormScreen extends ConsumerStatefulWidget {
  final String trekId;
  final String? entryId;
  const EntryFormScreen({super.key, required this.trekId, this.entryId});

  @override
  ConsumerState<EntryFormScreen> createState() => _EntryFormScreenState();
}

class _EntryFormScreenState extends ConsumerState<EntryFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _startLocCtrl = TextEditingController();
  final _endLocCtrl = TextEditingController();
  final _distanceCtrl = TextEditingController(text: '0');
  final _costCtrl = TextEditingController(text: '0');
  final _weatherCtrl = TextEditingController();
  final _villagesCtrl = TextEditingController();
  final _waterDescCtrl = TextEditingController();
  final _resupplyDescCtrl = TextEditingController();
  final _accNameCtrl = TextEditingController();
  final _accPriceCtrl = TextEditingController();
  final _accDescCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  DateTime _date = DateTime.now();
  bool _hasWater = false;
  bool _hasResupply = false;
  AccommodationType _accType = AccommodationType.bivouac;
  List<EntryPhoto> _photos = [];
  String? _gpxContent;
  double _dPlus = 0, _dMinus = 0, _altMin = 0, _altMax = 0;
  bool _loading = false;
  EntryModel? _existing;

  bool get isEdit => widget.entryId != null;

  @override
  void initState() {
    super.initState();
    if (isEdit) _loadExisting();
  }

  Future<void> _loadExisting() async {
    final entry =
        await ref.read(entryRepositoryProvider).getById(widget.entryId!);
    if (entry != null && mounted) {
      setState(() {
        _existing = entry;
        _date = entry.date;
        _startLocCtrl.text = entry.startLocation;
        _endLocCtrl.text = entry.endLocation;
        _distanceCtrl.text = entry.distance.toString();
        _costCtrl.text = entry.dailyCost.toString();
        _weatherCtrl.text = entry.weather;
        _villagesCtrl.text = entry.villages;
        _hasWater = entry.hasWater;
        _waterDescCtrl.text = entry.waterDesc ?? '';
        _hasResupply = entry.hasResupply;
        _resupplyDescCtrl.text = entry.resupplyDesc ?? '';
        _accType = entry.accommodationType;
        _accNameCtrl.text = entry.accommodationName ?? '';
        _accPriceCtrl.text = entry.accommodationPrice?.toString() ?? '';
        _accDescCtrl.text = entry.accommodationDesc ?? '';
        _notesCtrl.text = entry.notes;
        _photos = List.from(entry.photos);
        _gpxContent = entry.gpxContent;
        _dPlus = entry.dPlus;
        _dMinus = entry.dMinus;
        _altMin = entry.altMin;
        _altMax = entry.altMax;
      });
    }
  }

  @override
  void dispose() {
    for (final c in [
      _startLocCtrl, _endLocCtrl, _distanceCtrl, _costCtrl, _weatherCtrl,
      _villagesCtrl, _waterDescCtrl, _resupplyDescCtrl, _accNameCtrl,
      _accPriceCtrl, _accDescCtrl, _notesCtrl,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<String?> _reverseGeocode(double lat, double lon) async {
    try {
      final uri = Uri.parse(
        'https://nominatim.openstreetmap.org/reverse?lat=$lat&lon=$lon&format=json&zoom=14',
      );
      final response = await http.get(uri, headers: {
        'User-Agent': 'TripTrek/1.0',
        'Accept-Language': 'fr',
      }).timeout(const Duration(seconds: 5));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final address = data['address'] as Map<String, dynamic>?;
        if (address != null) {
          return address['village'] as String? ??
              address['town'] as String? ??
              address['city'] as String? ??
              address['hamlet'] as String? ??
              address['municipality'] as String?;
        }
      }
    } catch (_) {}
    return null;
  }

  Future<void> _importGpx() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.any,
      allowedExtensions: null,
    );
    if (result == null || result.files.isEmpty) return;
    final path = result.files.first.path;
    if (path == null) return;

    try {
      final content = await File(path).readAsString();
      final gpx = GpxReader().fromString(content);

      double dPlus = 0, dMinus = 0;
      double? altMin, altMax;
      double totalDist = 0;
      Wpt? prev;

      for (final trk in gpx.trks) {
        for (final seg in trk.trksegs) {
          for (final pt in seg.trkpts) {
            if (pt.ele != null) {
              altMin = altMin == null ? pt.ele! : (pt.ele! < altMin ? pt.ele! : altMin);
              altMax = altMax == null ? pt.ele! : (pt.ele! > altMax ? pt.ele! : altMax);
              if (prev?.ele != null) {
                final diff = pt.ele! - prev!.ele!;
                if (diff > 0) {
                  dPlus += diff;
                } else {
                  dMinus += diff.abs();
                }
              }
            }
            if (prev != null && prev.lat != null && pt.lat != null) {
              totalDist += _haversine(
                  prev.lat!, prev.lon!, pt.lat!, pt.lon!);
            }
            prev = pt;
          }
        }
      }

      // Récupérer premier et dernier point pour reverse geocoding
      Wpt? firstPt, lastPt;
      for (final trk in gpx.trks) {
        for (final seg in trk.trksegs) {
          for (final pt in seg.trkpts) {
            firstPt ??= pt;
            lastPt = pt;
          }
        }
      }

      setState(() {
        _gpxContent = content;
        _dPlus = dPlus;
        _dMinus = dMinus;
        _altMin = altMin ?? 0;
        _altMax = altMax ?? 0;
        _distanceCtrl.text = (totalDist / 1000).toStringAsFixed(1);
      });

      // Reverse geocoding en parallèle (non bloquant)
      if (firstPt?.lat != null && lastPt?.lat != null) {
        final results = await Future.wait([
          _reverseGeocode(firstPt!.lat!, firstPt.lon!),
          _reverseGeocode(lastPt!.lat!, lastPt.lon!),
        ]);
        if (mounted) {
          if (results[0] != null && _startLocCtrl.text.isEmpty) {
            _startLocCtrl.text = results[0]!;
          }
          if (results[1] != null && _endLocCtrl.text.isEmpty) {
            _endLocCtrl.text = results[1]!;
          }
        }
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
                'GPX importé : ${(totalDist / 1000).toStringAsFixed(1)} km, D+ ${dPlus.toStringAsFixed(0)} m'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur GPX: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  double _haversine(double lat1, double lon1, double lat2, double lon2) {
    const r = 6371000.0;
    final phi1 = lat1 * math.pi / 180;
    final phi2 = lat2 * math.pi / 180;
    final dphi = (lat2 - lat1) * math.pi / 180;
    final dlam = (lon2 - lon1) * math.pi / 180;
    final a = math.pow(math.sin(dphi / 2), 2) +
        math.cos(phi1) * math.cos(phi2) * math.pow(math.sin(dlam / 2), 2);
    return r * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
  }

  // ID d'entrée pré-généré pour les nouvelles entrées (photos en ont besoin)
  String? _preGeneratedId;

  String get _entryId => _existing?.id ?? (_preGeneratedId ??= const Uuid().v4());

  Future<void> _addPhoto(ImageSource source) async {
    final picker = ImagePicker();
    final file = await picker.pickImage(source: source, imageQuality: 85);
    if (file != null) {
      setState(() {
        _photos.add(EntryPhoto(
          entryId: _entryId,
          imagePath: file.path,
        ));
      });
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);

    try {
      final entry = EntryModel(
        id: _entryId,
        trekId: widget.trekId,
        date: _date,
        startLocation: _startLocCtrl.text.trim(),
        endLocation: _endLocCtrl.text.trim(),
        distance: double.tryParse(_distanceCtrl.text) ?? 0,
        dailyCost: double.tryParse(_costCtrl.text) ?? 0,
        weather: _weatherCtrl.text.trim(),
        villages: _villagesCtrl.text.trim(),
        hasWater: _hasWater,
        waterDesc: _waterDescCtrl.text.trim().isEmpty
            ? null
            : _waterDescCtrl.text.trim(),
        hasResupply: _hasResupply,
        resupplyDesc: _resupplyDescCtrl.text.trim().isEmpty
            ? null
            : _resupplyDescCtrl.text.trim(),
        accommodationType: _accType,
        accommodationName: _accNameCtrl.text.trim().isEmpty
            ? null
            : _accNameCtrl.text.trim(),
        accommodationPrice: double.tryParse(_accPriceCtrl.text),
        accommodationDesc: _accDescCtrl.text.trim().isEmpty
            ? null
            : _accDescCtrl.text.trim(),
        notes: _notesCtrl.text.trim(),
        dPlus: _dPlus,
        dMinus: _dMinus,
        altMin: _altMin,
        altMax: _altMax,
        gpxContent: _gpxContent,
        photos: _photos,
      );

      if (isEdit) {
        await ref.read(entriesProvider(widget.trekId).notifier).update(entry);
      } else {
        await ref.read(entriesProvider(widget.trekId).notifier).create(entry);
      }

      if (mounted) context.pop();
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(isEdit ? 'Modifier la journée' : 'Nouvelle journée'),
        actions: [
          TextButton(
            onPressed: _loading ? null : _submit,
            child: const Text('Enregistrer'),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Date
            _DatePicker(
              date: _date,
              onTap: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: _date,
                  firstDate: DateTime(2000),
                  lastDate: DateTime(2100),
                );
                if (picked != null) setState(() => _date = picked);
              },
            ),
            const SizedBox(height: 12),

            _sectionHeader(context, 'Itinéraire', Icons.route_rounded),
            TextFormField(
              controller: _startLocCtrl,
              decoration: const InputDecoration(
                  labelText: 'Lieu de départ',
                  prefixIcon: Icon(Icons.trip_origin_rounded)),
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _endLocCtrl,
              decoration: const InputDecoration(
                  labelText: 'Lieu d\'arrivée',
                  prefixIcon: Icon(Icons.place_rounded)),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _distanceCtrl,
                    decoration: const InputDecoration(
                        labelText: 'Distance (km)',
                        prefixIcon: Icon(Icons.straighten_rounded)),
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _costCtrl,
                    decoration: const InputDecoration(
                        labelText: 'Coût du jour (€)',
                        prefixIcon: Icon(Icons.euro_rounded)),
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // GPX
            _sectionHeader(context, 'Trace GPX', Icons.map_rounded),
            OutlinedButton.icon(
              onPressed: _importGpx,
              icon: const Icon(Icons.upload_file_rounded),
              label: Text(_gpxContent != null
                  ? 'GPX importé ✓ — réimporter'
                  : 'Importer un fichier GPX'),
            ),
            if (_gpxContent != null) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  _infoChip('D+ ${_dPlus.toMeter()}'),
                  _infoChip('D- ${_dMinus.toMeter()}'),
                  _infoChip('Min ${_altMin.toMeter()}'),
                  _infoChip('Max ${_altMax.toMeter()}'),
                ],
              ),
              const SizedBox(height: 8),
              GpxMapWidget(
                gpxContents: [_gpxContent!],
                height: 180,
                interactive: false,
              ),
            ],
            const SizedBox(height: 16),

            // Conditions
            _sectionHeader(context, 'Conditions', Icons.thermostat_rounded),
            TextFormField(
              controller: _weatherCtrl,
              decoration: const InputDecoration(
                  labelText: 'Météo', prefixIcon: Icon(Icons.wb_cloudy_rounded)),
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _villagesCtrl,
              decoration: const InputDecoration(
                  labelText: 'Villages traversés',
                  prefixIcon: Icon(Icons.location_city_rounded)),
            ),
            const SizedBox(height: 12),
            SwitchListTile(
              title: const Text('Points d\'eau'),
              value: _hasWater,
              onChanged: (v) => setState(() => _hasWater = v),
            ),
            if (_hasWater)
              TextFormField(
                controller: _waterDescCtrl,
                decoration:
                    const InputDecoration(labelText: 'Description point d\'eau'),
              ),
            SwitchListTile(
              title: const Text('Ravitaillement'),
              value: _hasResupply,
              onChanged: (v) => setState(() => _hasResupply = v),
            ),
            if (_hasResupply)
              TextFormField(
                controller: _resupplyDescCtrl,
                decoration: const InputDecoration(
                    labelText: 'Description ravitaillement'),
              ),
            const SizedBox(height: 16),

            // Hébergement
            _sectionHeader(context, 'Hébergement', Icons.hotel_rounded),
            SegmentedButton<AccommodationType>(
              segments: AccommodationType.values
                  .map((t) => ButtonSegment(value: t, label: Text(t.label)))
                  .toList(),
              selected: {_accType},
              onSelectionChanged: (s) =>
                  setState(() => _accType = s.first),
            ),
            const SizedBox(height: 8),
            if (_accType != AccommodationType.bivouac) ...[
              TextFormField(
                controller: _accNameCtrl,
                decoration: InputDecoration(
                    labelText: _accType == AccommodationType.refuge
                        ? 'Nom du refuge'
                        : 'Nom du camping'),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _accPriceCtrl,
                decoration: const InputDecoration(labelText: 'Prix (€)'),
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
              ),
            ] else ...[
              TextFormField(
                controller: _accDescCtrl,
                decoration:
                    const InputDecoration(labelText: 'Description du bivouac'),
                maxLines: 2,
              ),
            ],
            const SizedBox(height: 16),

            // Notes
            _sectionHeader(context, 'Notes', Icons.notes_rounded),
            TextFormField(
              controller: _notesCtrl,
              decoration: const InputDecoration(
                  labelText: 'Notes libres', alignLabelWithHint: true),
              maxLines: 5,
              textCapitalization: TextCapitalization.sentences,
            ),
            const SizedBox(height: 16),

            // Photos
            _sectionHeader(context, 'Photos', Icons.photo_library_rounded),
            Row(
              children: [
                OutlinedButton.icon(
                  onPressed: () => _addPhoto(ImageSource.gallery),
                  icon: const Icon(Icons.photo_library_rounded),
                  label: const Text('Galerie'),
                ),
                const SizedBox(width: 12),
                OutlinedButton.icon(
                  onPressed: () => _addPhoto(ImageSource.camera),
                  icon: const Icon(Icons.camera_alt_rounded),
                  label: const Text('Photo'),
                ),
              ],
            ),
            if (_photos.isNotEmpty) ...[
              const SizedBox(height: 8),
              SizedBox(
                height: 100,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _photos.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (_, i) => Stack(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.file(
                          File(_photos[i].imagePath),
                          width: 100,
                          height: 100,
                          fit: BoxFit.cover,
                        ),
                      ),
                      Positioned(
                        top: 2,
                        right: 2,
                        child: GestureDetector(
                          onTap: () =>
                              setState(() => _photos.removeAt(i)),
                          child: const CircleAvatar(
                            radius: 10,
                            backgroundColor: Colors.red,
                            child: Icon(Icons.close, size: 12, color: Colors.white),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 32),

            FilledButton(
              onPressed: _loading ? null : _submit,
              child: _loading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : Text(isEdit ? 'Enregistrer' : 'Créer la journée'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionHeader(BuildContext context, String title, IconData icon) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(icon, size: 16, color: cs.primary),
          const SizedBox(width: 8),
          Text(title,
              style: Theme.of(context)
                  .textTheme
                  .titleSmall
                  ?.copyWith(fontWeight: FontWeight.bold, color: cs.primary)),
        ],
      ),
    );
  }

  Widget _infoChip(String text) => Chip(
        label: Text(text, style: const TextStyle(fontSize: 12)),
        visualDensity: VisualDensity.compact,
      );
}

class _DatePicker extends StatelessWidget {
  final DateTime date;
  final VoidCallback onTap;
  const _DatePicker({required this.date, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: InputDecorator(
        decoration: const InputDecoration(
          labelText: 'Date de la journée',
          prefixIcon: Icon(Icons.calendar_today_rounded),
        ),
        child: Text(date.toDisplayDate()),
      ),
    );
  }
}
