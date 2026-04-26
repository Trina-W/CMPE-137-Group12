import 'package:flutter/material.dart';
import 'screens/home_screen.dart';
import 'models/recipe.dart';

// ============================================================
// UI TESTING MODE — no Firebase needed
// When your teammate adds you to the Firebase console,
// replace this file with main_firebase.dart
// ============================================================

void main() {
  runApp(const RecipeOrganizerApp());
}

class RecipeOrganizerApp extends StatelessWidget {
  const RecipeOrganizerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Recipe Organizer',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF4A90D9),
        ),
        useMaterial3: true,
      ),
      // Go straight to HomeScreen, no auth needed
      home: const HomeScreen(),
    );
  }
}

// ── Dummy data for UI testing ────────────────────────────────
// Use DummyData.recipes and DummyData.favorites anywhere in your screens
class DummyData {
  static final List<Recipe> recipes = [
    Recipe(
      id: '1',
      title: 'Pierogis',
      description: 'Classic Polish dumplings with potato and cheese filling.',
      cookTimeMinutes: 30,
      servings: 4,
      difficulty: 'Medium',
      ingredients: [
        Ingredient(name: 'Dough', quantity: '2', unit: 'cups'),
        Ingredient(name: 'Potato', quantity: '3', unit: ''),
        Ingredient(name: 'Cheese', quantity: '1', unit: 'cup'),
        Ingredient(name: 'Onion', quantity: '1', unit: ''),
        Ingredient(name: 'Butter', quantity: '2', unit: 'tbsp'),
      ],
      steps: [
        'Boil and mash potatoes with cheese.',
        'Mix dough and roll out thin.',
        'Cut circles and fill with potato mixture.',
        'Boil pierogis until they float.',
        'Pan fry with butter and onions.',
      ],
      isFavorite: true,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    ),
    Recipe(
      id: '2',
      title: 'Orange Chicken',
      description: 'Crispy chicken in a sweet and tangy orange sauce.',
      cookTimeMinutes: 40,
      servings: 4,
      difficulty: 'Medium',
      ingredients: [
        Ingredient(name: 'Chicken breast', quantity: '500', unit: 'g'),
        Ingredient(name: 'Orange juice', quantity: '1', unit: 'cup'),
        Ingredient(name: 'Soy sauce', quantity: '3', unit: 'tbsp'),
        Ingredient(name: 'Garlic', quantity: '3', unit: 'cloves'),
        Ingredient(name: 'Ginger', quantity: '1', unit: 'tsp'),
      ],
      steps: [
        'Cut chicken into bite-sized pieces and coat in cornstarch.',
        'Fry chicken until golden and crispy.',
        'Mix orange juice, soy sauce, garlic, and ginger.',
        'Cook sauce until thickened.',
        'Toss chicken in sauce and serve over rice.',
      ],
      isFavorite: true,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    ),
    Recipe(
      id: '3',
      title: 'Pesto Pasta',
      description: 'Simple and delicious pasta with homemade pesto.',
      cookTimeMinutes: 25,
      servings: 2,
      difficulty: 'Easy',
      ingredients: [
        Ingredient(name: 'Pesto', quantity: '1', unit: 'cup'),
        Ingredient(name: 'Pasta', quantity: '300', unit: 'g'),
        Ingredient(name: 'Salt', quantity: '2', unit: 'tsp'),
        Ingredient(name: 'Pasta water', quantity: '1', unit: 'cup'),
        Ingredient(name: 'Parmesan', quantity: '50', unit: 'g'),
      ],
      steps: [
        'Boil pasta in salted water until al dente.',
        'Reserve 1 cup pasta water before draining.',
        'Toss pasta with pesto, adding pasta water as needed.',
        'Top with parmesan and serve immediately.',
      ],
      isFavorite: false,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    ),
    Recipe(
      id: '4',
      title: 'Pizza',
      description: 'Homemade pizza with your favorite toppings.',
      cookTimeMinutes: 50,
      servings: 6,
      difficulty: 'Hard',
      ingredients: [
        Ingredient(name: 'Pizza dough', quantity: '1', unit: 'ball'),
        Ingredient(name: 'Tomato sauce', quantity: '1', unit: 'cup'),
        Ingredient(name: 'Mozzarella', quantity: '200', unit: 'g'),
        Ingredient(name: 'Toppings', quantity: '', unit: ''),
      ],
      steps: [
        'Preheat oven to 250°C.',
        'Stretch dough into a round shape.',
        'Spread sauce and add toppings.',
        'Bake for 12-15 minutes until crust is golden.',
      ],
      isFavorite: false,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    ),
  ];

  static List<Recipe> get favorites =>
      recipes.where((r) => r.isFavorite).toList();
}
