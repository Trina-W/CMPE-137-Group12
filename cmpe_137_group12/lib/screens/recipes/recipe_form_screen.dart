import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/recipe.dart';
import '../../providers/recipe_provider.dart';

class RecipeFormScreen extends StatefulWidget {
  final Recipe? recipe;

  const RecipeFormScreen({super.key, this.recipe});

  @override
  State<RecipeFormScreen> createState() => _RecipeFormScreenState();
}

class _RecipeFormScreenState extends State<RecipeFormScreen> {
  final _formKey = GlobalKey<FormState>();

  // Controllers
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _cookTimeController;
  late final TextEditingController _servingsController;

  late String _difficulty;
  late List<Ingredient> _ingredients;
  late List<String> _steps;

  bool get _isEditing => widget.recipe != null;

  @override
  void initState() {
    super.initState();
    final r = widget.recipe;
    _titleController = TextEditingController(text: r?.title ?? '');
    _descriptionController = TextEditingController(text: r?.description ?? '');
    _cookTimeController = TextEditingController(
        text: r != null ? r.cookTimeMinutes.toString() : '');
    _servingsController =
        TextEditingController(text: r != null ? r.servings.toString() : '1');
    _difficulty = r?.difficulty ?? 'Easy';
    _ingredients = r != null ? List.from(r.ingredients) : [];
    _steps = r != null ? List.from(r.steps) : [];
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _cookTimeController.dispose();
    _servingsController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_ingredients.isEmpty || _steps.isEmpty) {
      _showError('Please add at least one ingredient and one step.');
      return;
    }

    final provider = context.read<RecipeProvider>();
    final now = DateTime.now();

    final recipe = Recipe(
      id: widget.recipe?.id ?? '',
      title: _titleController.text.trim(),
      description: _descriptionController.text.trim(),
      imageUrl: widget.recipe?.imageUrl, // preserve existing if any
      cookTimeMinutes: int.tryParse(_cookTimeController.text) ?? 0,
      servings: int.tryParse(_servingsController.text) ?? 1,
      difficulty: _difficulty,
      ingredients: _ingredients,
      steps: _steps,
      isFavorite: widget.recipe?.isFavorite ?? false,
      collectionIds: widget.recipe?.collectionIds ?? [],
      createdAt: widget.recipe?.createdAt ?? now,
      updatedAt: now,
    );

    final bool success = _isEditing
        ? await provider.updateRecipe(recipe)
        : await provider.addRecipe(recipe);

