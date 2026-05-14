import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/recipe.dart';
import '../../providers/recipe_provider.dart';
import '../../widgets/recipe_card.dart';
import '../../widgets/empty_state.dart';
import 'recipe_detail_screen.dart';
import 'recipe_form_screen.dart';

class RecipeListScreen extends StatefulWidget {
  const RecipeListScreen({super.key});

  @override
  State<RecipeListScreen> createState() => _RecipeListScreenState();
}

class _RecipeListScreenState extends State<RecipeListScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // context.watch ensures the screen rebuilds when RecipeProvider.setUid()
    // is called in AuthGate.
    final provider = context.watch<RecipeProvider>();

    return Scaffold(
      body: Column(
        children: [
          // ── Search bar ─────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search recipes...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _searchQuery = '');
                        },
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(30),
                  borderSide: BorderSide.none,
                ),
                filled: true,
                fillColor: Colors.grey[100],
                contentPadding: const EdgeInsets.symmetric(vertical: 0),
              ),
              onChanged: (value) =>
                  setState(() => _searchQuery = value.toLowerCase()),
            ),
          ),

          // ── Recipe list ────────────────────────────────────────────
          Expanded(
            child: StreamBuilder<List<Recipe>>(
              stream: provider.recipesStream,
              builder: (context, snapshot) {
                // Show loading only during initial fetch
                if (snapshot.connectionState == ConnectionState.waiting &&
                    !snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return Center(
                    child: Text(
                      'Something went wrong.\nPlease try again.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey[600]),
                    ),
                  );
                }

                final allRecipes = snapshot.data ?? [];

                // Empty state — no recipes yet
                if (allRecipes.isEmpty && _searchQuery.isEmpty) {
                  return AppEmptyState(
                    icon: Icons.menu_book_outlined,
                    title: 'No recipes yet',
                    subtitle: 'Tap the + button to add your first recipe.',
                    onAction: () => _openAddRecipe(context),
                    actionLabel: 'Add Recipe',
                  );
                }

                // Filter by search query
                final recipes = _searchQuery.isEmpty
                    ? allRecipes
                    : allRecipes
                        .where((r) =>
                            r.title.toLowerCase().contains(_searchQuery) ||
                            r.description.toLowerCase().contains(_searchQuery))
                        .toList();

                if (recipes.isEmpty && _searchQuery.isNotEmpty) {
                  return Center(
                    child: Text(
                      'No recipes match "$_searchQuery"',
                      style: TextStyle(color: Colors.grey[600]),
                    ),
                  );
                }

                // ── Recipe cards ───────────────────────────────────
                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
                  itemCount: recipes.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final recipe = recipes[index];
                    return RecipeCard(
                      key: ValueKey(recipe.id),
                      recipe: recipe,
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => RecipeDetailScreen(recipe: recipe),
                        ),
                      ),
                      onToggleFavorite: () => provider.toggleFavorite(
                        recipe.id,
                        recipe.isFavorite,
                      ),
                      onDelete: () =>
                          _confirmDelete(context, recipe, provider),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openAddRecipe(context),
        tooltip: 'Add Recipe',
        child: const Icon(Icons.add),
      ),
    );
  }

  void _openAddRecipe(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const RecipeFormScreen()),
    );
  }

  Future<void> _confirmDelete(
      BuildContext context, Recipe recipe, RecipeProvider provider) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Recipe'),
        content: Text('Delete "${recipe.title}"? This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red[700]),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      await provider.deleteRecipe(recipe.id);
    }
  }
}