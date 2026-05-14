import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/recipe.dart';
import '../models/collection.dart';
import '../models/shopping_item.dart';

/// for handling reads and writes 
/// structure: users/{userId}/recipes, /collections, /shoppingList
class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // Collection references

  CollectionReference<Map<String, dynamic>> _recipesRef(String uid) =>
      _db.collection('users').doc(uid).collection('recipes');

  CollectionReference<Map<String, dynamic>> _collectionsRef(String uid) =>
      _db.collection('users').doc(uid).collection('collections');

  CollectionReference<Map<String, dynamic>> _shoppingRef(String uid) =>
      _db.collection('users').doc(uid).collection('shoppingList');

  // Recipes

  /// real-time stream of all recipes, newest first
  Stream<List<Recipe>> recipesStream(String uid) {
    return _recipesRef(uid)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map(Recipe.fromDocument).toList());
  }

  /// real-time stream of FAVORITE recipes only
Stream<List<Recipe>> favoritesStream(String uid) {
  print('favoritesStream called with uid: $uid');
  return _recipesRef(uid)
      .where('isFavorite', isEqualTo: true)
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((snap) {
        print('favorites snapshot count: ${snap.docs.length}');
        for (final doc in snap.docs) {
          print('favorite recipe: ${doc.data()}');
        }
        return snap.docs.map(Recipe.fromDocument).toList();
      });
}
  /// real-time stream of recipes in a specific collection
  Stream<List<Recipe>> recipesByCollectionStream(
      String uid, String collectionId) {
    return _recipesRef(uid)
        .where('collectionIds', arrayContains: collectionId)
        .snapshots()
        .map((snap) => snap.docs.map(Recipe.fromDocument).toList());
  }

  /// fetch a single recipe once
  Future<Recipe?> getRecipe(String uid, String recipeId) async {
    final doc = await _recipesRef(uid).doc(recipeId).get();
    if (!doc.exists) return null;
    return Recipe.fromDocument(doc);
  }

  /// add a new recipe (returns the new document ID)
  Future<String> addRecipe(String uid, Recipe recipe) async {
    final ref = await _recipesRef(uid).add(recipe.toMap());
    return ref.id;
  }

  /// update an existing recipe
  Future<void> updateRecipe(String uid, Recipe recipe) async {
    await _recipesRef(uid).doc(recipe.id).update(recipe.toMap());
  }

  /// toggle isFavorite on a recipe
  Future<void> toggleFavorite(
      String uid, String recipeId, bool isFavorite) async {
    await _recipesRef(uid).doc(recipeId).update({'isFavorite': isFavorite});
  }

  /// delete a recipe
  Future<void> deleteRecipe(String uid, String recipeId) async {
    await _recipesRef(uid).doc(recipeId).delete();
  }

  /// add a recipe to a collection
  Future<void> addRecipeToCollection(
      String uid, String recipeId, String collectionId) async {
    await _recipesRef(uid).doc(recipeId).update({
      'collectionIds': FieldValue.arrayUnion([collectionId]),
    });
  }

  /// remove a recipe from a collection
  Future<void> removeRecipeFromCollection(
      String uid, String recipeId, String collectionId) async {
    await _recipesRef(uid).doc(recipeId).update({
      'collectionIds': FieldValue.arrayRemove([collectionId]),
    });
  }

  // Collections

  /// real-time stream of all user collections
  Stream<List<RecipeCollection>> collectionsStream(String uid) {
    return _collectionsRef(uid)
        .orderBy('createdAt', descending: false)
        .snapshots()
        .map((snap) => snap.docs.map(RecipeCollection.fromDocument).toList());
  }

  /// add a new collection (returns the new document ID)
  Future<String> addCollection(String uid, String name) async {
    final ref = await _collectionsRef(uid).add({
      'name': name,
      'createdAt': Timestamp.fromDate(DateTime.now()),
    });
    return ref.id;
  }

  /// rename a collection
  Future<void> updateCollection(
      String uid, String collectionId, String newName) async {
    await _collectionsRef(uid).doc(collectionId).update({'name': newName});
  }

  /// delete a collection (does not delete the recipes inside it)
  Future<void> deleteCollection(String uid, String collectionId) async {
    await _collectionsRef(uid).doc(collectionId).delete();
  }

  // Shopping List

  /// real-time stream of shopping list, unchecked items first
  Stream<List<ShoppingItem>> shoppingListStream(String uid) {
    return _shoppingRef(uid)
        .orderBy('isChecked', descending: false)
        .orderBy('addedAt', descending: false)
        .snapshots()
        .map((snap) => snap.docs.map(ShoppingItem.fromDocument).toList());
  }

  /// add a single item to the shopping list
  Future<void> addShoppingItem(String uid, ShoppingItem item) async {
    await _shoppingRef(uid).add(item.toMap());
  }

  /// add multiple items at once (e.g. from a recipe's ingredient list)
  Future<void> addShoppingItems(String uid, List<ShoppingItem> items) async {
    final batch = _db.batch();
    for (final item in items) {
      final ref = _shoppingRef(uid).doc();
      batch.set(ref, item.toMap());
    }
    await batch.commit();
  }

  /// toggle the checked state of an item
  Future<void> toggleShoppingItem(
      String uid, String itemId, bool isChecked) async {
    await _shoppingRef(uid).doc(itemId).update({'isChecked': isChecked});
  }

  /// update a shopping item (name, quantity, unit)
  Future<void> updateShoppingItem(String uid, ShoppingItem item) async {
    await _shoppingRef(uid).doc(item.id).update(item.toMap());
  }

  /// delete a single shopping item
  Future<void> deleteShoppingItem(String uid, String itemId) async {
    await _shoppingRef(uid).doc(itemId).delete();
  }

  /// clear all checked items from the shopping list
  Future<void> clearCheckedItems(String uid) async {
    final snap = await _shoppingRef(uid)
        .where('isChecked', isEqualTo: true)
        .get();

    final batch = _db.batch();

    for (final doc in snap.docs) {
      batch.delete(doc.reference);
    }

    await batch.commit();
  }

  /// clear the entire shopping list
  Future<void> clearShoppingList(String uid) async {
    final snap = await _shoppingRef(uid).get();
    final batch = _db.batch();
    for (final doc in snap.docs) {
      batch.delete(doc.reference);
    }
    
    await batch.commit();
  }
}
