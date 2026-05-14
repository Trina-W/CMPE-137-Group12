import 'package:flutter/material.dart';
import '../models/recipe.dart';

/// Reusable recipe card used in RecipeListScreen, CollectionsScreen,
/// and CollectionDetailScreen.
///
/// [onTap] opens the recipe detail/edit screen — tapping the image or info area.
/// [deleteLabel] and [deleteIcon] let callers customize the delete action.
class RecipeCard extends StatelessWidget {
  final Recipe recipe;
  final VoidCallback onToggleFavorite;
  final VoidCallback onDelete;
  final VoidCallback? onTap;
  final String deleteLabel;
  final IconData deleteIcon;

  const RecipeCard({
    super.key,
    required this.recipe,
    required this.onToggleFavorite,
    required this.onDelete,
    this.onTap,
    this.deleteLabel = 'Delete',
    this.deleteIcon = Icons.delete_outline,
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
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            // Thumbnail — tappable
            GestureDetector(
              onTap: onTap,
              child: Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.restaurant_rounded,
                  color: theme.colorScheme.primary,
                  size: 32,
                ),
              ),
            ),
            const SizedBox(width: 14),

            // Info — tappable
            Expanded(
              child: GestureDetector(
                onTap: onTap,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      recipe.title,
                      style: theme.textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.bold),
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
                          style: TextStyle(
                              fontSize: 12, color: Colors.grey[600]),
                        ),
                        const SizedBox(width: 10),
                        _DifficultyChip(
                          label: recipe.difficulty,
                          color: _difficultyColor(recipe.difficulty),
                        ),
                      ],
                    ),
                    if (recipe.description.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        recipe.description,
                        style: TextStyle(
                            fontSize: 12, color: Colors.grey[500]),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
            ),

            // Actions — favorite + delete (not tappable for nav)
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
                  tooltip: recipe.isFavorite
                      ? 'Remove from favorites'
                      : 'Add to favorites',
                ),
                IconButton(
                  icon: Icon(deleteIcon, color: Colors.red[300], size: 20),
                  onPressed: onDelete,
                  tooltip: deleteLabel,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _DifficultyChip extends StatelessWidget {
  final String label;
  final Color color;

  const _DifficultyChip({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}