import 'package:flutter/material.dart';

/// TODO: Build the collections screen here.
/// Use CollectionProvider.collectionsStream for the data.
/// Use RecipeProvider.recipesByCollection(collectionId) for recipes in a collection.
/// See collection_provider.dart for createCollection, renameCollection, deleteCollection.
class CollectionsScreen extends StatelessWidget {
  const CollectionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Text(
        'Collections',
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 18),
      ),
    );
  }
}
