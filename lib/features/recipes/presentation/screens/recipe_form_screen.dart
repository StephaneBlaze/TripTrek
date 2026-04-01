import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import 'package:triptrek/features/food/presentation/providers/food_provider.dart';
import 'package:triptrek/features/recipes/data/models/recipe_model.dart';
import 'package:triptrek/features/recipes/presentation/providers/recipes_provider.dart';

class RecipeFormScreen extends ConsumerStatefulWidget {
  final String trekId;
  final RecipeModel? existingRecipe;

  const RecipeFormScreen(
      {super.key, required this.trekId, this.existingRecipe});

  @override
  ConsumerState<RecipeFormScreen> createState() => _RecipeFormScreenState();
}

class _RecipeFormScreenState extends ConsumerState<RecipeFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _timeCtrl = TextEditingController(text: '10');
  final _instrCtrl = TextEditingController();
  final List<RecipeIngredient> _ingredients = [];
  bool _loading = false;

  // ID pré-généré pour que les ingrédients aient le bon recipeId avant la sauvegarde
  late final String _recipeId;

  bool get isEdit => widget.existingRecipe != null;

  @override
  void initState() {
    super.initState();
    _recipeId = widget.existingRecipe?.id ?? const Uuid().v4();
    if (isEdit) {
      final r = widget.existingRecipe!;
      _nameCtrl.text = r.name;
      _timeCtrl.text = r.cookingTime.toString();
      _instrCtrl.text = r.instructions;
      _ingredients.addAll(r.ingredients);
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _timeCtrl.dispose();
    _instrCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      final recipe = RecipeModel(
        id: _recipeId,
        trekId: widget.trekId,
        name: _nameCtrl.text.trim(),
        cookingTime: int.tryParse(_timeCtrl.text) ?? 10,
        instructions: _instrCtrl.text.trim(),
        ingredients: _ingredients,
      );
      if (isEdit) {
        await ref.read(recipesProvider(widget.trekId).notifier).update(recipe);
      } else {
        await ref.read(recipesProvider(widget.trekId).notifier).create(recipe);
      }
      if (mounted) Navigator.pop(context);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _addIngredient() {
    final foodAsync = ref.read(foodProvider(widget.trekId));
    final packedFood = foodAsync.value
            ?.where((f) => f.isPacked)
            .toList() ??
        [];

    if (packedFood.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text(
                'Aucun aliment packé. Packez des aliments dans l\'inventaire.')),
      );
      return;
    }

    String? selectedId = packedFood.first.id;
    final qtyCtrl = TextEditingController(text: '1');

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: const Text('Ajouter un ingrédient'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: selectedId,
                decoration:
                    const InputDecoration(labelText: 'Aliment'),
                items: packedFood
                    .map((f) => DropdownMenuItem(
                        value: f.id,
                        child: Text('${f.name} (${f.remainingQuantity} ${f.unit})')))
                    .toList(),
                onChanged: (v) => setS(() => selectedId = v),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: qtyCtrl,
                decoration: const InputDecoration(labelText: 'Quantité'),
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
              ),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Annuler')),
            FilledButton(
              onPressed: () {
                final food =
                    packedFood.firstWhere((f) => f.id == selectedId);
                setState(() {
                  _ingredients.add(RecipeIngredient(
                    recipeId: _recipeId,
                    foodItemId: food.id,
                    foodName: food.name,
                    quantity: double.tryParse(qtyCtrl.text) ?? 1,
                    unit: food.unit,
                  ));
                });
                Navigator.pop(ctx);
              },
              child: const Text('Ajouter'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(isEdit ? 'Modifier la recette' : 'Nouvelle recette',
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            TextFormField(
              controller: _nameCtrl,
              decoration: const InputDecoration(
                  labelText: 'Nom de la recette *'),
              validator: (v) =>
                  v == null || v.trim().isEmpty ? 'Requis' : null,
              textCapitalization: TextCapitalization.sentences,
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _timeCtrl,
              decoration: const InputDecoration(
                  labelText: 'Temps de cuisson (min)',
                  prefixIcon:
                      Icon(Icons.local_fire_department_rounded)),
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _instrCtrl,
              decoration: const InputDecoration(
                  labelText: 'Instructions',
                  alignLabelWithHint: true),
              maxLines: 3,
              textCapitalization: TextCapitalization.sentences,
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Ingrédients (${_ingredients.length})',
                    style: Theme.of(context).textTheme.labelMedium),
                TextButton.icon(
                  onPressed: _addIngredient,
                  icon: const Icon(Icons.add, size: 16),
                  label: const Text('Ajouter'),
                ),
              ],
            ),
            if (_ingredients.isNotEmpty)
              Container(
                constraints: const BoxConstraints(maxHeight: 120),
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: _ingredients.length,
                  itemBuilder: (_, i) {
                    final ing = _ingredients[i];
                    return ListTile(
                      dense: true,
                      title: Text(ing.foodName),
                      subtitle: Text('${ing.quantity} ${ing.unit}'),
                      trailing: IconButton(
                        icon: const Icon(Icons.remove_circle_outline,
                            size: 18),
                        onPressed: () =>
                            setState(() => _ingredients.removeAt(i)),
                      ),
                    );
                  },
                ),
              ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _loading ? null : _submit,
              child: _loading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : Text(isEdit ? 'Enregistrer' : 'Créer'),
            ),
          ],
        ),
      ),
    );
  }
}
