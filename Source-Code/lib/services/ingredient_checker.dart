import 'package:pantrymate/data/models/meal_plan_entry.dart';
import 'package:pantrymate/data/models/pantry_entry.dart';
import 'package:pantrymate/data/models/recipe_entry.dart';

/// Availability status when comparing a recipe ingredient to pantry stock.
enum IngredientAvailability { available, insufficient, missing }

/// Comparison outcome for a single recipe ingredient.
class IngredientCheckResult {
  const IngredientCheckResult({
    required this.ingredient,
    required this.availability,
    this.matchingPantryItem,
    this.pantryQuantity,
    this.missingQuantity,
  });

  final RecipeIngredient ingredient;
  final IngredientAvailability availability;
  final PantryEntry? matchingPantryItem;
  final double? pantryQuantity;
  final double? missingQuantity;

  bool get needsToBuy => availability != IngredientAvailability.available;

  String get formattedMissingQuantity {
    final value = missingQuantity;
    if (value == null) return ingredient.quantity;
    return _formatNumber(value);
  }

  String get statusLabel {
    switch (availability) {
      case IngredientAvailability.available:
        return 'In pantry';
      case IngredientAvailability.insufficient:
        final unit = ingredient.unit.trim();
        final qty = formattedMissingQuantity;
        return unit.isEmpty ? 'Need $qty more' : 'Need $qty $unit more';
      case IngredientAvailability.missing:
        return 'Missing';
    }
  }
}

/// Aggregate availability check for all ingredients in a recipe.
class RecipeCheckSummary {
  const RecipeCheckSummary({required this.results});

  final List<IngredientCheckResult> results;

  List<IngredientCheckResult> get missingResults =>
      results.where((item) => item.needsToBuy).toList();

  int get missingCount => missingResults.length;

  int get availableCount =>
      results.where((item) => !item.needsToBuy).length;

  bool get isReadyToCook => results.isNotEmpty && missingCount == 0;
}

/// Outcome of checking whether a grocery item might be a duplicate purchase.
class DuplicateCheckResult {
  const DuplicateCheckResult({
    this.pantryMatches = const [],
    this.shoppingMatches = const [],
  });

  final List<PantryEntry> pantryMatches;
  final List<PantryEntry> shoppingMatches;

  bool get hasPantryMatch => pantryMatches.isNotEmpty;
  bool get hasShoppingMatch => shoppingMatches.isNotEmpty;
  bool get hasAnyWarning => hasPantryMatch || hasShoppingMatch;
}

/// Summary returned after generating shopping list entries automatically.
class AutoListResult {
  const AutoListResult({
    required this.addedCount,
    required this.fromMealsCount,
    required this.fromLowStockCount,
  });

  final int addedCount;
  final int fromMealsCount;
  final int fromLowStockCount;
}

/// Compares recipe ingredients against available pantry inventory and builds
/// deduplicated shopping list suggestions from planned meals and low stock.
abstract final class IngredientChecker {
  static String normalizeName(String name) => name.trim().toLowerCase();

  /// Returns true if two ingredient/item names match ignoring case and basic
  /// singular/plural endings (e.g. egg/eggs, tomato/tomatoes).
  static bool namesMatch(String a, String b) => _namesMatch(a, b);

  static bool _namesMatch(String a, String b) {
    final na = normalizeName(a);
    final nb = normalizeName(b);
    if (na.isEmpty || nb.isEmpty) return false;
    if (na == nb) return true;
    // Basic singular/plural matching (e.g. egg/eggs, tomato/tomatoes).
    if ('${na}s' == nb || '${nb}s' == na) return true;
    if ('${na}es' == nb || '${nb}es' == na) return true;
    return false;
  }

  static double? _parseNumeric(String raw) {
    final match = RegExp(r'^\d+(\.\d+)?').firstMatch(raw.trim());
    if (match == null) return null;
    return double.tryParse(match.group(0)!);
  }

  static bool _unitsCompatible(String a, String b) {
    final ua = a.trim().toLowerCase();
    final ub = b.trim().toLowerCase();
    return ua.isEmpty || ub.isEmpty || ua == ub;
  }

  static RecipeCheckSummary checkRecipe(
    RecipeEntry recipe,
    List<PantryEntry> pantry,
  ) {
    final results = recipe.ingredients.map((ingredient) {
      final matches = pantry
          .where(
            (item) =>
                item.isAvailable && _namesMatch(item.name, ingredient.name),
          )
          .toList();

      if (matches.isEmpty) {
        return IngredientCheckResult(
          ingredient: ingredient,
          availability: IngredientAvailability.missing,
          missingQuantity: _parseNumeric(ingredient.quantity),
        );
      }

      final requiredQty = _parseNumeric(ingredient.quantity);
      final compatibleMatches = matches
          .where((item) => _unitsCompatible(item.unit, ingredient.unit))
          .toList();

      if (requiredQty == null || compatibleMatches.isEmpty) {
        return IngredientCheckResult(
          ingredient: ingredient,
          availability: IngredientAvailability.available,
          matchingPantryItem: matches.first,
        );
      }

      double totalAvailable = 0;
      var hasNumeric = false;
      for (final item in compatibleMatches) {
        final parsed = item.numericQuantity;
        if (parsed != null) {
          totalAvailable += parsed;
          hasNumeric = true;
        }
      }

      if (!hasNumeric || totalAvailable >= requiredQty) {
        return IngredientCheckResult(
          ingredient: ingredient,
          availability: IngredientAvailability.available,
          matchingPantryItem: compatibleMatches.first,
          pantryQuantity: hasNumeric ? totalAvailable : null,
        );
      }

      return IngredientCheckResult(
        ingredient: ingredient,
        availability: IngredientAvailability.insufficient,
        matchingPantryItem: compatibleMatches.first,
        pantryQuantity: totalAvailable,
        missingQuantity: requiredQty - totalAvailable,
      );
    }).toList();

    return RecipeCheckSummary(results: results);
  }

