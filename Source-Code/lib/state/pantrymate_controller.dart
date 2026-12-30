import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:pantrymate/core/constants/app_constants.dart';
import 'package:pantrymate/data/models/meal_plan_entry.dart';
import 'package:pantrymate/data/models/pantry_entry.dart';
import 'package:pantrymate/data/models/pantrymate_data.dart';
import 'package:pantrymate/data/repositories/pantrymate_repository.dart';
import 'package:pantrymate/data/models/recipe_entry.dart';
import 'package:pantrymate/services/backup_service.dart';
import 'package:pantrymate/services/ingredient_checker.dart';
import 'package:pantrymate/services/local_storage_service.dart';
import 'package:sqflite/sqflite.dart';

/// Manages navigation, settings, inventory alerts, and mutations for PantryMate.
class PantryMateController extends ChangeNotifier {
  PantryMateController({
    PantryMateRepository? repository,
    LocalStorageService storage = const LocalStorageService(),
  })  : _repository = repository ?? PantryMateRepository(storage: storage),
        _storage = storage;

  final PantryMateRepository _repository;
  final LocalStorageService _storage;

  int _selectedTab = 0;
  int _lowStockThreshold = AppConstants.defaultLowStockThreshold;
  int _expiryWarningDays = AppConstants.defaultExpiryWarningDays;
  String _preferredUnit = AppConstants.defaultPreferredUnit;
  bool _lowStockAlertsEnabled = true;
  bool _expiryAlertsEnabled = true;
  DateTime? _lastBackupAt;
  bool _isLoading = true;
  String? _loadError;
  String? _lastSaveError;
  PantryMateData _data = const PantryMateData.empty();

  int get selectedTab => _selectedTab;
  int get lowStockThreshold => _lowStockThreshold;
  int get expiryWarningDays => _expiryWarningDays;
  String get preferredUnit => _preferredUnit;
  bool get lowStockAlertsEnabled => _lowStockAlertsEnabled;
  bool get expiryAlertsEnabled => _expiryAlertsEnabled;
  DateTime? get lastBackupAt => _lastBackupAt;
  bool get isLoading => _isLoading;
  String? get loadError => _loadError;
  String? get lastSaveError => _lastSaveError;

  List<PantryEntry> get pantry => _data.pantry;
  List<PantryEntry> get groceries => _data.groceries;
  List<MealPlanEntry> get mealPlans => _data.mealPlans;
  List<RecipeEntry> get recipes => _data.recipes;

  RecipeEntry? recipeById(String? id) {
    if (id == null) return null;
    for (final recipe in _data.recipes) {
      if (recipe.id == id) return recipe;
    }
    return null;
  }

  List<MealPlanEntry> mealsForDay(DateTime day) {
    final target = DateTime(day.year, day.month, day.day);
    final matches = _data.mealPlans.where((meal) {
      return meal.plannedDate.year == target.year &&
          meal.plannedDate.month == target.month &&
          meal.plannedDate.day == target.day;
    }).toList();
    matches.sort(
      (a, b) => mealTypeOrder(a.mealType).compareTo(mealTypeOrder(b.mealType)),
    );
    return matches;
  }

  RecipeCheckSummary checkRecipe(RecipeEntry recipe) {
    return IngredientChecker.checkRecipe(recipe, _data.pantry);
  }

  bool isIngredientInPantry(String ingredientName) {
    final normalized = ingredientName.trim().toLowerCase();
    if (normalized.isEmpty) return false;
    return _data.pantry.any(
      (item) =>
          item.isAvailable && item.name.trim().toLowerCase() == normalized,
    );
  }

  ({int total, int fromMeals, int fromLowStock})
      previewAutoShoppingAdditions() {
    final plan = IngredientChecker.buildAutoShoppingAdditions(
      mealPlans: _data.mealPlans,
      recipes: _data.recipes,
      pantry: _data.pantry,
      groceries: _data.groceries,
      lowStockThreshold: _lowStockThreshold,
    );
    return (
      total: plan.additions.length,
      fromMeals: plan.fromMeals,
      fromLowStock: plan.fromLowStock,
    );
  }

  int get totalPantryItems => _data.pantry.length;

  int get availablePantryItems =>
      _data.pantry.where((item) => item.isAvailable).length;

  int get lowStockPantryItems => lowStockPantryList.length;

  int get outOfStockPantryItems => outOfStockPantryList.length;

  int get remainingGroceriesCount =>
      _data.groceries.where((item) => !item.isChecked).length;

  int get purchasedGroceriesCount =>
      _data.groceries.where((item) => item.isChecked).length;

