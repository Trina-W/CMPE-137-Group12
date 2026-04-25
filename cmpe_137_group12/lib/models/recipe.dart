import 'package:cloud_firestore/cloud_firestore.dart';

class Ingredient {
  final String name;
  final String quantity;
  final String unit;

  Ingredient({
    required this.name,
    required this.quantity,
    this.unit = '',
  });

  Map<String, dynamic> toMap() => {
    'name': name,
    'quantity': quantity,
    'unit': unit,
  };

  factory Ingredient.fromMap(Map<String, dynamic> map) => Ingredient(
    name: map['name'] ?? '',
    quantity: map['quantity'] ?? '',
    unit: map['unit'] ?? '',
  );

}

class Recipe {
  final String id;
  final String title;
  final String description;
  final int cookTimeMinutes;
  final int servings;
  final String difficulty; // 'Easy', 'Medium', 'Hard', might want to rework idk yet
  final List<Ingredient> ingredients;
  final List<String> steps;
  final String? imageUrl;
  final bool isFavorite;
  final List<String> collectionIds;
  final DateTime createdAt;
  final DateTime updatedAt;

  Recipe({
    required this.id,
    required this.title,
    this.description = '',
    this.cookTimeMinutes = 0,
    this.servings = 1,
    this.difficulty = 'Easy',
    required this.ingredients,
    required this.steps,
    this.imageUrl,
    this.isFavorite = false,
    this.collectionIds = const [],
    required this.createdAt,
    required this.updatedAt,

  });

  /// converts to Firestore map
  Map<String, dynamic> toMap() => {
        'title': title,
        'description': description,
        'cookTimeMinutes': cookTimeMinutes,
        'servings': servings,
        'difficulty': difficulty,
        'ingredients': ingredients.map((i) => i.toMap()).toList(),
        'steps': steps,
        'imageUrl': imageUrl,
        'isFavorite': isFavorite,
        'collectionIds': collectionIds,
        'createdAt': Timestamp.fromDate(createdAt),
        'updatedAt': Timestamp.fromDate(updatedAt),
      };

  // creates from Firestore document
  factory Recipe.fromDocument(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Recipe(
      id: doc.id,
      title: data['title'] ?? '',
      description: data['description'] ?? '',
      cookTimeMinutes: data['cookTimeMinutes'] ?? 0,
      servings: data['servings'] ?? 1,
      difficulty: data['difficulty'] ?? 'Easy',
      ingredients: (data['ingredients'] as List<dynamic>? ?? [])
        .map((i) => Ingredient.fromMap(i as Map<String, dynamic>))
        .toList(),
      steps: List<String>.from(data['steps'] ?? []),
      imageUrl: data['imageUrl'],
      isFavorite: data['isFavorite'] ?? false,
      collectionIds: List<String>.from(data['collectionIds'] ?? []),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),

    );
  }

  /// copy w/ updated fields
  Recipe copyWith({
    String? title,
    String? description,
    int? cookTimeMinutes,
    int? servings,
    String? difficulty,
    List<Ingredient>? ingredients,
    List<String>? steps,
    String? imageUrl,
    bool? isFavorite,
    List<String>? collectionIds,

  }) {
    return Recipe(
      id: id,
      title: title ?? this.title,
      description: description ?? this.description,
      cookTimeMinutes: cookTimeMinutes ?? this.cookTimeMinutes,
      servings: servings ?? this.servings,
      difficulty: difficulty ?? this.difficulty,
      ingredients: ingredients ?? this.ingredients,
      steps: steps ?? this.steps,
      imageUrl: imageUrl ?? this.imageUrl,
      isFavorite: isFavorite ?? this.isFavorite,
      collectionIds: collectionIds ?? this.collectionIds,
      createdAt: createdAt,
      updatedAt: DateTime.now(),
    );

  }
}
