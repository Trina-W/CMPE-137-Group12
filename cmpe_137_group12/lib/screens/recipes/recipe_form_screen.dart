import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/recipe.dart';
import '../../models/collection.dart';
import '../../providers/recipe_provider.dart';
import '../../providers/collection_provider.dart';

class RecipeFormScreen extends StatefulWidget {
  final Recipe? recipe;

  const RecipeFormScreen({super.key, this.recipe});

  @override
  State<RecipeFormScreen> createState() => _RecipeFormScreenState();
}

class _RecipeFormScreenState extends State<RecipeFormScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _cookTimeController;
  late final TextEditingController _servingsController;

  late String _difficulty;
  late List<Ingredient> _ingredients;
  late List<String> _steps;
  late List<String> _selectedCollectionIds;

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
    _selectedCollectionIds = r != null ? List.from(r.collectionIds) : [];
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
      imageUrl: widget.recipe?.imageUrl,
      cookTimeMinutes: int.tryParse(_cookTimeController.text) ?? 0,
      servings: int.tryParse(_servingsController.text) ?? 1,
      difficulty: _difficulty,
      ingredients: _ingredients,
      steps: _steps,
      isFavorite: widget.recipe?.isFavorite ?? false,
      collectionIds: _selectedCollectionIds,
      createdAt: widget.recipe?.createdAt ?? now,
      updatedAt: now,
    );

    final bool success = _isEditing
        ? await provider.updateRecipe(recipe)
        : await provider.addRecipe(recipe);

    if (mounted && success) Navigator.pop(context);
  }

  void _showError(String msg) => ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg), backgroundColor: Colors.red),
      );

  // ── Collections ───────────────────────────────────────────────────────────

  void _openCollectionsSheet() async {
    final tempSelected = List<String>.from(_selectedCollectionIds);

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => ChangeNotifierProvider.value(
        value: context.read<CollectionProvider>(),
        child: _CollectionsBottomSheet(
          selectedIds: tempSelected,
          onDone: (selected) {
            setState(() => _selectedCollectionIds = selected);
          },
        ),
      ),
    );
  }

  // ── Ingredient helpers ────────────────────────────────────────────────────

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

  // ── Step helpers ──────────────────────────────────────────────────────────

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

  // Build 

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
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
              child: Text(
                _isEditing ? 'Save' : 'Add',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [

            // ── Basic Info ─────────────────────────────────────────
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
            const SizedBox(height: 28),

            // ── Collections ────────────────────────────────────────
            _SectionHeader(title: 'Collections'),
            const SizedBox(height: 8),

            if (_selectedCollectionIds.isNotEmpty)
              _SelectedCollectionChips(
                selectedIds: _selectedCollectionIds,
                onRemove: (id) =>
                    setState(() => _selectedCollectionIds.remove(id)),
              ),

            const SizedBox(height: 8),

            OutlinedButton.icon(
              onPressed: _openCollectionsSheet,
              icon: const Icon(Icons.collections_bookmark_outlined),
              label: Text(_selectedCollectionIds.isEmpty
                  ? 'Add to Collection'
                  : 'Edit Collections'),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
            const SizedBox(height: 28),

            // ── Ingredients ────────────────────────────────────────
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
                      backgroundColor: theme.colorScheme.primaryContainer,
                      child: Text('${index + 1}',
                          style: TextStyle(
                              fontSize: 12,
                              color: theme.colorScheme.onPrimaryContainer)),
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

            // ── Steps ──────────────────────────────────────────────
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
                      backgroundColor: theme.colorScheme.secondaryContainer,
                      child: Text('${index + 1}',
                          style: TextStyle(
                              fontSize: 12,
                              color: theme.colorScheme.onSecondaryContainer)),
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
}

// ── Collections Bottom Sheet ──────────────────────────────────────────────────

class _CollectionsBottomSheet extends StatefulWidget {
  final List<String> selectedIds;
  final ValueChanged<List<String>> onDone;

  const _CollectionsBottomSheet({
    required this.selectedIds,
    required this.onDone,
  });

  @override
  State<_CollectionsBottomSheet> createState() =>
      _CollectionsBottomSheetState();
}

class _CollectionsBottomSheetState extends State<_CollectionsBottomSheet> {
  late List<String> _selected;

  @override
  void initState() {
    super.initState();
    _selected = List.from(widget.selectedIds);
  }

  void _toggle(String id) {
    setState(() {
      if (_selected.contains(id)) {
        _selected.remove(id);
      } else {
        _selected.add(id);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Add to Collections',
                  style: theme.textTheme.titleLarge
                      ?.copyWith(fontWeight: FontWeight.bold)),
              FilledButton(
                onPressed: () {
                  widget.onDone(_selected);
                  Navigator.pop(context);
                },
                child: const Text('Done'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text('Select which collections this recipe belongs to.',
              style: TextStyle(color: Colors.grey[600], fontSize: 13)),
          const SizedBox(height: 16),

          StreamBuilder<List<RecipeCollection>>(
            stream: context.read<CollectionProvider>().collectionsStream,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              final collections = snapshot.data ?? [];
              if (collections.isEmpty) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Text(
                      'No collections yet.\nCreate one in the Collections tab first.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey[500]),
                    ),
                  ),
                );
              }
              return Flexible(
                child: SingleChildScrollView(
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: collections.map((collection) {
                      final isSelected = _selected.contains(collection.id);
                      return FilterChip(
                        label: Text(collection.name),
                        selected: isSelected,
                        onSelected: (_) => _toggle(collection.id),
                        avatar: Icon(
                          Icons.collections_bookmark_rounded,
                          size: 16,
                          color: isSelected
                              ? theme.colorScheme.onSecondaryContainer
                              : Colors.grey,
                        ),
                        selectedColor: theme.colorScheme.secondaryContainer,
                        checkmarkColor: theme.colorScheme.onSecondaryContainer,
                      );
                    }).toList(),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

// ── Selected Collection Chips ─────────────────────────────────────────────────

class _SelectedCollectionChips extends StatelessWidget {
  final List<String> selectedIds;
  final ValueChanged<String> onRemove;

  const _SelectedCollectionChips({
    required this.selectedIds,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final collectionProvider = context.watch<CollectionProvider>();

    return StreamBuilder<List<RecipeCollection>>(
      stream: collectionProvider.collectionsStream,
      builder: (context, snapshot) {
        final collections = snapshot.data ?? [];
        final selected =
            collections.where((c) => selectedIds.contains(c.id)).toList();

        if (selected.isEmpty) return const SizedBox.shrink();

        return Wrap(
          spacing: 8,
          runSpacing: 4,
          children: selected.map((c) {
            return Chip(
              label: Text(c.name),
              avatar: const Icon(Icons.collections_bookmark_rounded, size: 14),
              deleteIcon: const Icon(Icons.close, size: 14),
              onDeleted: () => onRemove(c.id),
            );
          }).toList(),
        );
      },
    );
  }
}

// ── Helper widgets ────────────────────────────────────────────────────────────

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