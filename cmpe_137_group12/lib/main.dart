import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';
import 'firebase_options.dart';

import 'providers/auth_provider.dart';
import 'providers/recipe_provider.dart';
import 'providers/collection_provider.dart';
import 'providers/shopping_list_provider.dart';
import 'screens/auth/login_screen.dart';
import 'screens/home_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const RecipeOrganizerApp());
}

class RecipeOrganizerApp extends StatelessWidget {
  const RecipeOrganizerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => RecipeProvider()),
        ChangeNotifierProvider(create: (_) => CollectionProvider()),
        ChangeNotifierProvider(create: (_) => ShoppingListProvider()),
      ],
      child: Consumer<AuthProvider>(
        builder: (context, auth, child) {
          // Defer setUid calls until after the current build frame completes
          WidgetsBinding.instance.addPostFrameCallback((_) {
            final uid = auth.uid;
            context.read<RecipeProvider>().setUid(uid);
            context.read<CollectionProvider>().setUid(uid);
            context.read<ShoppingListProvider>().setUid(uid);
          });
          return child!;
        },
        child: MaterialApp(
          title: 'Recipe Organizer',
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFF4A90D9),
            ),
            useMaterial3: true,
          ),
          home: const AuthGate(),
        ),
      ),
    );
  }
}

// Watches auth state and sends user to the right screen automatically
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    switch (auth.status) {
      case AuthStatus.authenticated:
        return const HomeScreen();
      case AuthStatus.unauthenticated:
        return const LoginScreen();
      case AuthStatus.unknown:
        // Firebase is still resolving auth state
        return const Scaffold(
          body: Center(child: CircularProgressIndicator()),
        );
    }
  }
}
