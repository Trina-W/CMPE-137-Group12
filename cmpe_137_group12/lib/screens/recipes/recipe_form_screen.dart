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
    _cookTimeController =
        TextEditingController(text: r != null ? r.cookTimeMinutes.toString() : '');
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
    if (_ingredients.isEmpty) {
      _showError('Please add at least one ingredient.');
      return;
    }
    if (_steps.isEmpty) {
      _showError('Please add at least one step.');
      return;
    }

    final provider = context.read<RecipeProvider>();
    final now = DateTime.now();

    final recipe = Recipe(
      id: widget.recipe?.id ?? '',
      title: _titleController.text.trim(),
      description: _descriptionController.text.trim(),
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

    bool success;
    if (_isEditing) {
      success = await provider.updateRecipe(recipe);
    } else {
      success = await provider.addRecipe(recipe);
    }

    if (success && mounted) {
      Navigator.pop(context);
    } else if (mounted && provider.errorMessage != null) {
      _showError(provider.errorMessage!);
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red[700]),
    );
  }


  void _openCollectionsSheet() async {
    final collections = await _getCollections();
    if (!mounted) return;

    // Work on a copy so cancelling doesn't affect state
    final tempSelected = List<String>.from(_selectedCollectionIds);

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => _CollectionsBottomSheet(
        collections: collections,
        selectedIds: tempSelected,
        onDone: (selected) {
          setState(() => _selectedCollectionIds = selected);
        },
      ),
    );
  }

  Future<List<RecipeCollection>> _getCollections() async {
    final provider = context.read<CollectionProvider>();
    final stream = provider.collectionsStream;
    return await stream.first;
  }

  void _addIngredient() => _showIngredientDialog();
  void _editIngredient(int index) => _showIngredientDialog(index: index);
  void _removeIngredient(int index) =>
      setState(() => _ingredients.removeAt(index));

  void _showIngredientDialog({int? index}) {
    final existing = index != null ? _ingredients[index] : null;
    final nameController = TextEditingController(text: existing?.name ?? '');
    final quantityController =
        TextEditingController(text: existing?.quantity ?? '');
    final unitController = TextEditingController(text: existing?.unit ?? '');

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(index == null ? 'Add Ingredient' : 'Edit Ingredient'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(
                labelText: 'Ingredient name *',
                border: OutlineInputBorder(),
              ),
              autofocus: true,
              textCapitalization: TextCapitalization.sentences,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: quantityController,
                    decoration: const InputDecoration(
                      labelText: 'Quantity',
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: TextInputType.number,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: unitController,
                    decoration: const InputDecoration(
                      labelText: 'Unit',
                      hintText: 'cups, g, tsp…',
                      border: OutlineInputBorder(),
                    ),
                    textCapitalization: TextCapitalization.none,
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (nameController.text.trim().isEmpty) return;
              final ingredient = Ingredient(
                name: nameController.text.trim(),
                quantity: quantityController.text.trim(),
                unit: unitController.text.trim(),
              );
              setState(() {
                if (index == null) {
                  _ingredients.add(ingredient);
                } else {
                  _ingredients[index] = ingredient;
                }
              });
              Navigator.pop(context);
            },
            child: Text(index == null ? 'Add' : 'Save'),
          ),
        ],
      ),
    );
  }

  // Step helpers

  void _addStep() => _showStepDialog();
  void _editStep(int index) => _showStepDialog(index: index);
  void _removeStep(int index) => setState(() => _steps.removeAt(index));

  void _showStepDialog({int? index}) {
    final controller =
        TextEditingController(text: index != null ? _steps[index] : '');

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(index == null
            ? 'Add Step ${_steps.length + 1}'
            : 'Edit Step ${index + 1}'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            labelText: 'Describe this step',
            border: OutlineInputBorder(),
          ),
          maxLines: 4,
          autofocus: true,
          textCapitalization: TextCapitalization.sentences,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (controller.text.trim().isEmpty) return;
              setState(() {
                if (index == null) {
                  _steps.add(controller.text.trim());
                } else {
                  _steps[index] = controller.text.trim();
                }
              });
              Navigator.pop(context);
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
    final provider = context.watch<RecipeProvider>();
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Recipe' : 'New Recipe'),
        actions: [
          if (provider.isLoading)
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
                style: TextStyle(
                  color: theme.colorScheme.primary,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [

            // Basic Info
            _SectionHeader(title: 'Basic Info'),
            const SizedBox(height: 12),

            TextFormField(
              controller: _titleController,
              decoration: const InputDecoration(
                labelText: 'Recipe name *',
                border: OutlineInputBorder(),
              ),
              textCapitalization: TextCapitalization.words,
              validator: (v) {
                if (v == null || v.trim().isEmpty) {
                  return 'Please enter a recipe name.';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),

            TextFormField(
              controller: _descriptionController,
              decoration: const InputDecoration(
                labelText: 'Description (optional)',
                border: OutlineInputBorder(),
              ),
              maxLines: 3,
              textCapitalization: TextCapitalization.sentences,
            ),
            const SizedBox(height: 16),

            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _cookTimeController,
                    decoration: const InputDecoration(
                      labelText: 'Cook time (min)',
                      border: OutlineInputBorder(),
                      suffixText: 'min',
                    ),
                    keyboardType: TextInputType.number,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _servingsController,
                    decoration: const InputDecoration(
                      labelText: 'Servings',
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: TextInputType.number,
                    validator: (v) {
                      if (v != null && v.isNotEmpty) {
                        final n = int.tryParse(v);
                        if (n == null || n < 1) return 'Enter a valid number.';
                      }
                      return null;
                    },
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

            // Collections 
            _SectionHeader(title: 'Collections'),
            const SizedBox(height: 8),

            // Show selected collection chips
            if (_selectedCollectionIds.isNotEmpty)
              _SelectedCollectionChips(
                selectedIds: _selectedCollectionIds,
                onRemove: (id) =>
                    setState(() => _selectedCollectionIds.remove(id)),
              ),

            const SizedBox(height: 8),

            // Button to open bottom sheet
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

            // Ingredients 
            _SectionHeader(
              title: 'Ingredients',
              trailing: TextButton.icon(
                onPressed: _addIngredient,
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Add'),
              ),
            ),
            const SizedBox(height: 8),

            if (_ingredients.isEmpty)
              _EmptyHint(message: 'No ingredients yet. Tap Add to get started.')
            else
              ReorderableListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _ingredients.length,
                onReorder: (oldIndex, newIndex) {
                  setState(() {
                    if (newIndex > oldIndex) newIndex--;
                    final item = _ingredients.removeAt(oldIndex);
                    _ingredients.insert(newIndex, item);
                  });
                },
                itemBuilder: (context, index) {
                  final ingredient = _ingredients[index];
                  final subtitle = [ingredient.quantity, ingredient.unit]
                      .where((s) => s.isNotEmpty)
                      .join(' ');
                  return ListTile(
                    key: ValueKey('ingredient_$index'),
                    leading: CircleAvatar(
                      radius: 14,
                      backgroundColor: theme.colorScheme.primaryContainer,
                      child: Text('${index + 1}',
                          style: TextStyle(
                              fontSize: 12,
                              color: theme.colorScheme.onPrimaryContainer)),
                    ),
                    title: Text(ingredient.name),
                    subtitle: subtitle.isNotEmpty ? Text(subtitle) : null,
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.edit_outlined, size: 20),
                          onPressed: () => _editIngredient(index),
                        ),
                        IconButton(
                          icon: Icon(Icons.delete_outline,
                              size: 20, color: Colors.red[400]),
                          onPressed: () => _removeIngredient(index),
                        ),
                        const Icon(Icons.drag_handle, color: Colors.grey),
                      ],
                    ),
                  );
                },
              ),
            const SizedBox(height: 28),

            //  Steps 
            _SectionHeader(
              title: 'Steps',
              trailing: TextButton.icon(
                onPressed: _addStep,
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Add'),
              ),
            ),
            const SizedBox(height: 8),

            if (_steps.isEmpty)
              _EmptyHint(message: 'No steps yet. Tap Add to get started.')
            else
              ReorderableListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _steps.length,
                onReorder: (oldIndex, newIndex) {
                  setState(() {
                    if (newIndex > oldIndex) newIndex--;
                    final item = _steps.removeAt(oldIndex);
                    _steps.insert(newIndex, item);
                  });
                },
                itemBuilder: (context, index) {
                  return ListTile(
                    key: ValueKey('step_$index'),
                    leading: CircleAvatar(
                      radius: 14,
                      backgroundColor: theme.colorScheme.secondaryContainer,
                      child: Text('${index + 1}',
                          style: TextStyle(
                              fontSize: 12,
                              color: theme.colorScheme.onSecondaryContainer)),
                    ),
                    title: Text(_steps[index]),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.edit_outlined, size: 20),
                          onPressed: () => _editStep(index),
                        ),
                        IconButton(
                          icon: Icon(Icons.delete_outline,
                              size: 20, color: Colors.red[400]),
                          onPressed: () => _removeStep(index),
                        ),
                        const Icon(Icons.drag_handle, color: Colors.grey),
                      ],
                    ),
                  );
                },
              ),
            const SizedBox(height: 40),

            // Save button
            FilledButton(
              onPressed: provider.isLoading ? null : _submit,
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

// Collections Bottom Sheet 

class _CollectionsBottomSheet extends StatefulWidget {
  final List<RecipeCollection> collections;
  final List<String> selectedIds;
  final ValueChanged<List<String>> onDone;

  const _CollectionsBottomSheet({
    required this.collections,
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
          // Handle bar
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

          // Title row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Add to Collections',
                style: theme.textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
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

          Text(
            'Select which collections this recipe belongs to.',
            style: TextStyle(color: Colors.grey[600], fontSize: 13),
          ),
          const SizedBox(height: 16),

          // Collection chips — scrollable if many
          if (widget.collections.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Center(
                child: Text(
                  'No collections yet.\nCreate one in the Collections tab first.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey[500]),
                ),
              ),
            )
          else
            Flexible(
              child: SingleChildScrollView(
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: widget.collections.map((collection) {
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
            ),
        ],
      ),
    );
  }
}

// Selected Collection Chips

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
        final selected = collections
            .where((c) => selectedIds.contains(c.id))
            .toList();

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

// Helper widgets 

class _SectionHeader extends StatelessWidget {
  final String title;
  final Widget? trailing;

  const _SectionHeader({required this.title, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: Theme.of(context)
              .textTheme
              .titleMedium
              ?.copyWith(fontWeight: FontWeight.bold),
        ),
        if (trailing != null) trailing!,
      ],
    );
  }
}

class _EmptyHint extends StatelessWidget {
  final String message;

  const _EmptyHint({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey[100],
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        message,
        style: TextStyle(color: Colors.grey[600], fontSize: 14),
        textAlign: TextAlign.center,
      ),
    );
  }
}