  List<PantryEntry> get lowStockPantryList => _data.pantry
      .where((item) => item.isLowStock(_lowStockThreshold))
      .toList();

  List<PantryEntry> get outOfStockPantryList =>
      _data.pantry.where((item) => item.isOutOfStock).toList();

  /// Out-of-stock items first, followed by low-stock items.
  List<PantryEntry> get replenishmentItems => [
        ...outOfStockPantryList,
        ...lowStockPantryList,
      ];

  List<PantryEntry> get expiredPantryList {
    final items = _data.pantry
        .where(
          (item) =>
              item.expiryStatus(warningDays: _expiryWarningDays) ==
              ExpiryStatus.expired,
        )
        .toList();
    items.sort((a, b) => a.expiresAt!.compareTo(b.expiresAt!));
    return items;
  }

  List<PantryEntry> get expiringSoonPantryList {
    final items = _data.pantry
        .where(
          (item) =>
              item.expiryStatus(warningDays: _expiryWarningDays) ==
              ExpiryStatus.expiringSoon,
        )
        .toList();
    items.sort((a, b) => a.expiresAt!.compareTo(b.expiresAt!));
    return items;
  }

  /// Expired items first, then items expiring within [expiryWarningDays].
  List<PantryEntry> get expiryAlertItems => [
        ...expiredPantryList,
        ...expiringSoonPantryList,
      ];

  /// Most recently added pantry items first.
  List<PantryEntry> get recentPantryItems {
    final reversed = _data.pantry.reversed.toList();
    reversed.sort((a, b) {
      final aDate = a.createdAt;
      final bDate = b.createdAt;
      if (aDate == null && bDate == null) return 0;
      if (aDate == null) return 1;
      if (bDate == null) return -1;
      return bDate.compareTo(aDate);
    });
    return reversed;
  }

  List<MealPlanEntry> get sortedMealPlans {
    final sorted = [..._data.mealPlans];
    sorted.sort((a, b) {
      final dateCompare = a.plannedDate.compareTo(b.plannedDate);
      if (dateCompare != 0) return dateCompare;
      return mealTypeOrder(a.mealType).compareTo(mealTypeOrder(b.mealType));
    });
    return sorted;
  }

  /// Meals scheduled for today or later, falling back to all sorted meals.
  List<MealPlanEntry> get upcomingMeals {
    final sorted = sortedMealPlans;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final futureOrToday = sorted.where((meal) {
      final mealDay = DateTime(
        meal.plannedDate.year,
        meal.plannedDate.month,
        meal.plannedDate.day,
      );
      return !mealDay.isBefore(today);
    }).toList();
    return futureOrToday.isNotEmpty ? futureOrToday : sorted;
  }

  bool isAlreadyOnShoppingList(String name) {
    return _data.groceries.any(
      (item) =>
          !item.isChecked && IngredientChecker.namesMatch(item.name, name),
    );
  }

  /// Checks pantry stock and active Shopping List items for duplicate matches.
  DuplicateCheckResult checkDuplicatePurchase(
    String name, {
    String? excludeShoppingId,
  }) {
    return IngredientChecker.checkDuplicatePurchase(
      itemName: name,
      pantry: _data.pantry,
      groceries: _data.groceries,
      excludeShoppingId: excludeShoppingId,
    );
  }

  void selectTab(int index) {
    if (_selectedTab == index) return;
    _selectedTab = index;
    notifyListeners();
  }

  Future<void> load() async {
    try {
      final loaded = await _repository.load();
      final threshold = await _storage.readInt(
        AppConstants.lowStockThresholdKey,
      );
      final warningDays = await _storage.readInt(
        AppConstants.expiryWarningDaysKey,
      );
      final preferredUnit = await _storage.readString(
        AppConstants.preferredUnitKey,
      );
      final lowAlertsRaw = await _storage.readString(
        AppConstants.lowStockAlertsEnabledKey,
      );
      final expiryAlertsRaw = await _storage.readString(
        AppConstants.expiryAlertsEnabledKey,
      );
      final lastBackupRaw = await _storage.readString(
        AppConstants.lastBackupAtKey,
      );
      _data = loaded;
      if (threshold != null && threshold >= 1 && threshold <= 20) {
        _lowStockThreshold = threshold;
      }
      if (warningDays != null && warningDays >= 1 && warningDays <= 14) {
        _expiryWarningDays = warningDays;
      }
      if (preferredUnit != null &&
          AppConstants.measurementUnits.contains(preferredUnit)) {
        _preferredUnit = preferredUnit;
      }
      if (lowAlertsRaw != null) {
        _lowStockAlertsEnabled = lowAlertsRaw == 'true';
      }
      if (expiryAlertsRaw != null) {
        _expiryAlertsEnabled = expiryAlertsRaw == 'true';
      }
      _lastBackupAt =
          lastBackupRaw == null ? null : DateTime.tryParse(lastBackupRaw);
      _loadError = null;
      _isLoading = false;
      notifyListeners();
    } on DatabaseException catch (error) {
      _setLoadError(error);
    } on PlatformException catch (error) {
      _setLoadError(error);
    } on FormatException catch (error) {
      _setLoadError(error);
    } on TypeError catch (error) {
      _setLoadError(error);
    }
  }

