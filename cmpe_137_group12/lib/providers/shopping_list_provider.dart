import 'package:flutter/foundation.dart';
import '../models/shopping_item.dart';
import '../models/recipe.dart';
import '../services/firestore_service.dart';

/// Manages shopping list state.
/// Building the shopping list screen should use this provider.
class ShoppingListProvider extends ChangeNotifier {
  final FirestoreService _firestore = FirestoreService();

  String? _uid;
  bool _isLoading = false;
  String? _errorMessage;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  void setUid(String? uid) {
    _uid = uid;
    notifyListeners();
  }

  /// All shopping list items — unchecked first, then checked
  Stream<List<ShoppingItem>> get shoppingListStream {
    if (_uid == null) return const Stream.empty();
    return _firestore.shoppingListStream(_uid!);
  }

  /// Add a single item manually
  Future<bool> addItem({
    required String name,
    String quantity = '',
    String unit = '',
  }) async {
    print('=== addItem called ===');
    print('=== uid: $_uid ===');
    print('=== name: $name ===');
    if (_uid == null) return false;
    if (name.trim().isEmpty) {
      _errorMessage = 'Item name cannot be empty.';
      notifyListeners();
      return false;
    }
    _clearError();
    try {
      final item = ShoppingItem(
        id: '',
        name: name.trim(),
        quantity: quantity.trim(),
        unit: unit.trim(),
        addedAt: DateTime.now(),
      );
      await _firestore.addShoppingItem(_uid!, item);
      return true;
    } catch (e) {
      _errorMessage = 'Failed to add item.';
      notifyListeners();
      return false;
    }
  }

  /// Add all ingredients from a recipe to the shopping list
  Future<bool> addFromRecipe(Recipe recipe) async {
    if (_uid == null) return false;
    _setLoading(true);
    _clearError();
    try {
      final items = recipe.ingredients
          .map((ingredient) => ShoppingItem(
                id: '',
                name: ingredient.name,
                quantity: ingredient.quantity,
                unit: ingredient.unit,
                addedAt: DateTime.now(),
              ))
          .toList();
      await _firestore.addShoppingItems(_uid!, items);
      return true;
    } catch (e) {
      _errorMessage = 'Failed to add ingredients to shopping list.';
      notifyListeners();
      return false;
    } finally {
      _setLoading(false);
    }
  }

  /// Toggle the checked state of an item
  Future<void> toggleItem(String itemId, bool currentValue) async {
    if (_uid == null) return;
    await _firestore.toggleShoppingItem(_uid!, itemId, !currentValue);
  }

  /// Update item details
  Future<bool> updateItem(ShoppingItem item) async {
    if (_uid == null) return false;
    _clearError();
    try {
      await _firestore.updateShoppingItem(_uid!, item);
      return true;
    } catch (e) {
      _errorMessage = 'Failed to update item.';
      notifyListeners();
      return false;
    }
  }

  /// Delete a single item
  Future<void> deleteItem(String itemId) async {
    if (_uid == null) return;
    await _firestore.deleteShoppingItem(_uid!, itemId);
  }

  /// Remove all checked items
  Future<void> clearChecked() async {
    if (_uid == null) return;
    await _firestore.clearCheckedItems(_uid!);
  }

  /// Clear the entire list
  Future<void> clearAll() async {
    if (_uid == null) return;
    await _firestore.clearShoppingList(_uid!);
  }

  // Helper functions
  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  void _clearError() {
    _errorMessage = null;
  }

  void clearError() => _clearError();
}
