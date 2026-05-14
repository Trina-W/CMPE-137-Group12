import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';
import 'package:provider/provider.dart';
import 'dart:async';

import 'package:recipe_organizer/models/shopping_item.dart';
import 'package:recipe_organizer/models/recipe.dart';
import 'package:recipe_organizer/providers/shopping_list_provider.dart';
import 'package:recipe_organizer/screens/shopping/shopping_list_screen.dart';
import 'package:firebase_core/firebase_core.dart';

// Run: flutter pub run build_runner build
// to generate shopping_list_test.mocks.dart
@GenerateMocks([ShoppingListProvider])
import 'shopping_list_test.mocks.dart';

// ── Helpers ──────────────────────────────────────────────────────────────────

ShoppingItem _makeItem({
  String id = '1',
  String name = 'Milk',
  String quantity = '2',
  String unit = 'cups',
  bool isChecked = false,
}) =>
    ShoppingItem(
      id: id,
      name: name,
      quantity: quantity,
      unit: unit,
      isChecked: isChecked,
      addedAt: DateTime(2024),
    );

/// Wraps the screen with a mock provider for widget tests.
Widget _buildTestWidget(MockShoppingListProvider mockProvider) {
  return MaterialApp(
    home: Scaffold(
      body: ChangeNotifierProvider<ShoppingListProvider>.value(
        value: mockProvider,
        child: const ShoppingListScreen(),
      ),
    ),
  );
}

// ── Unit tests: ShoppingListProvider ────────────────────────────────────────

