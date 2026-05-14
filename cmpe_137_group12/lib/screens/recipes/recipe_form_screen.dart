import 'dart:io';
import 'package:flutter/foundation.dart'; // Required for kIsWeb
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:provider/provider.dart';
import '../../models/recipe.dart';
import '../../providers/recipe_provider.dart';
import '../../providers/auth_provider.dart';

class RecipeFormScreen extends StatefulWidget {
  final Recipe? recipe;

  const RecipeFormScreen({super.key, this.recipe});

  @override
  State<RecipeFormScreen> createState() => _RecipeFormScreenState();
}

class _RecipeFormScreenState extends State<RecipeFormScreen> {
  final _formKey = GlobalKey<FormState>();

  // Image State
  XFile? _pickedFile; // Use XFile instead of File for Web compatibility
  Uint8List? _webImage; // Store bytes for Web preview
  final ImagePicker _picker = ImagePicker();
  bool _isUploading = false;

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

  Future<void> _pickImage() async {
    final XFile? selected = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 70,
    );

    if (selected != null) {
      if (kIsWeb) {
        final bytes = await selected.readAsBytes();
        setState(() {
          _webImage = bytes;
          _pickedFile = selected;
        });
      } else {
        setState(() {
          _pickedFile = selected;
        });
      }
    }
  }

  Future<String?> _uploadImage(String uid) async {
    if (_pickedFile == null) return widget.recipe?.imageUrl;

    try {
      final fileName = '${DateTime.now().millisecondsSinceEpoch}.jpg';
      final storageRef = FirebaseStorage.instance
          .ref()
          .child('users/$uid/recipe_images/$fileName');

      if (kIsWeb) {
        // Web uses putData (bytes)
        final uploadTask =
            await storageRef.putData(await _pickedFile!.readAsBytes());
        return await uploadTask.ref.getDownloadURL();
      } else {
        // Mobile uses putFile
        final uploadTask = await storageRef.putFile(File(_pickedFile!.path));
        return await uploadTask.ref.getDownloadURL();
      }
    } catch (e) {
      debugPrint('Upload error: $e');
      return null;
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_ingredients.isEmpty || _steps.isEmpty) {
      _showError('Please add at least one ingredient and one step.');
      return;
    }

    final provider = context.read<RecipeProvider>();
    final auth = context.read<AuthProvider>();

    setState(() => _isUploading = true);

    final String? uploadedImageUrl = await _uploadImage(auth.uid ?? 'unknown');

    final now = DateTime.now();
    final recipe = Recipe(
      id: widget.recipe?.id ?? '',
      title: _titleController.text.trim(),
      description: _descriptionController.text.trim(),
      imageUrl: uploadedImageUrl,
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

    bool success = _isEditing
        ? await provider.updateRecipe(recipe)
        : await provider.addRecipe(recipe);

    if (mounted) {
      setState(() => _isUploading = false);
      if (success) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isBusy = _isUploading || context.watch<RecipeProvider>().isLoading;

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
                    child: CircularProgressIndicator(strokeWidth: 2)))
          else
            TextButton(
                onPressed: _submit,
                child: const Text('Save',
                    style: TextStyle(fontWeight: FontWeight.bold))),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // ── IMAGE PICKER SECTION (FIXED FOR WEB) ──
            GestureDetector(
              onTap: isBusy ? null : _pickImage,
              child: Container(
                height: 200,
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.grey[300]!),
                ),
                child: _pickedFile != null
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: kIsWeb
                            ? Image.memory(_webImage!, fit: BoxFit.cover)
                            : Image.file(File(_pickedFile!.path),
                                fit: BoxFit.cover),
                      )
                    : widget.recipe?.imageUrl != null
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(16),
                            child: Image.network(widget.recipe!.imageUrl!,
                                fit: BoxFit.cover))
                        : Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.add_a_photo_outlined,
                                  size: 40, color: Colors.grey[400]),
                              const SizedBox(height: 8),
                              const Text('Add Recipe Photo'),
                            ],
                          ),
              ),
            ),
            const SizedBox(height: 24),

            _SectionHeader(title: 'Basic Info'),
            const SizedBox(height: 12),
            TextFormField(
              controller: _titleController,
              decoration: const InputDecoration(
                  labelText: 'Recipe name *', border: OutlineInputBorder()),
              validator: (v) => (v == null || v.isEmpty) ? 'Required' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _descriptionController,
              maxLines: 2,
              decoration: const InputDecoration(
                  labelText: 'Description', border: OutlineInputBorder()),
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
                        border: OutlineInputBorder()),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: _difficulty,
                    decoration: const InputDecoration(
                        labelText: 'Difficulty', border: OutlineInputBorder()),
                    items: ['Easy', 'Medium', 'Hard']
                        .map((d) => DropdownMenuItem(value: d, child: Text(d)))
                        .toList(),
                    onChanged: (v) => setState(() => _difficulty = v!),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 32),

            _SectionHeader(
                title: 'Ingredients',
                trailing: IconButton(
                    icon: const Icon(Icons.add),
                    onPressed: () => _showIngredientDialog())),
            if (_ingredients.isEmpty)
              _EmptyHint(message: 'No ingredients added.')
            else
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _ingredients.length,
                itemBuilder: (context, index) {
                  final ing = _ingredients[index];
                  return ListTile(
                    title: Text(ing.name),
                    subtitle: Text('${ing.quantity} ${ing.unit}'),
                    trailing: IconButton(
                        icon:
                            const Icon(Icons.delete_outline, color: Colors.red),
                        onPressed: () =>
                            setState(() => _ingredients.removeAt(index))),
                  );
                },
              ),
            const SizedBox(height: 32),

            _SectionHeader(
                title: 'Steps',
                trailing: IconButton(
                    icon: const Icon(Icons.add),
                    onPressed: () => _showStepDialog())),
            if (_steps.isEmpty)
              _EmptyHint(message: 'No steps added.')
            else
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _steps.length,
                itemBuilder: (context, index) {
                  return ListTile(
                    leading:
                        CircleAvatar(radius: 12, child: Text('${index + 1}')),
                    title: Text(_steps[index]),
                    trailing: IconButton(
                        icon:
                            const Icon(Icons.delete_outline, color: Colors.red),
                        onPressed: () =>
                            setState(() => _steps.removeAt(index))),
                  );
                },
              ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  void _showError(String msg) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(msg), backgroundColor: Colors.red));

  void _showIngredientDialog() {
    final name = TextEditingController();
    final qty = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add Ingredient'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(
              controller: name,
              decoration: const InputDecoration(labelText: 'Name')),
          TextField(
              controller: qty,
              decoration: const InputDecoration(labelText: 'Quantity')),
        ]),
        actions: [
          TextButton(
              onPressed: () {
                setState(() => _ingredients
                    .add(Ingredient(name: name.text, quantity: qty.text)));
                Navigator.pop(context);
              },
              child: const Text('Add'))
        ],
      ),
    );
  }

  void _showStepDialog() {
    final step = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add Step'),
        content: TextField(controller: step, maxLines: 3),
        actions: [
          TextButton(
              onPressed: () {
                setState(() => _steps.add(step.text));
                Navigator.pop(context);
              },
              child: const Text('Add'))
        ],
      ),
    );
  }
}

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
          if (trailing != null) trailing!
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
            color: Colors.grey[100], borderRadius: BorderRadius.circular(8)),
        child: Text(message,
            style: TextStyle(color: Colors.grey[600]),
            textAlign: TextAlign.center),
      );
}
