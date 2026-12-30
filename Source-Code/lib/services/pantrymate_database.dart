import 'package:path/path.dart' as p;
import 'package:pantrymate/core/constants/app_constants.dart';
import 'package:pantrymate/data/models/meal_plan_entry.dart';
import 'package:pantrymate/data/models/pantry_entry.dart';
import 'package:pantrymate/data/models/pantrymate_data.dart';
import 'package:pantrymate/data/models/recipe_entry.dart';
import 'package:sqflite/sqflite.dart';

/// Local SQLite database storing pantry items, shopping lists, recipes,
/// recipe ingredients, and meal plans. Starts completely empty (no demo data).
class PantryMateDatabase {
  PantryMateDatabase._();

  static final PantryMateDatabase instance = PantryMateDatabase._();

  static const String tablePantryItems = 'pantry_items';
  static const String tableShoppingItems = 'shopping_items';
  static const String tableRecipes = 'recipes';
  static const String tableRecipeIngredients = 'recipe_ingredients';
  static const String tableMealPlans = 'meal_plans';

  Database? _database;

  Future<Database> get database async {
    final existing = _database;
    if (existing != null && existing.isOpen) return existing;
    final opened = await _open();
    _database = opened;
    return opened;
  }

  Future<Database> _open() async {
    final databasesPath = await getDatabasesPath();
    final dbPath = p.join(databasesPath, AppConstants.databaseName);

    return openDatabase(
      dbPath,
      version: AppConstants.databaseVersion,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE $tablePantryItems (
            id TEXT PRIMARY KEY,
            name TEXT NOT NULL,
            quantity TEXT NOT NULL,
            unit TEXT NOT NULL DEFAULT '',
            category TEXT NOT NULL,
            is_checked INTEGER NOT NULL DEFAULT 0,
            source TEXT,
            expires_at TEXT,
            created_at TEXT
          )
        ''');

        await db.execute('''
          CREATE TABLE $tableShoppingItems (
            id TEXT PRIMARY KEY,
            name TEXT NOT NULL,
            quantity TEXT NOT NULL,
            unit TEXT NOT NULL DEFAULT '',
            category TEXT NOT NULL,
            is_checked INTEGER NOT NULL DEFAULT 0,
            source TEXT,
            expires_at TEXT,
            created_at TEXT
          )
        ''');

        await db.execute('''
          CREATE TABLE $tableRecipes (
            id TEXT PRIMARY KEY,
            title TEXT NOT NULL,
            category TEXT NOT NULL,
            instructions TEXT NOT NULL DEFAULT '',
            prep_minutes INTEGER,
            servings INTEGER,
            created_at TEXT
          )
        ''');

        await db.execute('''
          CREATE TABLE $tableRecipeIngredients (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            recipe_id TEXT NOT NULL,
            name TEXT NOT NULL,
            quantity TEXT NOT NULL,
            unit TEXT NOT NULL DEFAULT '',
            sort_order INTEGER NOT NULL DEFAULT 0,
            FOREIGN KEY (recipe_id) REFERENCES $tableRecipes (id)
              ON DELETE CASCADE
          )
        ''');

        await db.execute('''
          CREATE INDEX idx_recipe_ingredients_recipe_id
          ON $tableRecipeIngredients (recipe_id)
        ''');

        await db.execute('''
          CREATE TABLE $tableMealPlans (
            id TEXT PRIMARY KEY,
            title TEXT NOT NULL,
            meal_type TEXT NOT NULL,
            planned_date TEXT NOT NULL,
            notes TEXT NOT NULL DEFAULT '',
            recipe_id TEXT
          )
        ''');
      },
    );
  }

  /// Reads all stored PantryMate entities from SQLite.
  Future<PantryMateData> loadAll() async {
    final db = await database;

    final pantryRows = await db.query(tablePantryItems);
    final shoppingRows = await db.query(tableShoppingItems);
    final recipeRows = await db.query(tableRecipes);
    final ingredientRows = await db.query(
      tableRecipeIngredients,
      orderBy: 'sort_order ASC, id ASC',
    );
    final mealRows = await db.query(tableMealPlans);

    final ingredientsByRecipe = <String, List<RecipeIngredient>>{};
    for (final row in ingredientRows) {
      final recipeId = row['recipe_id'] as String;
      ingredientsByRecipe.putIfAbsent(recipeId, () => []).add(
            RecipeIngredient(
              name: row['name'] as String,
              quantity: row['quantity'] as String,
              unit: (row['unit'] as String?) ?? '',
            ),
          );
    }

    final recipes = recipeRows.map((row) {
      final id = row['id'] as String;
      final createdAt = row['created_at'] as String?;
      return RecipeEntry(
        id: id,
        title: row['title'] as String,
        category: row['category'] as String,
        ingredients: ingredientsByRecipe[id] ?? const [],
        instructions: (row['instructions'] as String?) ?? '',
        prepMinutes: row['prep_minutes'] as int?,
        servings: row['servings'] as int?,
        createdAt: createdAt == null ? null : DateTime.tryParse(createdAt),
      );
    }).toList();

    final mealPlans = mealRows.map((row) {
      final plannedDate = DateTime.tryParse(row['planned_date'] as String);
      if (plannedDate == null) {
        throw const FormatException(
          'A meal plan date in SQLite storage is invalid.',
        );
      }
      return MealPlanEntry(
        id: row['id'] as String,
        title: row['title'] as String,
        mealType: row['meal_type'] as String,
        plannedDate: plannedDate,
        notes: (row['notes'] as String?) ?? '',
        recipeId: row['recipe_id'] as String?,
      );
    }).toList();

    return PantryMateData(
      pantry: pantryRows.map(_entryFromRow).toList(),
      groceries: shoppingRows.map(_entryFromRow).toList(),
      recipes: recipes,
      mealPlans: mealPlans,
    );
  }

  /// Replaces all rows atomically inside a single SQLite transaction.
  Future<void> saveAll(PantryMateData data) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete(tablePantryItems);
      await txn.delete(tableShoppingItems);
      await txn.delete(tableRecipeIngredients);
      await txn.delete(tableRecipes);
      await txn.delete(tableMealPlans);

      final batch = txn.batch();

      for (final item in data.pantry) {
        batch.insert(tablePantryItems, _entryToRow(item));
      }

      for (final item in data.groceries) {
        batch.insert(tableShoppingItems, _entryToRow(item));
      }

      for (final recipe in data.recipes) {
        batch.insert(tableRecipes, {
          'id': recipe.id,
          'title': recipe.title,
          'category': recipe.category,
          'instructions': recipe.instructions,
          'prep_minutes': recipe.prepMinutes,
          'servings': recipe.servings,
          'created_at': recipe.createdAt?.toIso8601String(),
        });

        for (var i = 0; i < recipe.ingredients.length; i++) {
          final ingredient = recipe.ingredients[i];
          batch.insert(tableRecipeIngredients, {
            'recipe_id': recipe.id,
            'name': ingredient.name,
            'quantity': ingredient.quantity,
            'unit': ingredient.unit,
            'sort_order': i,
          });
        }
      }

      for (final meal in data.mealPlans) {
        batch.insert(tableMealPlans, {
          'id': meal.id,
          'title': meal.title,
          'meal_type': meal.mealType,
          'planned_date': meal.plannedDate.toIso8601String(),
          'notes': meal.notes,
          'recipe_id': meal.recipeId,
        });
      }

      await batch.commit(noResult: true);
    });
  }

  Future<void> close() async {
    final db = _database;
    if (db != null && db.isOpen) {
      await db.close();
      _database = null;
    }
  }

  static Map<String, Object?> _entryToRow(PantryEntry entry) => {
        'id': entry.id,
        'name': entry.name,
        'quantity': entry.quantity,
        'unit': entry.unit,
        'category': entry.category,
        'is_checked': entry.isChecked ? 1 : 0,
        'source': entry.source,
        'expires_at': entry.expiresAt?.toIso8601String(),
        'created_at': entry.createdAt?.toIso8601String(),
      };

  static PantryEntry _entryFromRow(Map<String, Object?> row) {
    final expiresAt = row['expires_at'] as String?;
    final createdAt = row['created_at'] as String?;
    return PantryEntry(
      id: row['id'] as String,
      name: row['name'] as String,
      quantity: row['quantity'] as String,
      unit: (row['unit'] as String?) ?? '',
      category: row['category'] as String,
      isChecked: (row['is_checked'] as int? ?? 0) == 1,
      source: row['source'] as String?,
      expiresAt: expiresAt == null ? null : DateTime.tryParse(expiresAt),
      createdAt: createdAt == null ? null : DateTime.tryParse(createdAt),
    );
  }
}