    if (mounted && success) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final isBusy = context.watch<RecipeProvider>().isLoading;

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Recipe' : 'New Recipe'),
        actions: [
          if (isBusy)
            const Padding(
              padding: EdgeInsets.all(16),
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            )
          else
            TextButton(
              onPressed: _submit,
              child: const Text(
                'Save',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // ── Basic Info ───────────────────────────────────────────
            _SectionHeader(title: 'Basic Info'),
            const SizedBox(height: 12),

            TextFormField(
              controller: _titleController,
              decoration: const InputDecoration(
                labelText: 'Recipe name *',
                border: OutlineInputBorder(),
              ),
              textCapitalization: TextCapitalization.words,
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Required' : null,
            ),
            const SizedBox(height: 16),

            TextFormField(
              controller: _descriptionController,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Description',
                border: OutlineInputBorder(),
              ),
              textCapitalization: TextCapitalization.sentences,
            ),
            const SizedBox(height: 16),

            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _cookTimeController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Cook time',
                      suffixText: 'min',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _servingsController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Servings',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            DropdownButtonFormField<String>(
              value: _difficulty,
              decoration: const InputDecoration(
                labelText: 'Difficulty',
                border: OutlineInputBorder(),
              ),
              items: ['Easy', 'Medium', 'Hard']
                  .map((d) => DropdownMenuItem(value: d, child: Text(d)))
                  .toList(),
              onChanged: (v) => setState(() => _difficulty = v!),
            ),
            const SizedBox(height: 32),

            // ── Ingredients ──────────────────────────────────────────
            _SectionHeader(
              title: 'Ingredients',
              trailing: IconButton(
                icon: const Icon(Icons.add),
                onPressed: () => _showIngredientDialog(),
              ),
            ),
            if (_ingredients.isEmpty)
              _EmptyHint(message: 'No ingredients added.')
            else
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _ingredients.length,
                itemBuilder: (context, index) {
                  final ing = _ingredients[index];
                  final subtitle = [ing.quantity, ing.unit]
                      .where((s) => s.isNotEmpty)
                      .join(' ');
                  return ListTile(
                    leading: CircleAvatar(
                      radius: 14,
                      child: Text('${index + 1}',
                          style: const TextStyle(fontSize: 12)),
                    ),
                    title: Text(ing.name),
                    subtitle: subtitle.isNotEmpty ? Text(subtitle) : null,
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline, color: Colors.red),
                      onPressed: () =>
                          setState(() => _ingredients.removeAt(index)),
                    ),
                  );
                },
              ),
            const SizedBox(height: 32),

            // ── Steps ────────────────────────────────────────────────
            _SectionHeader(
              title: 'Steps',
              trailing: IconButton(
                icon: const Icon(Icons.add),
                onPressed: () => _showStepDialog(),
              ),
            ),
            if (_steps.isEmpty)
              _EmptyHint(message: 'No steps added.')
            else
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _steps.length,
                itemBuilder: (context, index) {
                  return ListTile(
                    leading: CircleAvatar(
                      radius: 14,
                      child: Text('${index + 1}',
                          style: const TextStyle(fontSize: 12)),
                    ),
                    title: Text(_steps[index]),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline, color: Colors.red),
                      onPressed: () => setState(() => _steps.removeAt(index)),
                    ),
                  );
                },
              ),
            const SizedBox(height: 40),

            FilledButton(
              onPressed: isBusy ? null : _submit,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Text(
                  _isEditing ? 'Save Changes' : 'Add Recipe',
                  style: const TextStyle(fontSize: 16),
                ),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  void _showError(String msg) => ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg), backgroundColor: Colors.red),
      );

  void _showIngredientDialog({int? index}) {
    final existing = index != null ? _ingredients[index] : null;
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final qtyCtrl = TextEditingController(text: existing?.quantity ?? '');
    final unitCtrl = TextEditingController(text: existing?.unit ?? '');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(index == null ? 'Add Ingredient' : 'Edit Ingredient'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'Name *',
                border: OutlineInputBorder(),
              ),
              textCapitalization: TextCapitalization.sentences,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: qtyCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Quantity',
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: TextInputType.number,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: unitCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Unit',
                      hintText: 'cups, g…',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (nameCtrl.text.trim().isEmpty) return;
              final ingredient = Ingredient(
                name: nameCtrl.text.trim(),
                quantity: qtyCtrl.text.trim(),
                unit: unitCtrl.text.trim(),
              );
              setState(() {
                if (index == null) {
                  _ingredients.add(ingredient);
                } else {
                  _ingredients[index] = ingredient;
                }
              });
              Navigator.pop(ctx);
            },
            child: Text(index == null ? 'Add' : 'Save'),
          ),
        ],
      ),
    );
  }

  void _showStepDialog({int? index}) {
    final ctrl =
        TextEditingController(text: index != null ? _steps[index] : '');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(index == null
            ? 'Add Step ${_steps.length + 1}'
            : 'Edit Step ${index + 1}'),
        content: TextField(
          controller: ctrl,
          maxLines: 4,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Describe this step',
            border: OutlineInputBorder(),
          ),
          textCapitalization: TextCapitalization.sentences,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (ctrl.text.trim().isEmpty) return;
              setState(() {
                if (index == null) {
                  _steps.add(ctrl.text.trim());
                } else {
                  _steps[index] = ctrl.text.trim();
                }
              });
              Navigator.pop(ctx);
            },
            child: Text(index == null ? 'Add' : 'Save'),
          ),
        ],
      ),
    );
  }
}

// ── Helper widgets ───────────────────────────────────────────────────────────

class _SectionHeader extends StatelessWidget {
  final String title;
  final Widget? trailing;
  const _SectionHeader({required this.title, this.trailing});

  @override
  Widget build(BuildContext context) => Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title,
              style:
                  const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          if (trailing != null) trailing!,
        ],
      );
}

class _EmptyHint extends StatelessWidget {
  final String message;
  const _EmptyHint({required this.message});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.grey[100],
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          message,
          style: TextStyle(color: Colors.grey[600]),
          textAlign: TextAlign.center,
        ),
      );
}
