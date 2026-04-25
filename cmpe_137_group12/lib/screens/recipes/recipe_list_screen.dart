import 'package:flutter/material.dart';

/// TODO: Build the full recipe list screen here.
/// Use RecipeProvider.recipesStream for the data.
/// See recipe_provider.dart for available methods.
class RecipeListScreen extends StatelessWidget {
  const RecipeListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Text(
        'Recipe List',
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 18),
      ),
    );
  }
}
