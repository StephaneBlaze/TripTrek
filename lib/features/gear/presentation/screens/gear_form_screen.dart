import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:triptrek/features/gear/data/models/gear_item_model.dart';
import 'package:triptrek/features/gear/presentation/providers/gear_provider.dart';

class GearFormScreen extends ConsumerStatefulWidget {
  final String? gearId;
  const GearFormScreen({super.key, this.gearId});

  @override
  ConsumerState<GearFormScreen> createState() => _GearFormScreenState();
}

class _GearFormScreenState extends ConsumerState<GearFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _weightCtrl = TextEditingController(text: '0');
  final _priceCtrl = TextEditingController(text: '0');
  final _brandCtrl = TextEditingController();
  final _modelCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  final _linkCtrl = TextEditingController();
  bool _loading = false;
  GearItemModel? _existing;

  bool get isEdit => widget.gearId != null;

  @override
  void initState() {
    super.initState();
    if (isEdit) _load();
  }

  Future<void> _load() async {
    final item = await ref.read(gearRepositoryProvider).getById(widget.gearId!);
    if (item != null && mounted) {
      setState(() {
        _existing = item;
        _nameCtrl.text = item.name;
        _weightCtrl.text = item.weight.toString();
        _priceCtrl.text = item.price.toString();
        _brandCtrl.text = item.brand;
        _modelCtrl.text = item.modelName;
        _notesCtrl.text = item.notes;
        _linkCtrl.text = item.affiliateLink;
      });
    }
  }

  @override
  void dispose() {
    for (final c in [_nameCtrl, _weightCtrl, _priceCtrl, _brandCtrl,
        _modelCtrl, _notesCtrl, _linkCtrl]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      final item = GearItemModel(
        id: _existing?.id,
        name: _nameCtrl.text.trim(),
        weight: int.tryParse(_weightCtrl.text) ?? 0,
        price: double.tryParse(_priceCtrl.text) ?? 0,
        brand: _brandCtrl.text.trim(),
        modelName: _modelCtrl.text.trim(),
        notes: _notesCtrl.text.trim(),
        affiliateLink: _linkCtrl.text.trim(),
      );
      if (isEdit) {
        await ref.read(gearProvider.notifier).update(item);
      } else {
        await ref.read(gearProvider.notifier).create(item);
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
        title: Text(isEdit ? 'Modifier l\'équipement' : 'Nouvel équipement'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _nameCtrl,
              decoration: const InputDecoration(
                  labelText: 'Nom *',
                  prefixIcon: Icon(Icons.backpack_rounded)),
              validator: (v) =>
                  v == null || v.trim().isEmpty ? 'Champ requis' : null,
              textCapitalization: TextCapitalization.sentences,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _brandCtrl,
                    decoration: const InputDecoration(labelText: 'Marque'),
                    textCapitalization: TextCapitalization.words,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _modelCtrl,
                    decoration: const InputDecoration(labelText: 'Modèle'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _weightCtrl,
                    decoration: const InputDecoration(
                        labelText: 'Poids (g)',
                        prefixIcon: Icon(Icons.scale_rounded)),
                    keyboardType: TextInputType.number,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _priceCtrl,
                    decoration: const InputDecoration(
                        labelText: 'Prix (€)',
                        prefixIcon: Icon(Icons.euro_rounded)),
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _notesCtrl,
              decoration: const InputDecoration(
                  labelText: 'Notes',
                  prefixIcon: Icon(Icons.notes_rounded),
                  alignLabelWithHint: true),
              maxLines: 3,
              textCapitalization: TextCapitalization.sentences,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _linkCtrl,
              decoration: const InputDecoration(
                  labelText: 'Lien affilié (optionnel)',
                  prefixIcon: Icon(Icons.link_rounded)),
              keyboardType: TextInputType.url,
            ),
            const SizedBox(height: 32),
            FilledButton(
              onPressed: _loading ? null : _submit,
              child: _loading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : Text(isEdit ? 'Enregistrer' : 'Ajouter'),
            ),
          ],
        ),
      ),
    );
  }
}
