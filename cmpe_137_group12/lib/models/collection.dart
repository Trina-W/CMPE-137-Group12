import 'package:cloud_firestore/cloud_firestore.dart';

class RecipeCollection {
  final String id;
  final String name;
  final DateTime createdAt;

  RecipeCollection({
    required this.id,
    required this.name,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() => {
    'name': name,
    'createdAt': Timestamp.fromDate(createdAt),
  };

  factory RecipeCollection.fromDocument(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return RecipeCollection(
      id: doc.id,
      name: data['name'] ?? '',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  RecipeCollection copyWith({String? name}) {
    return RecipeCollection(
      id: id,
      name: name ?? this.name,
      createdAt: createdAt,
    );
  }
}
