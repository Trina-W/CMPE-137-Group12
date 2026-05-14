import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/recipe.dart';
import '../../providers/recipe_provider.dart';
import '../../providers/collection_provider.dart';
import '../../providers/shopping_list_provider.dart';
import 'recipe_form_screen.dart';

/// Read-only view of a single recipe.
/// Launched when the user taps a recipe card.
class RecipeDetailScreen extends StatelessWidget {
  final Recipe recipe;

  const RecipeDetailScreen({super.key, required this.recipe});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(recipe.title, maxLines: 1, overflow: TextOverflow.ellipsis),
        actions: [
          // Favorite button
          StreamBuilder<List<Recipe>>(
            stream: context.read<RecipeProvider>().recipesStream,
            builder: (context, snapshot) {
              // Find the latest version of this recipe from the stream
              final current = snapshot.data
                  ?.where((r) => r.id == recipe.id)
                  .firstOrNull ?? recipe;
              return IconButton(
                icon: Icon(
                  current.isFavorite
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                  color: current.isFavorite ? Colors.red : null,
                ),
                tooltip: current.isFavorite
                    ? 'Remove from favorites'
                    : 'Add to favorites',
                onPressed: () => context
                    .read<RecipeProvider>()
                    .toggleFavorite(current.id, current.isFavorite),
              );
            },
          ),
          // Edit button
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            tooltip: 'Edit recipe',
            onPressed: () => Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (_) => RecipeFormScreen(recipe: recipe),
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Hero image placeholder 
          Container(
            height: 200,
            decoration: BoxDecoration(
              color: theme.colorScheme.primaryContainer,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(
              Icons.restaurant_rounded,
              size: 72,
              color: theme.colorScheme.primary,
            ),
          ),
          const SizedBox(height: 20),

          // Title + meta
          Text(
            recipe.title,
            style: theme.textTheme.headlineSmall
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),

          // Meta row — cook time, servings, difficulty
          Wrap(
            spacing: 12,
            runSpacing: 8,
            children: [
              _MetaChip(
                icon: Icons.timer_outlined,
                label: '${recipe.cookTimeMinutes} min',
              ),
              _MetaChip(
                icon: Icons.people_outline,
                label: '${recipe.servings} servings',
              ),
              _MetaChip(
                icon: Icons.bar_chart_rounded,
                label: recipe.difficulty,
                color: _difficultyColor(recipe.difficulty),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // ── Collections ─────────────────────────────────────────
          if (recipe.collectionIds.isNotEmpty) ...[
            _CollectionChips(collectionIds: recipe.collectionIds),
            const SizedBox(height: 16),
          ],

          // ── Description ─────────────────────────────────────────
          if (recipe.description.isNotEmpty) ...[
            Text(
              recipe.description,
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: Colors.grey[600]),
            ),
            const SizedBox(height: 20),
          ],

          const Divider(),
          const SizedBox(height: 12),

          // ── Ingredients ─────────────────────────────────────────
          _SectionHeader(title: 'Ingredients'),
          const SizedBox(height: 12),

          ...recipe.ingredients.asMap().entries.map((entry) {
            final index = entry.key;
            final ingredient = entry.value;
            final detail = [ingredient.quantity, ingredient.unit]
                .where((s) => s.isNotEmpty)
                .join(' ');

            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 12,
                    backgroundColor: theme.colorScheme.primaryContainer,
                    child: Text(
                      '${index + 1}',
                      style: TextStyle(
                        fontSize: 11,
                        color: theme.colorScheme.onPrimaryContainer,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(ingredient.name,
                            style:
                                const TextStyle(fontWeight: FontWeight.w500)),
                        if (detail.isNotEmpty)
                          Text(detail,
                              style: TextStyle(
                                  fontSize: 13, color: Colors.grey[600])),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }),

          const SizedBox(height: 20),
          const Divider(),
          const SizedBox(height: 12),

          // ── Steps ───────────────────────────────────────────────
          _SectionHeader(title: 'Steps'),
          const SizedBox(height: 12),

          ...recipe.steps.asMap().entries.map((entry) {
            final index = entry.key;
            final step = entry.value;

            return Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 14,
                    backgroundColor: theme.colorScheme.secondaryContainer,
                    child: Text(
                      '${index + 1}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: theme.colorScheme.onSecondaryContainer,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(step,
                          style: theme.textTheme.bodyMedium),
                    ),
                  ),
                ],
              ),
            );
          }),

          const SizedBox(height: 24),
          const Divider(),
          const SizedBox(height: 16),

          // ── Add to Shopping List button ──────────────────────────
          _AddToShoppingListButton(recipe: recipe),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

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
}

// ── Add to Shopping List Button ───────────────────────────────────────────────

class _AddToShoppingListButton extends StatefulWidget {
  final Recipe recipe;
  const _AddToShoppingListButton({required this.recipe});

  @override
  State<_AddToShoppingListButton> createState() =>
      _AddToShoppingListButtonState();
}

class _AddToShoppingListButtonState extends State<_AddToShoppingListButton> {
  bool _loading = false;

  Future<void> _addToShoppingList() async {
    setState(() => _loading = true);
    final provider = context.read<ShoppingListProvider>();
    final success = await provider.addFromRecipe(widget.recipe);
    if (!mounted) return;
    setState(() => _loading = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success
              ? '${widget.recipe.ingredients.length} ingredients added to shopping list!'
              : provider.errorMessage ?? 'Failed to add ingredients.',
        ),
        backgroundColor: success ? Colors.green[700] : Colors.red[700],
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FilledButton.icon(
      onPressed: _loading || widget.recipe.ingredients.isEmpty
          ? null
          : _addToShoppingList,
      icon: _loading
          ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.shopping_cart_outlined),
      label: Text(
        widget.recipe.ingredients.isEmpty
            ? 'No ingredients to add'
            : 'Add Ingredients to Shopping List',
      ),
      style: FilledButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 14),
        minimumSize: const Size(double.infinity, 0),
      ),
    );
  }
}

// ── Collection Chips ──────────────────────────────────────────────────────────

class _CollectionChips extends StatelessWidget {
  final List<String> collectionIds;
  const _CollectionChips({required this.collectionIds});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CollectionProvider>();

    return StreamBuilder(
      stream: provider.collectionsStream,
      builder: (context, snapshot) {
        final collections = snapshot.data ?? [];
        final matching =
            collections.where((c) => collectionIds.contains(c.id)).toList();

        if (matching.isEmpty) return const SizedBox.shrink();

        return Wrap(
          spacing: 8,
          runSpacing: 4,
          children: matching
              .map((c) => Chip(
                    label: Text(c.name, style: const TextStyle(fontSize: 12)),
                    avatar: const Icon(
                        Icons.collections_bookmark_rounded,
                        size: 14),
                    padding: EdgeInsets.zero,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ))
              .toList(),
        );
      },
    );
  }
}

// ── Helper widgets ────────────────────────────────────────────────────────────

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: Theme.of(context)
          .textTheme
          .titleMedium
          ?.copyWith(fontWeight: FontWeight.bold),
    );
  }
}

class _MetaChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color? color;

  const _MetaChip({required this.icon, required this.label, this.color});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final chipColor = color ?? theme.colorScheme.primary;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: chipColor.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: chipColor),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: chipColor,
            ),
          ),
        ],
      ),
    );
  }
}