  Future<void> retryLoad() async {
    _isLoading = true;
    _loadError = null;
    notifyListeners();
    await load();
  }

  void clearLastSaveError() {
    _lastSaveError = null;
  }

  Future<void> setLowStockThreshold(int value) async {
    final clamped = value.clamp(1, 20);
    if (clamped == _lowStockThreshold) return;
    try {
      final saved = await _storage.writeInt(
        AppConstants.lowStockThresholdKey,
        clamped,
      );
      if (!saved) throw StateError('Could not save threshold setting.');
      _lowStockThreshold = clamped;
      _lastSaveError = null;
    } on PlatformException catch (error) {
      _lastSaveError = 'Could not save your setting. $error';
    } on StateError catch (error) {
      _lastSaveError = 'Could not save your setting. $error';
    }
    notifyListeners();
  }

  Future<void> setExpiryWarningDays(int days) async {
    final clamped = days.clamp(1, 14);
    if (clamped == _expiryWarningDays) return;
    try {
      final saved = await _storage.writeInt(
        AppConstants.expiryWarningDaysKey,
        clamped,
      );
      if (!saved) throw StateError('Could not save expiry warning setting.');
      _expiryWarningDays = clamped;
      _lastSaveError = null;
    } on PlatformException catch (error) {
      _lastSaveError = 'Could not save your setting. $error';
    } on StateError catch (error) {
      _lastSaveError = 'Could not save your setting. $error';
    }
    notifyListeners();
  }

  Future<void> setPreferredUnit(String unit) async {
    if (!AppConstants.measurementUnits.contains(unit) ||
        unit == _preferredUnit) {
      return;
    }
    try {
      final saved = await _storage.writeString(
        AppConstants.preferredUnitKey,
        unit,
      );
      if (!saved) throw StateError('Could not save unit preference.');
      _preferredUnit = unit;
      _lastSaveError = null;
    } on PlatformException catch (error) {
      _lastSaveError = 'Could not save your setting. $error';
    } on StateError catch (error) {
      _lastSaveError = 'Could not save your setting. $error';
    }
    notifyListeners();
  }

  Future<void> setLowStockAlertsEnabled(bool enabled) async {
    if (enabled == _lowStockAlertsEnabled) return;
    try {
      final saved = await _storage.writeString(
        AppConstants.lowStockAlertsEnabledKey,
        enabled ? 'true' : 'false',
      );
      if (!saved) throw StateError('Could not save alert preference.');
      _lowStockAlertsEnabled = enabled;
      _lastSaveError = null;
    } on PlatformException catch (error) {
      _lastSaveError = 'Could not save your setting. $error';
    } on StateError catch (error) {
      _lastSaveError = 'Could not save your setting. $error';
    }
    notifyListeners();
  }

  Future<void> setExpiryAlertsEnabled(bool enabled) async {
    if (enabled == _expiryAlertsEnabled) return;
    try {
      final saved = await _storage.writeString(
        AppConstants.expiryAlertsEnabledKey,
        enabled ? 'true' : 'false',
      );
      if (!saved) throw StateError('Could not save alert preference.');
      _expiryAlertsEnabled = enabled;
      _lastSaveError = null;
    } on PlatformException catch (error) {
      _lastSaveError = 'Could not save your setting. $error';
    } on StateError catch (error) {
      _lastSaveError = 'Could not save your setting. $error';
    }
    notifyListeners();
  }

  /// Creates a portable JSON backup of all SQLite data and preferences and
  /// records the backup timestamp locally.
  String exportBackupJson() {
    final now = DateTime.now();
    final json = BackupService.encode(
      data: _data,
      preferences: BackupPreferences(
        preferredUnit: _preferredUnit,
        lowStockThreshold: _lowStockThreshold,
        expiryWarningDays: _expiryWarningDays,
        lowStockAlertsEnabled: _lowStockAlertsEnabled,
        expiryAlertsEnabled: _expiryAlertsEnabled,
      ),
      exportedAt: now,
    );
    _recordLastBackup(now);
    return json;
  }

