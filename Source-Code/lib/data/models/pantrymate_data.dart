import 'meal_plan_entry.dart';
import 'pantry_entry.dart';
import 'recipe_entry.dart';

/// Aggregate snapshot of all user data stored on device.
class PantryMateData {
  const PantryMateData({
    required this.pantry,
    required this.groceries,
    required this.mealPlans,
    this.recipes = const [],
  });

  const PantryMateData.empty()
      : pantry = const [],
        groceries = const [],
        mealPlans = const [],
        recipes = const [];

  final List<PantryEntry> pantry;
  final List<PantryEntry> groceries;
  final List<MealPlanEntry> mealPlans;
  final List<RecipeEntry> recipes;

  PantryMateData copyWith({
    List<PantryEntry>? pantry,
    List<PantryEntry>? groceries,
    List<MealPlanEntry>? mealPlans,
    List<RecipeEntry>? recipes,
  }) =>
      PantryMateData(
        pantry: pantry ?? this.pantry,
        groceries: groceries ?? this.groceries,
        mealPlans: mealPlans ?? this.mealPlans,
        recipes: recipes ?? this.recipes,
      );

  Map<String, Object?> toJson() => {
        'pantry': pantry.map((entry) => entry.toJson()).toList(),
        'groceries': groceries.map((entry) => entry.toJson()).toList(),
        'mealPlans': mealPlans.map((entry) => entry.toJson()).toList(),
        'recipes': recipes.map((entry) => entry.toJson()).toList(),
      };

  factory PantryMateData.fromJson(Object? decoded) {
    if (decoded is! Map) {
      throw const FormatException('PantryMate local data is invalid.');
    }
    final data = Map<String, Object?>.from(decoded);
    final pantryData = data['pantry'];
    final groceriesData = data['groceries'];
    final mealPlansData = data['mealPlans'];
    final recipesData = data['recipes'];
    if (pantryData is! List ||
        groceriesData is! List ||
        (mealPlansData != null && mealPlansData is! List) ||
        (recipesData != null && recipesData is! List)) {
      throw const FormatException('PantryMate local data is incomplete.');
    }
    return PantryMateData(
      pantry: pantryData.map(PantryEntry.fromJson).toList(),
      groceries: groceriesData.map(PantryEntry.fromJson).toList(),
      mealPlans: mealPlansData == null
          ? const []
          : mealPlansData.map(MealPlanEntry.fromJson).toList(),
      recipes: recipesData == null
          ? const []
          : recipesData.map(RecipeEntry.fromJson).toList(),
    );
  }
}
