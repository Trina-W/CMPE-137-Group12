import 'package:flutter/foundation.dart';
import '../models/collection.dart';
import '../services/firestore_service.dart';

/// Manages collection state (Favorites are handled by isFavorite on recipes).
/// Building the collections screen should use this provider.
class CollectionProvider extends ChangeNotifier {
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

  /// All user-defined collections, ordered by creation date
  Stream<List<RecipeCollection>> get collectionsStream {
    if (_uid == null) return const Stream.empty();
    return _firestore.collectionsStream(_uid!);
  }

  // Create
  Future<bool> createCollection(String name) async {
    if (_uid == null) return false;
    if (name.trim().isEmpty) {
      _errorMessage = 'Collection name cannot be empty.';
      notifyListeners();
      return false;
    }
    _setLoading(true);
    _clearError();
    try {
      await _firestore.addCollection(_uid!, name.trim());
      return true;
    } catch (e) {
      _errorMessage = 'Failed to create collection.';
      notifyListeners();
      return false;
    } finally {
      _setLoading(false);
    }
  }

  // Update
  Future<bool> renameCollection(String collectionId, String newName) async {
    if (_uid == null) return false;
    if (newName.trim().isEmpty) {
      _errorMessage = 'Collection name cannot be empty.';
      notifyListeners();
      return false;
    }
    _setLoading(true);
    _clearError();
    try {
      await _firestore.updateCollection(_uid!, collectionId, newName.trim());
      return true;
    } catch (e) {
      _errorMessage = 'Failed to rename collection.';
      notifyListeners();
      return false;
    } finally {
      _setLoading(false);
    }
  }

  // Delete
  Future<bool> deleteCollection(String collectionId) async {
    if (_uid == null) return false;
    _setLoading(true);
    _clearError();
    try {
      await _firestore.deleteCollection(_uid!, collectionId);
      return true;
    } catch (e) {
      _errorMessage = 'Failed to delete collection.';
      notifyListeners();
      return false;
    } finally {
      _setLoading(false);
    }
  }

  // helper functions

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  void _clearError() {
    _errorMessage = null;
  }

  void clearError() => _clearError();
}
