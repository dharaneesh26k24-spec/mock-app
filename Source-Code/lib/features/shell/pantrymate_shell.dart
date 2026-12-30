import 'package:flutter/material.dart';
import 'package:pantrymate/core/theme/app_colors.dart';
import 'package:pantrymate/data/models/meal_plan_entry.dart';
import 'package:pantrymate/data/models/pantry_entry.dart';
import 'package:pantrymate/data/models/recipe_entry.dart';
import 'package:pantrymate/data/repositories/pantrymate_repository.dart';
import 'package:pantrymate/features/groceries/groceries_page.dart';
import 'package:pantrymate/features/home/home_page.dart';
import 'package:pantrymate/features/meals/meals_page.dart';
import 'package:pantrymate/features/meals/recipes_view.dart';
import 'package:pantrymate/features/pantry/pantry_page.dart';
import 'package:pantrymate/features/settings/settings_page.dart';
import 'package:pantrymate/features/shared/widgets/app_cards.dart';
import 'package:pantrymate/features/shared/widgets/entry_list_page.dart';
import 'package:pantrymate/features/shell/floating_bottom_nav.dart';
import 'package:pantrymate/state/pantrymate_controller.dart';

/// Root navigation shell connecting PantryMateController to all five tabs.
class PantryMateShell extends StatefulWidget {
  const PantryMateShell({
    super.key,
    this.controller,
    this.repository,
    this.onReplayOnboarding,
  });

  final PantryMateController? controller;
  final PantryMateRepository? repository;
  final Future<void> Function()? onReplayOnboarding;

  @override
  State<PantryMateShell> createState() => _PantryMateShellState();
}

class _PantryMateShellState extends State<PantryMateShell> {
  static const _navItems = <FloatingNavItem>[
    FloatingNavItem(
      icon: Icons.home_outlined,
      selectedIcon: Icons.home_rounded,
      label: 'Home',
    ),
    FloatingNavItem(
      icon: Icons.kitchen_outlined,
      selectedIcon: Icons.kitchen_rounded,
      label: 'Pantry',
    ),
    FloatingNavItem(
      icon: Icons.calendar_month_outlined,
      selectedIcon: Icons.calendar_month_rounded,
      label: 'Meal Planner',
    ),
    FloatingNavItem(
      icon: Icons.shopping_basket_outlined,
      selectedIcon: Icons.shopping_basket_rounded,
      label: 'Shopping List',
    ),
    FloatingNavItem(
      icon: Icons.settings_outlined,
      selectedIcon: Icons.settings_rounded,
      label: 'Settings',
    ),
  ];

