import 'package:flutter/material.dart';
import 'package:recipe_organizer/main.dart';

/// TODO: Build the full recipe list screen here.
/// Use RecipeProvider.recipesStream for the data.
/// See recipe_provider.dart for available methods.
class RecipeListScreen extends StatelessWidget {
  const RecipeListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [

            // "My Recipes" Header and "Add" Button
            Padding(
              padding: const EdgeInsets.all(16),
              
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // "My Recipes" Header
                  Text(
                    "My Recipes",
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 20, color: Color(0xFF4A90E2),),
                    
                  ),

                  // "Add" Button
                  Container(
                    width: 34,
                    height: 34,


                    decoration: BoxDecoration(
                      color: Color(0xFF4A90E2),
                      borderRadius: BorderRadius.circular(45),
                    ),

                    child: Icon(
                      Icons.add,
                      color: Colors.white,
                    ),
                  )
                ],
              ),
              
            ),

            // Search Bar
            Padding(
              padding: const EdgeInsets.all(16),
            
              child: TextField(
                decoration: InputDecoration(
                  hintText: "Search Recipes...",
                  prefixIcon: Icon(Icons.search),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(45),
                  ),
                ),
              ),
            ),


            // Recipe List - Currently DummyData for UI Testing
            Expanded(
              child: ListView.builder(
                itemCount: DummyData.recipes.length,
                itemBuilder: (context, index) {
                  final recipe = DummyData.recipes[index];

                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Color(0xFFF4F4F4),
                        borderRadius: BorderRadius.circular(15),
                      ),

                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            recipe.title,
                            style: TextStyle(
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 6,),
                          Text(
                            "${recipe.cookTimeMinutes} min | ${recipe.difficulty}",
                          )
                        ],
                      )
                    ),
                  );
                },
              ), 
            ),
          ],
        )
      ),
    );
  }
}
