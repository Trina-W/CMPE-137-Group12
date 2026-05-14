import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/recipe.dart';
import '../../providers/recipe_provider.dart';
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
    // context.watch is critical here: it ensures the screen rebuilds
    // when RecipeProvider.setUid() is called in your AuthGate.
    final provider = context.watch<RecipeProvider>();

    return Scaffold(
      body: Column(
        children: [
          // ── Search Bar ─────────────────────────────────────────────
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

          // ── Recipe List ────────────────────────────────────────────
          Expanded(
            child: StreamBuilder<List<Recipe>>(
              stream: provider.recipesStream,
              builder: (context, snapshot) {
                // Show loading indicator only during the initial fetch.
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

                // ── Empty State: No recipes found in Firebase for this user.
                if (allRecipes.isEmpty && _searchQuery.isEmpty) {
                  return _EmptyState(
                    onAdd: () => _openAddRecipe(context),
                  );
                }

                // ── Filtering Logic ──────────────────────────────────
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

                // ── List Rendering ───────────────────────────────────
                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
                  itemCount: recipes.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final recipe = recipes[index];
                    return _RecipeCard(
                      key: ValueKey(recipe.id), // Key maintains list state.
                      recipe: recipe,
                      onTap: () => _openEditRecipe(context, recipe),
                      onDelete: () => _confirmDelete(context, recipe, provider),
                      onToggleFavorite: () => provider.toggleFavorite(
                        recipe.id,
                        recipe.isFavorite,
                      ),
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

  void _openEditRecipe(BuildContext context, Recipe recipe) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => RecipeFormScreen(recipe: recipe)),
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

// ── Recipe Card ──────────────────────────────────────────────────────────────
class _RecipeCard extends StatelessWidget {
  final Recipe recipe;
  final VoidCallback onTap;
  final VoidCallback onDelete;
  final VoidCallback onToggleFavorite;

  const _RecipeCard({
    super.key,
    required this.recipe,
    required this.onTap,
    required this.onDelete,
    required this.onToggleFavorite,
  });

  Color _difficultyColor(String difficulty) {
    switch (difficulty) {
      case 'Easy':
        return Colors.green;
      case 'Hard':
        return Colors.red;
      default:
        return Colors.orange;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Colors.grey[200]!),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              // ── Image Handling ───────────────────────────
              Container(
                width: 72,
                height: 72,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: recipe.imageUrl != null && recipe.imageUrl!.isNotEmpty
                    ? Image.network(
                        recipe.imageUrl!,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) => Icon(
                          Icons.restaurant_rounded,
                          color: theme.colorScheme.primary,
                        ),
                      )
                    : Icon(
                        Icons.restaurant_rounded,
                        color: theme.colorScheme.primary,
                        size: 32,
                      ),
              ),
              const SizedBox(width: 14),

              // ── Recipe Info ────────────────────────────────────────
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      recipe.title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(Icons.timer_outlined,
                            size: 13, color: Colors.grey[600]),
                        const SizedBox(width: 3),
                        Text(
                          '${recipe.cookTimeMinutes} min',
                          style:
                              TextStyle(fontSize: 12, color: Colors.grey[600]),
                        ),
                        const SizedBox(width: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                            color: _difficultyColor(recipe.difficulty)
                                .withOpacity(0.12),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            recipe.difficulty,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: _difficultyColor(recipe.difficulty),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // ── Quick Actions ──────────────────────────────────────
              Column(
                children: [
                  IconButton(
                    icon: Icon(
                      recipe.isFavorite
                          ? Icons.favorite_rounded
                          : Icons.favorite_border_rounded,
                      color: recipe.isFavorite ? Colors.red : Colors.grey,
                      size: 22,
                    ),
                    onPressed: onToggleFavorite,
                  ),
                  IconButton(
                    icon: Icon(Icons.delete_outline,
                        color: Colors.red[300], size: 20),
                    onPressed: onDelete,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Empty State ──────────────────────────────────────────────────────────────
class _EmptyState extends StatelessWidget {
  final VoidCallback onAdd;
  const _EmptyState({super.key, required this.onAdd});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.menu_book_outlined, size: 72, color: Colors.grey[300]),
            const SizedBox(height: 20),
            Text(
              'No recipes yet',
              style: theme.textTheme.titleLarge?.copyWith(
                color: Colors.grey[600],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Tap the + button to add your first recipe.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey[500]),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: onAdd,
              icon: const Icon(Icons.add),
              label: const Text('Add Recipe'),
            ),
          ],
        ),
      ),
    );
  }
}
