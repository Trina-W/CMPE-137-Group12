import 'package:flutter/foundation.dart';
import '../models/recipe.dart';
import '../services/firestore_service.dart';

/// Manages recipe state and exposes streams for the UI.
/// Teammates building recipe screens should use this provider.
class RecipeProvider extends ChangeNotifier {
  final FirestoreService _firestore = FirestoreService();

  String? _uid;
  bool _isLoading = false;
  String? _errorMessage;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  /// Call this when the user signs in so all streams use the correct uid
  void setUid(String? uid) {
    _uid = uid;
    notifyListeners();
  }

  // ── Streams (use these in StreamBuilder widgets) ──────────────────

  /// All recipes, newest first
  Stream<List<Recipe>> get recipesStream {
    if (_uid == null) return const Stream.empty();
    return _firestore.recipesStream(_uid!);
  }

  /// Favorites only
  Stream<List<Recipe>> get favoritesStream {
    if (_uid == null) return const Stream.empty();
    return _firestore.favoritesStream(_uid!);
  }

  /// Recipes belonging to a specific collection
  Stream<List<Recipe>> recipesByCollection(String collectionId) {
    if (_uid == null) return const Stream.empty();
    return _firestore.recipesByCollectionStream(_uid!, collectionId);
  }

  /// Add a new recipe
  Future<bool> addRecipe(Recipe recipe) async {
    if (_uid == null) return false;
    _setLoading(true);
    _clearError();
    try {
      await _firestore.addRecipe(_uid!, recipe);
      return true;
    } catch (e) {
      _errorMessage = 'Failed to add recipe. Please try again.';
      notifyListeners();
      return false;
    } finally {
      _setLoading(false);
    }
  }

  /// Update an existing recipe
  Future<bool> updateRecipe(Recipe recipe) async {
    if (_uid == null) return false;
    _setLoading(true);
    _clearError();
    try {
      await _firestore.updateRecipe(_uid!, recipe);
      return true;
    } catch (e) {
      _errorMessage = 'Failed to update recipe. Please try again.';
      notifyListeners();
      return false;
    } finally {
      _setLoading(false);
    }
  }

  /// Toggle favorite status
  Future<void> toggleFavorite(String recipeId, bool currentValue) async {
    if (_uid == null) return;
    await _firestore.toggleFavorite(_uid!, recipeId, !currentValue);
  }

  /// Delete a recipe
  Future<bool> deleteRecipe(String recipeId) async {
    if (_uid == null) return false;
    _setLoading(true);
    _clearError();
    try {
      await _firestore.deleteRecipe(_uid!, recipeId);
      return true;
    } catch (e) {
      _errorMessage = 'Failed to delete recipe. Please try again.';
      notifyListeners();
      return false;
    } finally {
      _setLoading(false);
    }
  }

  /// Add recipe to a collection
  Future<void> addToCollection(String recipeId, String collectionId) async {
    if (_uid == null) return;
    await _firestore.addRecipeToCollection(_uid!, recipeId, collectionId);
  }

  /// Remove recipe from a collection
  Future<void> removeFromCollection(
      String recipeId, String collectionId) async {
    if (_uid == null) return;
    await _firestore.removeRecipeFromCollection(_uid!, recipeId, collectionId);
  }

  // helpers

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  void _clearError() {
    _errorMessage = null;
  }

  void clearError() => _clearError();

}