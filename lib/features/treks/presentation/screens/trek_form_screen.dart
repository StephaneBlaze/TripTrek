import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:triptrek/core/utils/extensions.dart';
import 'package:triptrek/features/pack/presentation/providers/pack_provider.dart';
import 'package:triptrek/features/treks/data/models/trek_model.dart';
import 'package:triptrek/features/treks/presentation/providers/treks_provider.dart';

class TrekFormScreen extends ConsumerStatefulWidget {
  final String? trekId;
  const TrekFormScreen({super.key, this.trekId});

  @override
  ConsumerState<TrekFormScreen> createState() => _TrekFormScreenState();
}

class _TrekFormScreenState extends ConsumerState<TrekFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleCtrl = TextEditingController();
  final _regionCtrl = TextEditingController();
  final _countryCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _durationCtrl = TextEditingController(text: '1');

  DateTime _startDate = DateTime.now();
  DateTime? _endDate;
  DifficultyLevel _difficulty = DifficultyLevel.moderate;
  String? _coverImagePath;
  bool _loading = false;
  TrekModel? _existing;

  bool get isEdit => widget.trekId != null;

  @override
  void initState() {
    super.initState();
    if (isEdit) _loadExisting();
  }

  Future<void> _loadExisting() async {
    final trek =
        await ref.read(trekRepositoryProvider).getById(widget.trekId!);
    if (trek != null && mounted) {
      setState(() {
        _existing = trek;
        _titleCtrl.text = trek.title;
        _regionCtrl.text = trek.region;
        _countryCtrl.text = trek.country;
        _descCtrl.text = trek.description;
        _durationCtrl.text = trek.estimatedDuration.toString();
        _startDate = trek.startDate;
        _endDate = trek.endDate;
        _difficulty = trek.difficulty;
        _coverImagePath = trek.coverImagePath;
      });
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _regionCtrl.dispose();
    _countryCtrl.dispose();
    _descCtrl.dispose();
    _durationCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    final picker = ImagePicker();
    final file = await picker.pickImage(source: source, imageQuality: 85);
    if (file != null) setState(() => _coverImagePath = file.path);
  }

  Future<void> _pickDate({required bool isStart}) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: isStart ? _startDate : (_endDate ?? _startDate),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() {
        if (isStart) {
          _startDate = picked;
        } else {
          _endDate = picked;
        }
      });
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);

    try {
      final trek = TrekModel(
        id: _existing?.id,
        title: _titleCtrl.text.trim(),
        region: _regionCtrl.text.trim(),
        country: _countryCtrl.text.trim(),
        startDate: _startDate,
        endDate: _endDate,
        estimatedDuration: int.tryParse(_durationCtrl.text) ?? 1,
        difficulty: _difficulty,
        status: _existing?.status ?? TrekStatus.active,
        coverImagePath: _coverImagePath,
        description: _descCtrl.text.trim(),
        completedAt: _existing?.completedAt,
      );

      if (isEdit) {
        await ref.read(treksProvider.notifier).update(trek);
      } else {
        await ref.read(treksProvider.notifier).create(trek);
        await _offerOptimizedPackImport(trek.id);
      }

      if (mounted) context.pop();
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _offerOptimizedPackImport(String newTrekId) async {
    final packRepo = ref.read(packRepositoryProvider);
    final lastTrekId = await packRepo.getLastCompletedTrekIdWithOptimizedItems();
    if (lastTrekId == null || !mounted) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Importer le sac optimisé ?'),
        content: const Text(
            'Le dernier trek terminé contient des équipements marqués "à garder". '
            'Voulez-vous les importer dans ce nouveau trek ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Non'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Importer'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await packRepo.copyOptimizedPack(lastTrekId, newTrekId);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEdit ? 'Modifier le trek' : 'Nouveau trek'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Cover image
            GestureDetector(
              onTap: () => _showImageSourceDialog(),
              child: Container(
                height: 180,
                decoration: BoxDecoration(
                  color: cs.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: cs.outline.withValues(alpha: 0.3)),
                ),
                clipBehavior: Clip.antiAlias,
                child: _coverImagePath != null
                    ? Stack(
                        fit: StackFit.expand,
                        children: [
                          Image.file(File(_coverImagePath!),
                              fit: BoxFit.cover),
                          Positioned(
                            bottom: 8,
                            right: 8,
                            child: CircleAvatar(
                              backgroundColor: cs.surface.withValues(alpha: 0.8),
                              child: Icon(Icons.edit, color: cs.primary),
                            ),
                          ),
                        ],
                      )
                    : Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.add_photo_alternate_rounded,
                              size: 40,
                              color: cs.onSurface.withValues(alpha: 0.4)),
                          const SizedBox(height: 8),
                          Text('Ajouter une photo de couverture',
                              style: TextStyle(
                                  color: cs.onSurface.withValues(alpha: 0.5))),
                        ],
                      ),
              ),
            ),
            const SizedBox(height: 20),

            TextFormField(
              controller: _titleCtrl,
              decoration: const InputDecoration(
                labelText: 'Titre du trek *',
                prefixIcon: Icon(Icons.landscape_rounded),
              ),
              validator: (v) =>
                  v == null || v.trim().isEmpty ? 'Champ requis' : null,
              textCapitalization: TextCapitalization.sentences,
            ),
            const SizedBox(height: 12),

            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _regionCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Région',
                      prefixIcon: Icon(Icons.place_rounded),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _countryCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Pays',
                      prefixIcon: Icon(Icons.flag_rounded),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Dates
            Row(
              children: [
                Expanded(
                  child: _DateField(
                    label: 'Date de début',
                    date: _startDate,
                    onTap: () => _pickDate(isStart: true),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _DateField(
                    label: 'Date de fin',
                    date: _endDate,
                    onTap: () => _pickDate(isStart: false),
                    onClear: _endDate != null
                        ? () => setState(() => _endDate = null)
                        : null,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            TextFormField(
              controller: _durationCtrl,
              decoration: const InputDecoration(
                labelText: 'Durée estimée (jours)',
                prefixIcon: Icon(Icons.today_rounded),
              ),
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 12),

            // Difficulté
            Text('Niveau de difficulté',
                style: Theme.of(context).textTheme.labelMedium),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: DifficultyLevel.values.map((d) {
                final selected = _difficulty == d;
                return FilterChip(
                  label: Text(d.label),
                  selected: selected,
                  onSelected: (_) => setState(() => _difficulty = d),
                );
              }).toList(),
            ),
            const SizedBox(height: 12),

            TextFormField(
              controller: _descCtrl,
              decoration: const InputDecoration(
                labelText: 'Description',
                prefixIcon: Icon(Icons.notes_rounded),
                alignLabelWithHint: true,
              ),
              maxLines: 4,
              textCapitalization: TextCapitalization.sentences,
            ),
            const SizedBox(height: 32),

            FilledButton(
              onPressed: _loading ? null : _submit,
              child: _loading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : Text(isEdit ? 'Enregistrer' : 'Créer le trek'),
            ),
          ],
        ),
      ),
    );
  }

  void _showImageSourceDialog() {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_rounded),
              title: const Text('Galerie photo'),
              onTap: () {
                Navigator.pop(ctx);
                _pickImage(ImageSource.gallery);
              },
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt_rounded),
              title: const Text('Appareil photo'),
              onTap: () {
                Navigator.pop(ctx);
                _pickImage(ImageSource.camera);
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _DateField extends StatelessWidget {
  final String label;
  final DateTime? date;
  final VoidCallback onTap;
  final VoidCallback? onClear;

  const _DateField({
    required this.label,
    required this.date,
    required this.onTap,
    this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: const Icon(Icons.calendar_today_rounded),
          suffixIcon: onClear != null
              ? IconButton(
                  icon: const Icon(Icons.clear, size: 16),
                  onPressed: onClear,
                )
              : null,
        ),
        child: Text(
          date?.toDisplayDate() ?? '—',
          style: TextStyle(
              color: date != null
                  ? cs.onSurface
                  : cs.onSurface.withValues(alpha: 0.4)),
        ),
      ),
    );
  }
}