  Future<void> _recordLastBackup(DateTime timestamp) async {
    try {
      final saved = await _storage.writeString(
        AppConstants.lastBackupAtKey,
        timestamp.toIso8601String(),
      );
      if (saved) {
        _lastBackupAt = timestamp;
        notifyListeners();
      }
    } on PlatformException {
      // Non-fatal metadata update.
    }
  }

  /// Validates and restores a JSON backup created by [exportBackupJson].
  /// Supports both full replacement and merge-by-ID modes.
  Future<PantryMateData> importBackupJson(
    String rawJson, {
    BackupRestoreMode mode = BackupRestoreMode.replace,
  }) async {
    final parsed = BackupService.parse(rawJson);
    final nextData = mode == BackupRestoreMode.merge
        ? BackupService.mergeData(existing: _data, incoming: parsed.data)
        : parsed.data;

    final saved = await _persist(nextData);
    if (!saved) {
      throw StateError('Could not write restored data to local storage.');
    }

    final prefs = parsed.preferences;
    if (prefs.preferredUnit != null) {
      await setPreferredUnit(prefs.preferredUnit!);
    }
    if (prefs.lowStockThreshold != null) {
      await setLowStockThreshold(prefs.lowStockThreshold!);
    }
    if (prefs.expiryWarningDays != null) {
      await setExpiryWarningDays(prefs.expiryWarningDays!);
    }
    if (prefs.lowStockAlertsEnabled != null) {
      await setLowStockAlertsEnabled(prefs.lowStockAlertsEnabled!);
    }
    if (prefs.expiryAlertsEnabled != null) {
      await setExpiryAlertsEnabled(prefs.expiryAlertsEnabled!);
    }

    return nextData;
  }

  Future<bool> addPantryEntry(PantryEntry entry) {
    return _persist(_data.copyWith(pantry: [..._data.pantry, entry]));
  }

  Future<bool> updatePantryEntry(PantryEntry updated) {
    return _persist(
      _data.copyWith(
        pantry: _data.pantry
            .map((item) => item.id == updated.id ? updated : item)
            .toList(),
      ),
    );
  }

  Future<PantryEntry?> adjustPantryQuantity(
    PantryEntry entry,
    double delta,
  ) async {
    final updated = entry.adjustQuantity(delta);
    final saved = await updatePantryEntry(updated);
    return saved ? updated : null;
  }

  Future<bool> removePantryEntry(PantryEntry entry) {
    return _persist(
      _data.copyWith(
        pantry: _data.pantry.where((item) => item.id != entry.id).toList(),
      ),
    );
  }

  Future<int> removeUnavailablePantryItems() async {
    final unavailableCount = outOfStockPantryItems;
    if (unavailableCount == 0) return 0;
    final saved = await _persist(
      _data.copyWith(
        pantry: _data.pantry.where((item) => item.isAvailable).toList(),
      ),
    );
    return saved ? unavailableCount : 0;
  }

  /// Adds a low-stock/out-of-stock pantry item to the Shopping List if absent.
  /// Returns `true` when newly added, `false` if already listed or save failed.
  Future<bool> addToShoppingListFromPantry(PantryEntry entry) async {
    if (isAlreadyOnShoppingList(entry.name)) return false;
    final shoppingItem = PantryEntry(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      name: entry.name,
      quantity: '1',
      unit: entry.unit,
      category: entry.category,
      isChecked: false,
      source: 'Low stock',
      createdAt: DateTime.now(),
    );
    return addGroceryEntry(shoppingItem);
  }

  Future<bool> addGroceryEntry(PantryEntry entry) {
    return _persist(_data.copyWith(groceries: [..._data.groceries, entry]));
  }

  Future<bool> updateGroceryEntry(PantryEntry updated) {
    return _persist(
      _data.copyWith(
        groceries: _data.groceries
            .map((item) => item.id == updated.id ? updated : item)
            .toList(),
      ),
    );
  }

  Future<int> clearPurchasedGroceries() async {
    final purchasedCount = _data.groceries.where((item) => item.isChecked).length;
    if (purchasedCount == 0) return 0;
    final saved = await _persist(
      _data.copyWith(
        groceries: _data.groceries.where((item) => !item.isChecked).toList(),
      ),
    );
    return saved ? purchasedCount : 0;
  }

