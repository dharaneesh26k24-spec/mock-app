import 'package:flutter_test/flutter_test.dart';
import 'package:pantrymate/data/models/meal_plan_entry.dart';
import 'package:pantrymate/data/models/pantry_entry.dart';
import 'package:pantrymate/data/models/pantrymate_data.dart';
import 'package:pantrymate/data/models/recipe_entry.dart';
import 'package:pantrymate/services/backup_service.dart';
import 'package:pantrymate/services/ingredient_checker.dart';

void main() {
  group('Inventory tracking & expiry', () {
    test('adjusts quantities and detects low/out-of-stock states', () {
      const milk = PantryEntry(
        id: '1',
        name: 'Milk',
        quantity: '3',
        unit: 'L',
        category: 'Dairy',
        isChecked: false,
      );

      expect(milk.isAvailable, isTrue);
      expect(milk.isLowStock(2), isFalse);

      final two = milk.adjustQuantity(-1);
      expect(two.quantity, '2');
      expect(two.quantityLabel, '2 L');
      expect(two.isLowStock(2), isTrue);

      final zero = two.adjustQuantity(-5);
      expect(zero.quantity, '0');
      expect(zero.isOutOfStock, isTrue);
      expect(zero.isAvailable, isFalse);
      expect(zero.isLowStock(2), isFalse);
    });

    test('computes expiry status and human-readable alerts', () {
      final now = DateTime(2026, 6, 10, 12);
      final expired = PantryEntry(
        id: 'e1',
        name: 'Cream',
        quantity: '1',
        unit: 'can',
        category: 'Dairy',
        isChecked: false,
        expiresAt: DateTime(2026, 6, 8),
      );
      final tomorrow = expired.copyWith(expiresAt: DateTime(2026, 6, 11));
      final fresh = expired.copyWith(expiresAt: DateTime(2026, 6, 20));
      final none = expired.copyWith(clearExpiry: true);

      expect(expired.expiryStatus(warningDays: 3, now: now),
          ExpiryStatus.expired);
      expect(expired.expiryAlertLabel(warningDays: 3, now: now),
          'Expired 2d ago');

      expect(tomorrow.expiryStatus(warningDays: 3, now: now),
          ExpiryStatus.expiringSoon);
      expect(tomorrow.expiryAlertLabel(warningDays: 3, now: now),
          'Expires tomorrow');

      expect(fresh.expiryStatus(warningDays: 3, now: now), ExpiryStatus.fresh);
      expect(fresh.expiryAlertLabel(warningDays: 3, now: now), isNull);

      expect(none.expiryStatus(warningDays: 3, now: now), ExpiryStatus.none);
    });
  });

  group('Duplicate purchase detection', () {
    test('detects singular/plural pantry and shopping duplicates', () {
      const pantry = [
        PantryEntry(
          id: 'p1',
          name: 'Tomato',
          quantity: '4',
          unit: 'pcs',
          category: 'Produce',
          isChecked: false,
        ),
        PantryEntry(
          id: 'p2',
          name: 'Sugar',
          quantity: '0',
          unit: 'kg',
          category: 'Pantry',
          isChecked: false,
        ),
      ];
      const groceries = [
        PantryEntry(
          id: 'g1',
          name: 'Olive oil',
          quantity: '1',
          unit: 'bottle',
          category: 'Pantry',
          isChecked: false,
        ),
      ];

      final tomatoCheck = IngredientChecker.checkDuplicatePurchase(
        itemName: 'tomatoes',
        pantry: pantry,
        groceries: groceries,
      );
      expect(tomatoCheck.hasPantryMatch, isTrue);
      expect(tomatoCheck.hasShoppingMatch, isFalse);

      // Out-of-stock pantry items do not trigger pantry duplicate warnings.
      final sugarCheck = IngredientChecker.checkDuplicatePurchase(
        itemName: 'sugar',
        pantry: pantry,
        groceries: groceries,
      );
      expect(sugarCheck.hasPantryMatch, isFalse);

      // Editing an existing shopping item excludes itself.
      final editSelf = IngredientChecker.checkDuplicatePurchase(
        itemName: 'Olive oil',
        pantry: pantry,
        groceries: groceries,
        excludeShoppingId: 'g1',
      );
      expect(editSelf.hasShoppingMatch, isFalse);

      final addDuplicate = IngredientChecker.checkDuplicatePurchase(
        itemName: 'olive oil',
        pantry: pantry,
        groceries: groceries,
      );
      expect(addDuplicate.hasShoppingMatch, isTrue);
    });
  });

  group('Ingredient checking & automatic shopping list', () {
    test('aggregates missing meal ingredients and low-stock items without duplicates',
        () {
      const pantry = [
        PantryEntry(
          id: 'p1',
          name: 'Pasta',
          quantity: '100',
          unit: 'g',
          category: 'Pantry',
          isChecked: false,
        ),
        PantryEntry(
          id: 'p2',
          name: 'Eggs',
          quantity: '1',
          unit: 'dozen',
          category: 'Dairy',
          isChecked: false,
        ),
      ];
      const recipes = [
        RecipeEntry(
          id: 'r1',
          title: 'Pasta night',
          category: 'Dinner',
          ingredients: [
            RecipeIngredient(name: 'Pasta', quantity: '250', unit: 'g'),
            RecipeIngredient(name: 'Basil', quantity: '1', unit: 'bunch'),
          ],
          instructions: 'Cook and serve.',
        ),
        RecipeEntry(
          id: 'r2',
          title: 'Herb pasta',
          category: 'Lunch',
          ingredients: [
            RecipeIngredient(name: 'Basil', quantity: '2', unit: 'bunch'),
          ],
          instructions: 'Toss with oil.',
        ),
      ];
      final mealPlans = [
        MealPlanEntry(
          id: 'm1',
          title: 'Pasta night',
          mealType: 'Dinner',
          plannedDate: DateTime(2026, 6, 10),
          recipeId: 'r1',
        ),
        MealPlanEntry(
          id: 'm2',
          title: 'Herb pasta',
          mealType: 'Lunch',
          plannedDate: DateTime(2026, 6, 11),
          recipeId: 'r2',
        ),
      ];

      final summary = IngredientChecker.checkRecipe(recipes.first, pantry);
      expect(summary.missingCount, 2);
      expect(summary.results.first.statusLabel, 'Need 150 g more');
      expect(summary.results.last.statusLabel, 'Missing');

      final plan = IngredientChecker.buildAutoShoppingAdditions(
        mealPlans: mealPlans,
        recipes: recipes,
        pantry: pantry,
        groceries: const [],
        lowStockThreshold: 2,
      );

      expect(plan.fromMeals, 2); // Pasta (shortfall) + Basil (merged 1+2=3)
      expect(plan.fromLowStock, 1); // Eggs
      final basil = plan.additions.firstWhere((e) => e.name == 'Basil');
      expect(basil.quantity, '3');
      final pasta = plan.additions.firstWhere((e) => e.name == 'Pasta');
      expect(pasta.quantity, '150');
      expect(pasta.source, 'Meal plan');
      final eggs = plan.additions.firstWhere((e) => e.name == 'Eggs');
      expect(eggs.source, 'Low stock');
    });
  });

  group('BackupService & data serialization', () {
    test('encodes, parses, validates, and merges backups cleanly', () {
      final initial = PantryMateData(
        pantry: const [
          PantryEntry(
            id: 'p1',
            name: 'Oats',
            quantity: '1',
            unit: 'kg',
            category: 'Pantry',
            isChecked: false,
          ),
        ],
        groceries: const [
          PantryEntry(
            id: 'g1',
            name: 'Apples',
            quantity: '6',
            unit: 'pcs',
            category: 'Produce',
            isChecked: false,
          ),
        ],
        recipes: const [
          RecipeEntry(
            id: 'r1',
            title: 'Oatmeal',
            category: 'Breakfast',
            ingredients: [
              RecipeIngredient(name: 'Oats', quantity: '1', unit: 'cup'),
            ],
            instructions: 'Boil gently.',
          ),
        ],
        mealPlans: [
          MealPlanEntry(
            id: 'm1',
            title: 'Oatmeal',
            mealType: 'Breakfast',
            plannedDate: DateTime(2026, 6, 10),
            recipeId: 'r1',
          ),
        ],
      );

      final encoded = BackupService.encode(
        data: initial,
        preferences: const BackupPreferences(
          preferredUnit: 'kg',
          lowStockThreshold: 3,
          expiryWarningDays: 5,
          lowStockAlertsEnabled: true,
          expiryAlertsEnabled: false,
        ),
        exportedAt: DateTime(2026, 6, 10, 9, 30),
      );

      final parsed = BackupService.parse(encoded);
      expect(parsed.totalRecords, 4);
      expect(parsed.preferences.preferredUnit, 'kg');
      expect(parsed.preferences.lowStockThreshold, 3);
      expect(parsed.preferences.expiryAlertsEnabled, isFalse);

      // Merge updates matching IDs and preserves new ones.
      final merged = BackupService.mergeData(
        existing: const PantryMateData(
          pantry: [
            PantryEntry(
              id: 'p1',
              name: 'Oats',
              quantity: '0',
              unit: 'kg',
              category: 'Pantry',
              isChecked: false,
            ),
            PantryEntry(
              id: 'p2',
              name: 'Salt',
              quantity: '1',
              unit: 'pack',
              category: 'Pantry',
              isChecked: false,
            ),
          ],
          groceries: [],
          mealPlans: [],
        ),
        incoming: parsed.data,
      );
      expect(merged.pantry.length, 2);
      expect(merged.pantry.firstWhere((e) => e.id == 'p1').quantity, '1');
      expect(merged.recipes.length, 1);

      expect(() => BackupService.parse(''), throwsFormatException);
      expect(
        () => BackupService.parse('{"app":"OtherApp","data":{}}'),
        throwsFormatException,
      );
    });

    test('loads legacy JSON without recipes, unit, or source keys', () {
      final legacy = PantryMateData.fromJson({
        'pantry': [
          {
            'id': 'old1',
            'name': 'Beans',
            'quantity': '2',
            'category': 'Pantry',
            'isChecked': false,
          },
        ],
        'groceries': [],
        'mealPlans': [],
      });
      expect(legacy.pantry.single.name, 'Beans');
      expect(legacy.pantry.single.unit, '');
      expect(legacy.pantry.single.source, isNull);
      expect(legacy.recipes, isEmpty);
    });
  });
}
