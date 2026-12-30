import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pantrymate/core/constants/app_constants.dart';
import 'package:pantrymate/data/models/meal_plan_entry.dart';
import 'package:pantrymate/data/models/pantry_entry.dart';
import 'package:pantrymate/data/models/pantrymate_data.dart';
import 'package:pantrymate/data/models/recipe_entry.dart';
import 'package:pantrymate/data/repositories/pantrymate_repository.dart';
import 'package:pantrymate/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _InMemoryRepository extends PantryMateRepository {
  _InMemoryRepository([PantryMateData? initial])
      : _data = initial ?? const PantryMateData.empty();

  PantryMateData _data;

  @override
  Future<PantryMateData> load() async => _data;

  @override
  Future<void> save(PantryMateData data) async {
    _data = data;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('shows splash then three onboarding pages on first launch',
      (tester) async {
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(PantryMateApp(repository: _InMemoryRepository()));
    expect(find.text('PantryMate'), findsOneWidget);
    expect(find.text('Your calm kitchen companion'), findsOneWidget);

    await tester.pumpAndSettle();

    expect(find.text('Manage your pantry'), findsOneWidget);
    expect(find.text('Skip'), findsOneWidget);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Plan your meals'), findsOneWidget);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Shop smarter'), findsOneWidget);
    expect(find.text('Get Started'), findsOneWidget);

    await tester.tap(find.text('Get Started'));
    await tester.pumpAndSettle();
    expect(find.text('Total Items'), findsOneWidget);
  });

  testWidgets('skipping onboarding opens empty app without demo data',
      (tester) async {
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(PantryMateApp(repository: _InMemoryRepository()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();

    expect(find.text('Total Items'), findsOneWidget);
    expect(find.text('0'), findsNWidgets(4));
  });

  testWidgets('shows floating nav bar, dashboard cards, and sections',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      AppConstants.onboardingCompleteKey: true,
    });

    await tester.pumpWidget(PantryMateApp(repository: _InMemoryRepository()));
    await tester.pumpAndSettle();

    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Pantry'), findsOneWidget);
    expect(find.text('Meal Planner'), findsOneWidget);
    expect(find.text('Shopping List'), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);

    expect(find.text('Total Items'), findsOneWidget);
    expect(find.text('Available Items'), findsOneWidget);
    expect(find.text('Low Stock Items'), findsOneWidget);
    expect(find.text('Shopping List Items'), findsOneWidget);
    expect(find.text('0'), findsNWidgets(4));

    expect(find.text('Add Items'), findsOneWidget);
    expect(find.text('View Shopping List'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Recent Pantry Items'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Recent Pantry Items'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Upcoming Meals'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Upcoming Meals'), findsOneWidget);

    await tester.tap(find.text('Meal Planner'));
    await tester.pumpAndSettle();
    expect(find.text('Breakfast'), findsOneWidget);
    expect(find.text('Lunch'), findsOneWidget);
    expect(find.text('Dinner'), findsOneWidget);
    expect(find.text('Snack'), findsOneWidget);

    await tester.tap(find.text('Shopping List'));
    await tester.pumpAndSettle();
    expect(find.text('Your list is a fresh start'), findsOneWidget);

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('Preferred measurement unit'), findsOneWidget);
    expect(find.text('Notification preferences'), findsOneWidget);
    expect(find.text('Low stock alerts'), findsOneWidget);
    expect(find.text('Expiry date alerts'), findsOneWidget);
  });

  testWidgets('tracks stock changes, low-stock alerts, and unavailable removal',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      AppConstants.onboardingCompleteKey: true,
    });

    await tester.pumpWidget(PantryMateApp(repository: _InMemoryRepository()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Pantry'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add pantry item'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).first, 'Milk');
    await tester.enterText(find.byType(TextFormField).at(1), '3');
    await tester.tap(find.text('Save item'));
    await tester.pumpAndSettle();

    expect(find.text('Milk'), findsOneWidget);
    expect(find.text('Low stock alert'), findsNothing);

    await tester.tap(find.byTooltip('Decrease Milk'));
    await tester.pumpAndSettle();
    expect(find.text('Low stock alert'), findsOneWidget);
    expect(find.text('Low'), findsOneWidget);

    await tester.tap(find.byTooltip('Decrease Milk'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Decrease Milk'));
    await tester.pumpAndSettle();
    expect(find.text('Out'), findsOneWidget);
    expect(find.text('Remove unavailable (1)'), findsOneWidget);

    await tester.tap(find.text('Remove unavailable (1)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove'));
    await tester.pumpAndSettle();
    expect(find.text('Nothing on the shelves yet'), findsOneWidget);
  });

  testWidgets('displays expiry alert for soon-to-expire pantry item',
      (tester) async {
    final soon = DateTime.now().add(const Duration(days: 1));
    SharedPreferences.setMockInitialValues({
      AppConstants.onboardingCompleteKey: true,
    });

    final repo = _InMemoryRepository(
      PantryMateData(
        pantry: [
          PantryEntry(
            id: '1',
            name: 'Greek yogurt',
            quantity: '2',
            unit: 'jar',
            category: 'Dairy',
            isChecked: false,
            expiresAt: soon,
          ),
        ],
        groceries: const [],
        mealPlans: const [],
      ),
    );

    await tester.pumpWidget(PantryMateApp(repository: repo));
    await tester.pumpAndSettle();

    expect(find.text('Expiry alert'), findsOneWidget);
    expect(find.text('Greek yogurt'), findsWidgets);
    expect(find.text('Expires tomorrow'), findsWidgets);
  });

  testWidgets('adds pantry item with unit and updates dashboard counts',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      AppConstants.onboardingCompleteKey: true,
    });

    await tester.pumpWidget(PantryMateApp(repository: _InMemoryRepository()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Add Items'));
    await tester.pumpAndSettle();

    expect(find.text('Add pantry item'), findsOneWidget);
    expect(find.text('Category'), findsOneWidget);
    expect(find.text('Measurement unit'), findsOneWidget);
    expect(find.text('Expiry date (optional)'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).first, 'Rolled oats');
    await tester.tap(find.text('Save item'));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Rolled oats'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Rolled oats'), findsOneWidget);
    expect(find.text('1 pcs · Produce'), findsOneWidget);
    expect(find.text('Low'), findsOneWidget);
  });

  testWidgets('plans a meal and adds a recipe with ingredients',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      AppConstants.onboardingCompleteKey: true,
    });

    await tester.pumpWidget(PantryMateApp(repository: _InMemoryRepository()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Meal Planner'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Plan meal'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextFormField).first,
      'Vegetable stir-fry',
    );
    await tester.tap(find.text('Save meal'));
    await tester.pumpAndSettle();

    expect(find.text('Vegetable stir-fry'), findsOneWidget);
    expect(find.text('1 meal planned'), findsOneWidget);

    await tester.tap(find.text('Recipes'));
    await tester.pumpAndSettle();
    expect(find.text('No recipes saved yet'), findsOneWidget);

    await tester.tap(find.text('Add recipe'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).at(0), 'Oatmeal bowl');
    await tester.enterText(find.byType(TextFormField).at(3), 'Rolled oats');
    await tester.enterText(find.byType(TextFormField).at(4), '1');
    await tester.enterText(
      find.byType(TextFormField).at(5),
      'Simmer oats with milk for 5 minutes and serve warm.',
    );
    await tester.tap(find.text('Save recipe'));
    await tester.pumpAndSettle();

    expect(find.text('Oatmeal bowl'), findsOneWidget);
    expect(find.text('1 recipe'), findsOneWidget);

    await tester.tap(find.text('Oatmeal bowl'));
    await tester.pumpAndSettle();
    expect(find.text('Rolled oats'), findsOneWidget);
    expect(
      find.text('Simmer oats with milk for 5 minutes and serve warm.'),
      findsOneWidget,
    );
  });

  testWidgets('checks recipe ingredients and auto-generates shopping list',
      (tester) async {
    final today = DateTime.now();
    SharedPreferences.setMockInitialValues({
      AppConstants.onboardingCompleteKey: true,
    });

    final repo = _InMemoryRepository(
      PantryMateData(
        pantry: const [
          PantryEntry(
            id: 'p1',
            name: 'Pasta',
            quantity: '100',
            unit: 'g',
            category: 'Pantry',
            isChecked: false,
          ),
        ],
        groceries: const [],
        recipes: const [
          RecipeEntry(
            id: 'r1',
            title: 'Tomato Pasta',
            category: 'Dinner',
            ingredients: [
              RecipeIngredient(name: 'Pasta', quantity: '300', unit: 'g'),
              RecipeIngredient(
                name: 'Tomato sauce',
                quantity: '1',
                unit: 'jar',
              ),
            ],
            instructions: 'Boil pasta and mix with sauce.',
          ),
        ],
        mealPlans: [
          MealPlanEntry(
            id: 'm1',
            title: 'Tomato Pasta',
            mealType: 'Dinner',
            plannedDate: today,
            recipeId: 'r1',
          ),
        ],
      ),
    );

    await tester.pumpWidget(PantryMateApp(repository: repo));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Meal Planner'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Recipes'));
    await tester.pumpAndSettle();
    expect(find.text('2 missing'), findsOneWidget);

    await tester.tap(find.text('Tomato Pasta'));
    await tester.pumpAndSettle();
    expect(find.text('Need 200 g more'), findsOneWidget);
    expect(find.text('Missing'), findsOneWidget);

    Navigator.of(tester.element(find.text('Ingredients'))).pop();
    await tester.pumpAndSettle();

    await tester.tap(find.text('Shopping List'));
    await tester.pumpAndSettle();
    expect(find.text('2 suggested items'), findsOneWidget);

    await tester.tap(find.text('Auto-generate'));
    await tester.pumpAndSettle();
    expect(find.text('Pasta'), findsOneWidget);
    expect(find.text('Tomato sauce'), findsOneWidget);
    expect(find.text('Meal plan'), findsOneWidget);
    expect(find.text('In pantry (100 g)'), findsOneWidget);
  });

  testWidgets('warns about duplicate purchase when item is already in pantry',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      AppConstants.onboardingCompleteKey: true,
    });

    final repo = _InMemoryRepository(
      const PantryMateData(
        pantry: [
          PantryEntry(
            id: 'p1',
            name: 'Olive oil',
            quantity: '2',
            unit: 'bottle',
            category: 'Pantry',
            isChecked: false,
          ),
        ],
        groceries: [],
        mealPlans: [],
      ),
    );

    await tester.pumpWidget(PantryMateApp(repository: repo));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Shopping List'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Add to shopping list'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'olive oils');
    await tester.pumpAndSettle();

    // Inline duplicate warning appears as the user types.
    expect(find.textContaining('Already in pantry: Olive oil'), findsOneWidget);

    // Tapping Save opens the confirmation dialog.
    await tester.tap(find.text('Save item'));
    await tester.pumpAndSettle();
    expect(find.text('Possible duplicate purchase'), findsOneWidget);

    // Cancel aborts without saving.
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Update shopping item'), findsNothing);

    // Saving again and choosing "Add anyway" saves it with an In pantry pill.
    await tester.tap(find.text('Save item'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add anyway'));
    await tester.pumpAndSettle();
    expect(find.text('In pantry (2 bottle)'), findsOneWidget);
  });

  testWidgets('edits a shopping list item and clears purchased items',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      AppConstants.onboardingCompleteKey: true,
    });

    await tester.pumpWidget(PantryMateApp(repository: _InMemoryRepository()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Shopping List'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Add to shopping list'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'Brown bread');
    await tester.tap(find.text('Save item'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Brown bread'));
    await tester.pumpAndSettle();
    expect(find.text('Update shopping item'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).first, 'Sourdough bread');
    await tester.tap(find.text('Update item'));
    await tester.pumpAndSettle();
    expect(find.text('Sourdough bread'), findsOneWidget);

    await tester.tap(find.byType(Checkbox));
    await tester.pumpAndSettle();
    expect(find.text('PURCHASED'), findsOneWidget);

    await tester.tap(find.text('Clear purchased (1)'));
    await tester.pumpAndSettle();
    expect(find.text('Your list is a fresh start'), findsOneWidget);
  });

  testWidgets('searches pantry and filters by category, stock, and expiry',
      (tester) async {
    final soon = DateTime.now().add(const Duration(days: 1));
    SharedPreferences.setMockInitialValues({
      AppConstants.onboardingCompleteKey: true,
    });

    final repo = _InMemoryRepository(
      PantryMateData(
        pantry: [
          PantryEntry(
            id: '1',
            name: 'Milk',
            quantity: '1',
            unit: 'L',
            category: 'Dairy',
            isChecked: false,
            expiresAt: soon,
          ),
          const PantryEntry(
            id: '2',
            name: 'Rice',
            quantity: '5',
            unit: 'kg',
            category: 'Pantry',
            isChecked: false,
          ),
          const PantryEntry(
            id: '3',
            name: 'Spinach',
            quantity: '0',
            unit: 'bunch',
            category: 'Produce',
            isChecked: false,
          ),
        ],
        groceries: const [],
        mealPlans: const [],
      ),
    );

    await tester.pumpWidget(PantryMateApp(repository: repo));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pantry'));
    await tester.pumpAndSettle();

    // Search narrows down immediately.
    await tester.enterText(find.byType(TextField).first, 'rice');
    await tester.pumpAndSettle();
    expect(find.text('Rice'), findsOneWidget);
    expect(find.text('Milk'), findsNothing);

    await tester.tap(find.byTooltip('Clear search'));
    await tester.pumpAndSettle();
    expect(find.text('Milk'), findsOneWidget);

    // Filter sheet exposes all 4 filter groups.
    await tester.tap(find.text('Filters'));
    await tester.pumpAndSettle();
    expect(find.text('Grocery category'), findsOneWidget);
    expect(find.text('Availability'), findsOneWidget);
    expect(find.text('Expiry date'), findsOneWidget);
    expect(find.text('Stock level'), findsOneWidget);

    await tester.tap(find.text('Dairy'));
    await tester.tap(find.text('Apply filters'));
    await tester.pumpAndSettle();
    expect(find.text('Milk'), findsOneWidget);
    expect(find.text('Rice'), findsNothing);
    expect(find.text('Filters (1)'), findsOneWidget);
  });

  testWidgets('restores local data from valid JSON backup in Settings',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      AppConstants.onboardingCompleteKey: true,
    });

    await tester.pumpWidget(PantryMateApp(repository: _InMemoryRepository()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Restore backup (JSON)'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Restore backup (JSON)'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byType(TextField).first,
      '{"app":"PantryMate","version":1,"preferences":{"preferredUnit":"kg"},"data":{"pantry":[{"id":"b1","name":"Flour","quantity":"2","unit":"kg","category":"Pantry","isChecked":false}],"groceries":[],"recipes":[],"mealPlans":[]}}',
    );
    await tester.tap(find.text('Restore data'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Pantry'));
    await tester.pumpAndSettle();
    expect(find.text('Flour'), findsOneWidget);
    expect(find.text('2 kg · Pantry'), findsOneWidget);
  });
}