  late final PantryMateController _controller;
  late final bool _ownsController;

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    _controller = widget.controller ??
        PantryMateController(repository: widget.repository);
    _controller.addListener(_onControllerChanged);
    _controller.load();
  }

  @override
  void dispose() {
    _controller.removeListener(_onControllerChanged);
    if (_ownsController) {
      _controller.dispose();
    }
    super.dispose();
  }

  void _onControllerChanged() {
    final error = _controller.lastSaveError;
    if (error == null || !mounted) return;
    _controller.clearLastSaveError();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
  }

  Future<void> _openAddEntry({required bool toPantry}) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) => AddEntrySheet(
        toPantry: toPantry,
        defaultUnit: _controller.preferredUnit,
        checkDuplicate: toPantry
            ? null
            : (name) => _controller.checkDuplicatePurchase(name),
        onSave: (entry) => toPantry
            ? _controller.addPantryEntry(entry)
            : _controller.addGroceryEntry(entry),
      ),
    );
  }

  Future<void> _openEditPantryEntry(PantryEntry entry) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) => AddEntrySheet(
        toPantry: true,
        initialEntry: entry,
        onSave: _controller.updatePantryEntry,
      ),
    );
  }

  Future<void> _openEditGroceryEntry(PantryEntry entry) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) => AddEntrySheet(
        toPantry: false,
        initialEntry: entry,
        checkDuplicate: (name) => _controller.checkDuplicatePurchase(
          name,
          excludeShoppingId: entry.id,
        ),
        onSave: _controller.updateGroceryEntry,
      ),
    );
  }

  Future<void> _autoGenerateShoppingList() async {
    final result = await _controller.generateAutomaticShoppingList();
    if (!mounted) return;
    final message = result.addedCount == 0
        ? 'No missing meal ingredients or low-stock items to add.'
        : 'Added ${result.addedCount} ${result.addedCount == 1 ? 'item' : 'items'} '
            '(${result.fromMealsCount} from meals, ${result.fromLowStockCount} low stock).';
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _clearPurchasedGroceries() async {
    final cleared = await _controller.clearPurchasedGroceries();
    if (cleared == 0 || !mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            'Cleared $cleared purchased ${cleared == 1 ? 'item' : 'items'}.',
          ),
        ),
      );
  }

  Future<void> _openAddMealPlan({
    DateTime? date,
    String? mealType,
    RecipeEntry? recipe,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) => AddMealPlanSheet(
        recipes: _controller.recipes,
        initialDate: date,
        initialMealType: mealType,
        initialRecipe: recipe,
        onSave: _controller.addMealPlan,
      ),
    );
  }

  Future<void> _openEditMealPlan(MealPlanEntry entry) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) => AddMealPlanSheet(
        recipes: _controller.recipes,
        initialEntry: entry,
        onSave: _controller.updateMealPlan,
      ),
    );
  }

  Future<void> _openAddRecipe() {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) => AddRecipeSheet(onSave: _controller.addRecipe),
    );
  }

  Future<void> _openEditRecipe(RecipeEntry recipe) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) => AddRecipeSheet(
        initialRecipe: recipe,
        onSave: _controller.updateRecipe,
      ),
    );
  }

  Future<void> _removeRecipe(RecipeEntry recipe) async {
    await _controller.removeRecipe(recipe);
  }

  Future<void> _addMissingRecipeIngredients(RecipeEntry recipe) async {
    final added =
        await _controller.addMissingRecipeIngredientsToShoppingList(recipe);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            added == 0
                ? 'All ingredients are already in your pantry or Shopping List.'
                : 'Added $added missing ${added == 1 ? 'ingredient' : 'ingredients'} to your Shopping List.',
          ),
        ),
      );
  }

  Future<void> _incrementPantry(PantryEntry entry) async {
    await _controller.adjustPantryQuantity(entry, 1);
  }

  Future<void> _decrementPantry(PantryEntry entry) async {
    final wasAvailable = entry.isAvailable;
    final wasLow = entry.isLowStock(_controller.lowStockThreshold);
    final updated = await _controller.adjustPantryQuantity(entry, -1);
    if (updated == null || !mounted) return;

    if (!_controller.lowStockAlertsEnabled) return;

    final nowOut = updated.isOutOfStock;
    final nowLow = updated.isLowStock(_controller.lowStockThreshold);

    if (wasAvailable && nowOut) {
      _showReplenishmentSnackBar(
        updated,
        '${updated.name} is now out of stock.',
      );
    } else if (!wasLow && nowLow) {
      _showReplenishmentSnackBar(
        updated,
        '${updated.name} is running low (${updated.quantityLabel}).',
      );
    }
  }

  void _showReplenishmentSnackBar(PantryEntry entry, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          action: SnackBarAction(
            label: 'Add to list',
            textColor: AppColors.orange,
            onPressed: () => _restockPantry(entry),
          ),
        ),
      );
  }

  Future<void> _restockPantry(PantryEntry entry) async {
    if (_controller.isAlreadyOnShoppingList(entry.name)) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('${entry.name} is already on your Shopping List.'),
          ),
        );
      return;
    }
    final added = await _controller.addToShoppingListFromPantry(entry);
    if (!added || !mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Added ${entry.name} to your Shopping List.'),
        ),
      );
  }

  Future<void> _removeUnavailablePantry() async {
    final removed = await _controller.removeUnavailablePantryItems();
    if (removed == 0 || !mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            'Removed $removed unavailable ${removed == 1 ? 'item' : 'items'}.',
          ),
        ),
      );
  }

  Future<void> _removePantry(PantryEntry entry) async {
    await _controller.removePantryEntry(entry);
  }

  Future<void> _removeGrocery(PantryEntry entry) async {
    await _controller.removeGroceryEntry(entry);
  }

  Future<void> _toggleGrocery(PantryEntry entry) async {
    await _controller.toggleGroceryEntry(entry);
  }

  Future<void> _removeMealPlan(MealPlanEntry entry) async {
    await _controller.removeMealPlan(entry);
  }

  Future<void> _clearAllData() async {
    final cleared = await _controller.clearAllData();
    if (!cleared || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('All local data cleared.')),
    );
  }

  Future<void> _replayOnboarding() async {
    if (widget.onReplayOnboarding != null) {
      await widget.onReplayOnboarding!();
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        if (_controller.isLoading) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(color: AppColors.forest),
            ),
          );
        }

        final loadError = _controller.loadError;
        if (loadError != null) {
          return Scaffold(
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: ErrorState(
                  message: loadError,
                  onRetry: _controller.retryLoad,
                ),
              ),
            ),
          );
        }

        final pages = [
          HomePage(
            totalItems: _controller.totalPantryItems,
            availableItems: _controller.availablePantryItems,
            lowStockItems: _controller.lowStockPantryItems,
            shoppingListItems: _controller.remainingGroceriesCount,
            lowStockThreshold: _controller.lowStockThreshold,
            expiryWarningDays: _controller.expiryWarningDays,
            lowStockAlertsEnabled: _controller.lowStockAlertsEnabled,
            expiryAlertsEnabled: _controller.expiryAlertsEnabled,
            replenishmentItems: _controller.replenishmentItems,
            expiryAlertItems: _controller.expiryAlertItems,
            recentPantry: _controller.recentPantryItems,
            upcomingMeals: _controller.upcomingMeals,
            onAddPantry: () => _openAddEntry(toPantry: true),
            onPlanMeal: () => _openAddMealPlan(),
            onOpenPantryTab: () => _controller.selectTab(1),
            onOpenMealsTab: () => _controller.selectTab(2),
            onOpenShoppingTab: () => _controller.selectTab(3),
            onEditPantry: _openEditPantryEntry,
            onRestockPantry: _restockPantry,
            onRemovePantry: _removePantry,
            onRemoveMealPlan: _removeMealPlan,
          ),
          PantryPage(
            entries: _controller.pantry,
            lowStockThreshold: _controller.lowStockThreshold,
            expiryWarningDays: _controller.expiryWarningDays,
            lowStockAlertsEnabled: _controller.lowStockAlertsEnabled,
            expiryAlertsEnabled: _controller.expiryAlertsEnabled,
            replenishmentItems: _controller.replenishmentItems,
            expiryAlertItems: _controller.expiryAlertItems,
            onAdd: () => _openAddEntry(toPantry: true),
            onEdit: _openEditPantryEntry,
            onIncrement: _incrementPantry,
            onDecrement: _decrementPantry,
            onDelete: _removePantry,
            onRestock: _restockPantry,
            onRemoveUnavailable: _removeUnavailablePantry,
          ),
          MealsPage(
            entries: _controller.sortedMealPlans,
            recipes: _controller.recipes,
            checkRecipe: _controller.checkRecipe,
            onAddMeal: _openAddMealPlan,
            onEditMeal: _openEditMealPlan,
            onDeleteMeal: _removeMealPlan,
            onAddRecipe: _openAddRecipe,
            onEditRecipe: _openEditRecipe,
            onDeleteRecipe: _removeRecipe,
            onScheduleRecipe: (recipe) => _openAddMealPlan(recipe: recipe),
            onAddMissingIngredients: _addMissingRecipeIngredients,
          ),
          GroceriesPage(
            entries: _controller.groceries,
            pantryEntries: _controller.pantry,
            autoPreview: _controller.previewAutoShoppingAdditions(),
            onAdd: () => _openAddEntry(toPantry: false),
            onEdit: _openEditGroceryEntry,
            onDelete: _removeGrocery,
            onToggle: _toggleGrocery,
            onAutoGenerate: _autoGenerateShoppingList,
            onClearPurchased: _clearPurchasedGroceries,
          ),
          SettingsPage(
            preferredUnit: _controller.preferredUnit,
            lowStockThreshold: _controller.lowStockThreshold,
            expiryWarningDays: _controller.expiryWarningDays,
            lowStockAlertsEnabled: _controller.lowStockAlertsEnabled,
            expiryAlertsEnabled: _controller.expiryAlertsEnabled,
            pantryCount: _controller.totalPantryItems,
            unavailablePantryCount: _controller.outOfStockPantryItems,
            recipeCount: _controller.recipes.length,
            mealPlanCount: _controller.mealPlans.length,
            shoppingCount: _controller.groceries.length,
            purchasedShoppingCount: _controller.purchasedGroceriesCount,
            lastBackupAt: _controller.lastBackupAt,
            onPreferredUnitChanged: _controller.setPreferredUnit,
            onLowStockAlertsChanged: _controller.setLowStockAlertsEnabled,
            onExpiryAlertsChanged: _controller.setExpiryAlertsEnabled,
            onThresholdChanged: _controller.setLowStockThreshold,
            onExpiryWarningDaysChanged: _controller.setExpiryWarningDays,
            onExportBackup: _controller.exportBackupJson,
            onRestoreBackup: (json, mode) =>
                _controller.importBackupJson(json, mode: mode),
            onRemoveUnavailable: _removeUnavailablePantry,
            onClearPurchased: _clearPurchasedGroceries,
            onReplayOnboarding: _replayOnboarding,
            onClearAllData: _clearAllData,
          ),
        ];

        return Scaffold(
          extendBody: true,
          body: SafeArea(
            bottom: false,
            child: IndexedStack(
              index: _controller.selectedTab,
              children: pages,
            ),
          ),
          bottomNavigationBar: FloatingBottomNavBar(
            selectedIndex: _controller.selectedTab,
            onSelected: _controller.selectTab,
            items: _navItems,
          ),
        );
      },
    );
  }
}
