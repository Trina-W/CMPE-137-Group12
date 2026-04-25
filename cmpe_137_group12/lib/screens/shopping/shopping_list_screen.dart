import 'package:flutter/material.dart';

/// TODO: Build the shopping list screen here.
/// Use ShoppingListProvider.shoppingListStream for the data.
/// Key methods: addItem(), toggleItem(), deleteItem(), clearChecked(), clearAll()
/// To add all ingredients from a recipe: addFromRecipe(recipe)
/// See shopping_list_provider.dart for full API.
class ShoppingListScreen extends StatelessWidget {
  const ShoppingListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Text(
        'Shopping List',
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 18),
      ),
    );
  }
}