void main() {
  group('ShoppingListProvider — unit tests', () {
    late ShoppingListProvider provider;

    setUpAll(() async {
      TestWidgetsFlutterBinding.ensureInitialized();
      try {
        await Firebase.initializeApp(
          options: const FirebaseOptions(
            apiKey: 'test',
            appId: 'test',
            messagingSenderId: 'test',
            projectId: 'test',
          ),
        );
      } catch (_) {
        // Already initialized, safe to ignore
      }
    });

    setUp(() {
      provider = ShoppingListProvider();
    });

    test('shoppingListStream returns empty stream when uid is null', () {
      expect(provider.shoppingListStream, emitsInOrder([]));
    });

    test('addItem returns false and sets error when uid is null', () async {
      final result = await provider.addItem(name: 'Eggs');
      expect(result, isFalse);
    });

    test('addItem returns false when name is empty', () async {
      provider.setUid('test-uid');
      final result = await provider.addItem(name: '   ');
      expect(result, isFalse);
      expect(provider.errorMessage, isNotNull);
    });

    test('addFromRecipe returns false when uid is null', () async {
      final recipe = Recipe(
        id: 'r1',
        title: 'Test Recipe',
        ingredients: [
          Ingredient(name: 'Flour', quantity: '2', unit: 'cups'),
        ],
        steps: ['Mix'],
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
      final result = await provider.addFromRecipe(recipe);
      expect(result, isFalse);
    });

    test('setUid notifies listeners', () {
      var notified = false;
      provider.addListener(() => notified = true);
      provider.setUid('abc123');
      expect(notified, isTrue);
    });

    test('clearError clears errorMessage', () async {
      provider.setUid('uid');
      await provider.addItem(name: ''); // triggers an error
      expect(provider.errorMessage, isNotNull);
      provider.clearError();
      expect(provider.errorMessage, isNull);
    });

    test('isLoading starts as false', () {
      expect(provider.isLoading, isFalse);
    });
  });

  // ── Widget tests: ShoppingListScreen ──────────────────────────────────────

  group('ShoppingListScreen — widget tests', () {
    late MockShoppingListProvider mockProvider;

    setUp(() {
      mockProvider = MockShoppingListProvider();
      // Default stubs
      when(mockProvider.isLoading).thenReturn(false);
      when(mockProvider.errorMessage).thenReturn(null);
    });

    testWidgets('shows empty state when list is empty', (tester) async {
      when(mockProvider.shoppingListStream).thenAnswer((_) => Stream.value([]));

      await tester.pumpWidget(_buildTestWidget(mockProvider));
      await tester.pump();

      expect(find.text('Your list is empty'), findsOneWidget);
      expect(find.text('Add Item'), findsOneWidget);
    });

    testWidgets('shows items from stream', (tester) async {
      final items = [
        _makeItem(id: '1', name: 'Milk', quantity: '2', unit: 'cups'),
        _makeItem(id: '2', name: 'Eggs', quantity: '6', unit: ''),
      ];
      when(mockProvider.shoppingListStream)
          .thenAnswer((_) => Stream.value(items));

      await tester.pumpWidget(_buildTestWidget(mockProvider));
      await tester.pump();

      expect(find.text('Milk'), findsOneWidget);
      expect(find.text('Eggs'), findsOneWidget);
      expect(find.text('2 cups'), findsOneWidget);
    });

    testWidgets('checked items appear in checked section', (tester) async {
      final items = [
        _makeItem(id: '1', name: 'Bread', isChecked: false),
        _makeItem(id: '2', name: 'Butter', isChecked: true),
      ];
      when(mockProvider.shoppingListStream)
          .thenAnswer((_) => Stream.value(items));

      await tester.pumpWidget(_buildTestWidget(mockProvider));
      await tester.pump();

      expect(find.text('Items (1)'), findsOneWidget);
      expect(find.text('Checked (1)'), findsOneWidget);
      expect(find.text('Bread'), findsOneWidget);
      expect(find.text('Butter'), findsOneWidget);
    });

    testWidgets('tapping checkbox calls toggleItem', (tester) async {
      final item = _makeItem(id: '1', name: 'Milk', isChecked: false);
      when(mockProvider.shoppingListStream)
          .thenAnswer((_) => Stream.value([item]));
      when(mockProvider.toggleItem(any, any)).thenAnswer((_) async {});

      await tester.pumpWidget(_buildTestWidget(mockProvider));
      await tester.pump();

      await tester.tap(find.byType(Checkbox));
      await tester.pump();

      verify(mockProvider.toggleItem('1', false)).called(1);
    });

    testWidgets('tapping delete calls deleteItem', (tester) async {
      final item = _makeItem(id: '1', name: 'Milk');
      when(mockProvider.shoppingListStream)
          .thenAnswer((_) => Stream.value([item]));
      when(mockProvider.deleteItem(any)).thenAnswer((_) async {});

      await tester.pumpWidget(_buildTestWidget(mockProvider));
      await tester.pump();

      await tester.tap(find.byIcon(Icons.delete_outline));
      await tester.pump();

      verify(mockProvider.deleteItem('1')).called(1);
    });

    testWidgets('FAB opens add item dialog', (tester) async {
      when(mockProvider.shoppingListStream).thenAnswer((_) => Stream.value([]));

      await tester.pumpWidget(_buildTestWidget(mockProvider));
      await tester.pump();

      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();

      expect(find.text('Add Item'), findsWidgets);
      expect(find.widgetWithText(TextField, 'Item name *'), findsOneWidget);
    });

    testWidgets('add dialog calls addItem with correct values', (tester) async {
      when(mockProvider.shoppingListStream).thenAnswer((_) => Stream.value([]));
      when(mockProvider.addItem(
              name: anyNamed('name'),
              quantity: anyNamed('quantity'),
              unit: anyNamed('unit')))
          .thenAnswer((_) async => true);

      await tester.pumpWidget(_buildTestWidget(mockProvider));
      await tester.pump();

      // Open dialog
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();

      // Fill in fields
      await tester.enterText(
          find.widgetWithText(TextField, 'Item name *'), 'Cheese');
      await tester.enterText(find.widgetWithText(TextField, 'Quantity'), '200');
      await tester.enterText(find.widgetWithText(TextField, 'Unit'), 'g');

      // Tap Add
      await tester.tap(find.widgetWithText(FilledButton, 'Add'));
      await tester.pumpAndSettle();

      verify(mockProvider.addItem(name: 'Cheese', quantity: '200', unit: 'g'))
          .called(1);
    });

    testWidgets('clear checked button shows confirmation dialog',
        (tester) async {
      final items = [
        _makeItem(id: '1', name: 'Done Item', isChecked: true),
      ];
      when(mockProvider.shoppingListStream)
          .thenAnswer((_) => Stream.value(items));
      when(mockProvider.clearChecked()).thenAnswer((_) async {});

      await tester.pumpWidget(_buildTestWidget(mockProvider));
      await tester.pump();

      await tester.tap(find.text('Clear all'));
      await tester.pumpAndSettle();

      expect(find.text('Clear Checked Items'), findsOneWidget);

      await tester.tap(find.widgetWithText(FilledButton, 'Clear'));
      await tester.pumpAndSettle();

      verify(mockProvider.clearChecked()).called(1);
    });

    testWidgets('shows loading spinner when waiting for stream',
        (tester) async {
      // Use a StreamController that never emits — simulates waiting state
      final controller = StreamController<List<ShoppingItem>>();
      when(mockProvider.shoppingListStream)
          .thenAnswer((_) => controller.stream);

      await tester.pumpWidget(_buildTestWidget(mockProvider));
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      // Always close the controller to avoid pending timer errors
      await controller.close();
    });
  });
}