  /// Generates shopping list entries from missing ingredients of planned meals
  /// and low-stock / out-of-stock pantry items.
  Future<AutoListResult> generateAutomaticShoppingList() async {
    final plan = IngredientChecker.buildAutoShoppingAdditions(
      mealPlans: _data.mealPlans,
      recipes: _data.recipes,
      pantry: _data.pantry,
      groceries: _data.groceries,
      lowStockThreshold: _lowStockThreshold,
    );
    if (plan.additions.isEmpty) {
      return const AutoListResult(
        addedCount: 0,
        fromMealsCount: 0,
        fromLowStockCount: 0,
      );
    }
    final saved = await _persist(
      _data.copyWith(groceries: [..._data.groceries, ...plan.additions]),
    );
    if (!saved) {
      return const AutoListResult(
        addedCount: 0,
        fromMealsCount: 0,
        fromLowStockCount: 0,
      );
    }
    return AutoListResult(
      addedCount: plan.additions.length,
      fromMealsCount: plan.fromMeals,
      fromLowStockCount: plan.fromLowStock,
    );
  }

  Future<bool> toggleGroceryEntry(PantryEntry entry) {
    return _persist(
      _data.copyWith(
        groceries: _data.groceries
            .map(
              (item) => item.id == entry.id
                  ? item.copyWith(isChecked: !item.isChecked)
                  : item,
            )
            .toList(),
      ),
    );
  }

  Future<bool> removeGroceryEntry(PantryEntry entry) {
    return _persist(
      _data.copyWith(
        groceries:
            _data.groceries.where((item) => item.id != entry.id).toList(),
      ),
    );
  }

  Future<bool> addMealPlan(MealPlanEntry entry) {
    return _persist(_data.copyWith(mealPlans: [..._data.mealPlans, entry]));
  }

  Future<bool> updateMealPlan(MealPlanEntry updated) {
    return _persist(
      _data.copyWith(
        mealPlans: _data.mealPlans
            .map((item) => item.id == updated.id ? updated : item)
            .toList(),
      ),
    );
  }

  Future<bool> removeMealPlan(MealPlanEntry entry) {
    return _persist(
      _data.copyWith(
        mealPlans:
            _data.mealPlans.where((item) => item.id != entry.id).toList(),
      ),
    );
  }

  Future<bool> addRecipe(RecipeEntry recipe) {
    return _persist(_data.copyWith(recipes: [..._data.recipes, recipe]));
  }

  Future<bool> updateRecipe(RecipeEntry updated) {
    return _persist(
      _data.copyWith(
        recipes: _data.recipes
            .map((item) => item.id == updated.id ? updated : item)
            .toList(),
      ),
    );
  }

  Future<bool> removeRecipe(RecipeEntry recipe) {
    return _persist(
      _data.copyWith(
        recipes: _data.recipes.where((item) => item.id != recipe.id).toList(),
      ),
    );
  }

  /// Adds missing or insufficient recipe ingredients not already unchecked on
  /// the Shopping List and returns the number added.
  Future<int> addMissingRecipeIngredientsToShoppingList(
    RecipeEntry recipe,
  ) async {
    final now = DateTime.now();
    final summary = checkRecipe(recipe);
    final additions = <PantryEntry>[];
    final seen = <String>{
      for (final item in _data.groceries)
        if (!item.isChecked) IngredientChecker.normalizeName(item.name),
    };
    var i = 0;
    for (final check in summary.missingResults) {
      final name = check.ingredient.name.trim();
      final normalized = IngredientChecker.normalizeName(name);
      if (normalized.isEmpty || seen.contains(normalized)) continue;
      seen.add(normalized);
      additions.add(
        PantryEntry(
          id: '${now.microsecondsSinceEpoch}_${i++}',
          name: name,
          quantity: check.formattedMissingQuantity.trim().isEmpty
              ? '1'
              : check.formattedMissingQuantity.trim(),
          unit: check.ingredient.unit.trim(),
          category: 'Pantry',
          isChecked: false,
          source: 'Meal plan',
          createdAt: now,
        ),
      );
    }
    if (additions.isEmpty) return 0;
    final saved = await _persist(
      _data.copyWith(groceries: [..._data.groceries, ...additions]),
    );
    return saved ? additions.length : 0;
  }

  Future<bool> clearAllData() {
    return _persist(const PantryMateData.empty());
  }

  void _setLoadError(Object error) {
    _isLoading = false;
    _loadError = 'Your saved items could not be read. $error';
    notifyListeners();
  }

  Future<bool> _persist(PantryMateData next) async {
    try {
      await _repository.save(next);
      _data = next;
      _lastSaveError = null;
      notifyListeners();
      return true;
    } on DatabaseException catch (error) {
      _lastSaveError = 'Could not save your changes. $error';
    } on PlatformException catch (error) {
      _lastSaveError = 'Could not save your changes. $error';
    } on StateError catch (error) {
      _lastSaveError = 'Could not save your changes. $error';
    }
    notifyListeners();
    return false;
  }
}