  /// Resolves a planned meal to its linked recipe (by id, then exact title).
  static RecipeEntry? resolveMealRecipe(
    MealPlanEntry meal,
    List<RecipeEntry> recipes,
  ) {
    if (meal.recipeId != null) {
      for (final recipe in recipes) {
        if (recipe.id == meal.recipeId) return recipe;
      }
    }
    final mealTitle = normalizeName(meal.title);
    for (final recipe in recipes) {
      if (normalizeName(recipe.title) == mealTitle) return recipe;
    }
    return null;
  }

  /// Checks available pantry items and active shopping list entries for
  /// potential duplicate purchases before adding or updating a grocery item.
  static DuplicateCheckResult checkDuplicatePurchase({
    required String itemName,
    required List<PantryEntry> pantry,
    required List<PantryEntry> groceries,
    String? excludeShoppingId,
  }) {
    final normalized = normalizeName(itemName);
    if (normalized.isEmpty) {
      return const DuplicateCheckResult();
    }

    final pantryMatches = pantry
        .where((item) => item.isAvailable && _namesMatch(item.name, normalized))
        .toList();

    final shoppingMatches = groceries
        .where(
          (item) =>
              !item.isChecked &&
              item.id != excludeShoppingId &&
              _namesMatch(item.name, normalized),
        )
        .toList();

    return DuplicateCheckResult(
      pantryMatches: pantryMatches,
      shoppingMatches: shoppingMatches,
    );
  }

  /// Builds new shopping list entries from missing ingredients of planned meals
  /// and low-stock / out-of-stock pantry items without duplicating active items.
  static ({List<PantryEntry> additions, int fromMeals, int fromLowStock})
      buildAutoShoppingAdditions({
    required List<MealPlanEntry> mealPlans,
    required List<RecipeEntry> recipes,
    required List<PantryEntry> pantry,
    required List<PantryEntry> groceries,
    required int lowStockThreshold,
    DateTime? now,
  }) {
    final timestamp = now ?? DateTime.now();
    final existingActiveNames = <String>[
      for (final item in groceries)
        if (!item.isChecked) item.name,
    ];

    bool alreadyListed(String name) =>
        existingActiveNames.any((existing) => _namesMatch(existing, name));

    final aggregated = <String, _PendingAddition>{};
    var fromMeals = 0;
    var fromLowStock = 0;

    // 1. Missing or insufficient ingredients from scheduled meal plans.
    for (final meal in mealPlans) {
      final recipe = resolveMealRecipe(meal, recipes);
      if (recipe == null) continue;
      final summary = checkRecipe(recipe, pantry);
      for (final check in summary.missingResults) {
        final name = check.ingredient.name.trim();
        if (name.isEmpty || alreadyListed(name)) continue;

        final unit = check.ingredient.unit.trim();
        final qtyNum = check.missingQuantity ??
            _parseNumeric(check.ingredient.quantity) ??
            1.0;
        final key = normalizeName(name);
        final existing = aggregated[key];

        if (existing != null && _unitsCompatible(existing.unit, unit)) {
          existing.quantity += qtyNum;
        } else if (existing == null) {
          aggregated[key] = _PendingAddition(
            name: name,
            quantity: qtyNum,
            unit: unit,
            category: 'Pantry',
            source: 'Meal plan',
          );
          fromMeals++;
        }
      }
    }

    // 2. Out-of-stock and low-stock pantry items.
    for (final item in pantry) {
      if (!item.isOutOfStock && !item.isLowStock(lowStockThreshold)) continue;
      if (alreadyListed(item.name)) continue;
      final key = normalizeName(item.name);
      if (aggregated.containsKey(key)) continue;

      aggregated[key] = _PendingAddition(
        name: item.name,
        quantity: 1.0,
        unit: item.unit,
        category: item.category,
        source: 'Low stock',
      );
      fromLowStock++;
    }

    final additions = <PantryEntry>[];
    var idx = 0;
    for (final pending in aggregated.values) {
      additions.add(
        PantryEntry(
          id: '${timestamp.microsecondsSinceEpoch}_auto_${idx++}',
          name: pending.name,
          quantity: _formatNumber(pending.quantity),
          unit: pending.unit,
          category: pending.category,
          isChecked: false,
          source: pending.source,
          createdAt: timestamp,
        ),
      );
    }

    return (
      additions: additions,
      fromMeals: fromMeals,
      fromLowStock: fromLowStock,
    );
  }
}

class _PendingAddition {
  _PendingAddition({
    required this.name,
    required this.quantity,
    required this.unit,
    required this.category,
    required this.source,
  });

  final String name;
  double quantity;
  final String unit;
  final String category;
  final String source;
}

String _formatNumber(double value) {
  final rounded = value < 0 ? 0.0 : value;
  if (rounded == rounded.roundToDouble()) {
    return rounded.toInt().toString();
  }
  return rounded.toStringAsFixed(1);
}
