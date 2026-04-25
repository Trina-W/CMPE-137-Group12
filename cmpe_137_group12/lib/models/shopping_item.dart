import 'package:cloud_firestore/cloud_firestore.dart';

class ShoppingItem {
  final String id;
  final String name;
  final String quantity;
  final String unit;
  final bool isChecked;
  final DateTime addedAt;

  ShoppingItem({
    required this.id,
    required this.name,
    this.quantity = '',
    this.unit = '',
    this.isChecked = false,
    required this.addedAt,
    
  });

  Map<String, dynamic> toMap() => {
        'name': name,
        'quantity': quantity,
        'unit': unit,
        'isChecked': isChecked,
        'addedAt': Timestamp.fromDate(addedAt),
      };

  factory ShoppingItem.fromDocument(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return ShoppingItem(
      id: doc.id,
      name: data['name'] ?? '',
      quantity: data['quantity'] ?? '',
      unit: data['unit'] ?? '',
      isChecked: data['isChecked'] ?? false,
      addedAt: (data['addedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  ShoppingItem copyWith({
    String? name,
    String? quantity,
    String? unit,
    bool? isChecked,
  }) {
    return ShoppingItem(
      id: id,
      name: name ?? this.name,
      quantity: quantity ?? this.quantity,
      unit: unit ?? this.unit,
      isChecked: isChecked ?? this.isChecked,
      addedAt: addedAt,
    );
  }
}
