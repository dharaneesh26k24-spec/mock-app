import 'package:flutter/material.dart';
import 'package:pantrymate/core/constants/app_constants.dart';
import 'package:pantrymate/core/theme/app_colors.dart';
import 'package:pantrymate/data/models/recipe_entry.dart';
import 'package:pantrymate/features/shared/widgets/app_cards.dart';
import 'package:pantrymate/services/ingredient_checker.dart';

/// Rounded card displaying a saved recipe summary.
class RecipeCard extends StatelessWidget {
  const RecipeCard({
    super.key,
    required this.recipe,
    required this.checkSummary,
    required this.onTap,
    required this.onSchedule,
    required this.onEdit,
    required this.onDelete,
  });

  final RecipeEntry recipe;
  final RecipeCheckSummary checkSummary;
  final VoidCallback onTap;
  final VoidCallback onSchedule;
  final VoidCallback onEdit;
  final Future<void> Function() onDelete;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final metaParts = <String>[
      recipe.category,
      '${recipe.ingredients.length} ${recipe.ingredients.length == 1 ? 'ingredient' : 'ingredients'}',
      if (recipe.prepMinutes != null) '${recipe.prepMinutes} min',
      if (recipe.servings != null) '${recipe.servings} srv',
    ];

    return GestureDetector(
      onTap: onTap,
      child: AppCard(
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 14),
        radius: 20,
        shadows: AppShadows.tile,
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppColors.orangeSoft,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(
                mealTypeIcon(recipe.category),
                color: AppColors.orangeDark,
                size: 21,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    recipe.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.titleSmall,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    metaParts.join(' · '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodySmall,
                  ),
                  if (checkSummary.results.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: checkSummary.isReadyToCook
                            ? AppColors.leafSoft
                            : AppColors.orangeSoft,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            checkSummary.isReadyToCook
                                ? Icons.check_circle_rounded
                                : Icons.shopping_cart_outlined,
                            size: 12,
                            color: checkSummary.isReadyToCook
                                ? AppColors.leafDark
                                : AppColors.orangeDark,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            checkSummary.isReadyToCook
                                ? 'All ingredients on hand'
                                : '${checkSummary.missingCount} missing',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: checkSummary.isReadyToCook
                                  ? AppColors.leafDark
                                  : AppColors.orangeDark,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            PopupMenuButton<String>(
              tooltip: 'Options for ${recipe.title}',
              color: AppColors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              icon: const Icon(
                Icons.more_horiz_rounded,
                color: AppColors.muted,
              ),
              onSelected: (value) async {
                if (value == 'view') {
                  onTap();
                } else if (value == 'schedule') {
                  onSchedule();
                } else if (value == 'edit') {
                  onEdit();
                } else if (value == 'delete') {
                  await onDelete();
                }
              },
              itemBuilder: (context) => const [
                PopupMenuItem(
                  value: 'view',
                  child: Row(
                    children: [
                      Icon(Icons.menu_book_outlined, size: 18),
                      SizedBox(width: 10),
                      Text('View recipe'),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'schedule',
                  child: Row(
                    children: [
                      Icon(Icons.calendar_month_outlined, size: 18),
                      SizedBox(width: 10),
                      Text('Schedule meal'),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'edit',
                  child: Row(
                    children: [
                      Icon(Icons.edit_outlined, size: 18),
                      SizedBox(width: 10),
                      Text('Edit recipe'),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'delete',
                  child: Row(
                    children: [
                      Icon(
                        Icons.delete_outline_rounded,
                        size: 18,
                        color: AppColors.error,
                      ),
                      SizedBox(width: 10),
                      Text(
                        'Delete',
                        style: TextStyle(color: AppColors.error),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Modal bottom sheet showing full recipe ingredients and preparation steps.
class RecipeDetailSheet extends StatelessWidget {
  const RecipeDetailSheet({
    super.key,
    required this.recipe,
    required this.checkSummary,
    required this.onSchedule,
    required this.onEdit,
    required this.onAddMissingToShoppingList,
  });

  final RecipeEntry recipe;
  final RecipeCheckSummary checkSummary;
  final VoidCallback onSchedule;
  final VoidCallback onEdit;
  final Future<void> Function() onAddMissingToShoppingList;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return SafeArea(
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.72,
        minChildSize: 0.45,
        maxChildSize: 0.92,
        builder: (context, scrollController) {
          return ListView(
            controller: scrollController,
            padding: const EdgeInsets.fromLTRB(22, 12, 22, 24),
            children: [
              const SheetHandle(),
              const SizedBox(height: 20),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          recipe.category.toUpperCase(),
                          style: textTheme.labelSmall,
                        ),
                        const SizedBox(height: 6),
                        Text(recipe.title, style: textTheme.headlineSmall),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Edit recipe',
                    onPressed: () {
                      Navigator.of(context).pop();
                      onEdit();
                    },
                    icon: const Icon(
                      Icons.edit_outlined,
                      color: AppColors.forest,
                    ),
                  ),
                ],
              ),
              if (recipe.prepMinutes != null || recipe.servings != null) ...[
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (recipe.prepMinutes != null)
                      _MetaPill(
                        icon: Icons.schedule_rounded,
                        label: '${recipe.prepMinutes} min',
                      ),
                    if (recipe.servings != null)
                      _MetaPill(
                        icon: Icons.people_outline_rounded,
                        label:
                            '${recipe.servings} ${recipe.servings == 1 ? 'serving' : 'servings'}',
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 22),
              Row(
                children: [
                  Text('Ingredients', style: textTheme.titleMedium),
                  const Spacer(),
                  if (checkSummary.results.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: checkSummary.isReadyToCook
                            ? AppColors.leafSoft
                            : AppColors.orangeSoft,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        checkSummary.isReadyToCook
                            ? 'Ready to cook'
                            : '${checkSummary.missingCount} of ${checkSummary.results.length} missing',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: checkSummary.isReadyToCook
                              ? AppColors.leafDark
                              : AppColors.orangeDark,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              if (checkSummary.results.isEmpty)
                Text(
                  'No ingredients listed yet.',
                  style: textTheme.bodyMedium,
                )
              else
                AppCard(
                  radius: 18,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  color: AppColors.cream,
                  shadows: const [],
                  child: Column(
                    children: List.generate(checkSummary.results.length, (i) {
                      final result = checkSummary.results[i];
                      final ingredient = result.ingredient;
                      final statusIcon = switch (result.availability) {
                        IngredientAvailability.available =>
                          Icons.check_circle_rounded,
                        IngredientAvailability.insufficient =>
                          Icons.timelapse_rounded,
                        IngredientAvailability.missing =>
                          Icons.radio_button_unchecked_rounded,
                      };
                      final statusColor = switch (result.availability) {
                        IngredientAvailability.available => AppColors.leafDark,
                        IngredientAvailability.insufficient =>
                          AppColors.amberDark,
                        IngredientAvailability.missing => AppColors.orangeDark,
                      };
                      return Column(
                        children: [
                          if (i > 0) const Divider(),
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            child: Row(
                              children: [
                                Icon(statusIcon, size: 18, color: statusColor),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        ingredient.name,
                                        style: textTheme.bodyLarge?.copyWith(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      Text(
                                        result.statusLabel,
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                          color: statusColor,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Text(
                                  ingredient.quantityLabel,
                                  style: textTheme.labelMedium?.copyWith(
                                    color: AppColors.muted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      );
                    }),
                  ),
                ),
              const SizedBox(height: 22),
              Text('Preparation instructions', style: textTheme.titleMedium),
              const SizedBox(height: 10),
              AppCard(
                radius: 18,
                padding: const EdgeInsets.all(15),
                color: AppColors.cream,
                shadows: const [],
                child: Text(
                  recipe.instructions.trim().isEmpty
                      ? 'No preparation instructions added yet.'
                      : recipe.instructions.trim(),
                  style: textTheme.bodyLarge?.copyWith(
                    fontSize: 14,
                    height: 1.55,
                  ),
                ),
              ),
              const SizedBox(height: 22),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        Navigator.of(context).pop();
                        await onAddMissingToShoppingList();
                      },
                      icon: const Icon(
                        Icons.add_shopping_cart_rounded,
                        size: 18,
                      ),
                      label: const Text('Add missing'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () {
                        Navigator.of(context).pop();
                        onSchedule();
                      },
                      icon: const Icon(
                        Icons.calendar_month_outlined,
                        size: 18,
                      ),
                      label: const Text('Schedule meal'),
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

class _MetaPill extends StatelessWidget {
  const _MetaPill({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.sage,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: AppColors.forest),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: AppColors.forest,
            ),
          ),
        ],
      ),
    );
  }
}

class _IngredientDraft {
  _IngredientDraft({
    String name = '',
    String quantity = '1',
    String unit = 'pcs',
  })  : nameController = TextEditingController(text: name),
        quantityController = TextEditingController(text: quantity),
        unit = AppConstants.measurementUnits.contains(unit)
            ? unit
            : AppConstants.measurementUnits.first;

  final TextEditingController nameController;
  final TextEditingController quantityController;
  String unit;

  void dispose() {
    nameController.dispose();
    quantityController.dispose();
  }
}

/// Modal bottom sheet form to create or edit a recipe with dynamic ingredients.
class AddRecipeSheet extends StatefulWidget {
  const AddRecipeSheet({
    super.key,
    required this.onSave,
    this.initialRecipe,
  });

  final Future<bool> Function(RecipeEntry) onSave;
  final RecipeEntry? initialRecipe;

  @override
  State<AddRecipeSheet> createState() => _AddRecipeSheetState();
}

class _AddRecipeSheetState extends State<AddRecipeSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _prepController;
  late final TextEditingController _servingsController;
  late final TextEditingController _instructionsController;
  late String _category;
  late final List<_IngredientDraft> _ingredients;
  String? _ingredientError;
  bool _isSaving = false;

  bool get _isEditing => widget.initialRecipe != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.initialRecipe;
    _titleController = TextEditingController(text: existing?.title ?? '');
    _prepController = TextEditingController(
      text: existing?.prepMinutes?.toString() ?? '',
    );
    _servingsController = TextEditingController(
      text: existing?.servings?.toString() ?? '',
    );
    _instructionsController = TextEditingController(
      text: existing?.instructions ?? '',
    );
    _category = (existing != null &&
            AppConstants.mealTypes.contains(existing.category))
        ? existing.category
        : 'Dinner';
    if (existing != null && existing.ingredients.isNotEmpty) {
      _ingredients = existing.ingredients
          .map(
            (item) => _IngredientDraft(
              name: item.name,
              quantity: item.quantity,
              unit: item.unit,
            ),
          )
          .toList();
    } else {
      _ingredients = [_IngredientDraft()];
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _prepController.dispose();
    _servingsController.dispose();
    _instructionsController.dispose();
    for (final draft in _ingredients) {
      draft.dispose();
    }
    super.dispose();
  }

  void _addIngredientRow() {
    setState(() {
      _ingredientError = null;
      _ingredients.add(_IngredientDraft());
    });
  }

  void _removeIngredientRow(int index) {
    if (_ingredients.length <= 1) return;
    setState(() {
      final removed = _ingredients.removeAt(index);
      removed.dispose();
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate() || _isSaving) return;

    final parsedIngredients = <RecipeIngredient>[];
    for (final draft in _ingredients) {
      final name = draft.nameController.text.trim();
      final qty = draft.quantityController.text.trim();
      if (name.isEmpty) continue;
      parsedIngredients.add(
        RecipeIngredient(
          name: name,
          quantity: qty.isEmpty ? '1' : qty,
          unit: draft.unit,
        ),
      );
    }

    if (parsedIngredients.isEmpty) {
      setState(() => _ingredientError = 'Add at least one ingredient.');
      return;
    }

    setState(() {
      _ingredientError = null;
      _isSaving = true;
    });

    final now = DateTime.now();
    final prep = int.tryParse(_prepController.text.trim());
    final servings = int.tryParse(_servingsController.text.trim());
    final existing = widget.initialRecipe;

    final recipe = existing != null
        ? existing.copyWith(
            title: _titleController.text.trim(),
            category: _category,
            ingredients: parsedIngredients,
            instructions: _instructionsController.text.trim(),
            prepMinutes: prep,
            clearPrepMinutes: prep == null,
            servings: servings,
            clearServings: servings == null,
          )
        : RecipeEntry(
            id: now.microsecondsSinceEpoch.toString(),
            title: _titleController.text.trim(),
            category: _category,
            ingredients: parsedIngredients,
            instructions: _instructionsController.text.trim(),
            prepMinutes: prep,
            servings: servings,
            createdAt: now,
          );

    final saved = await widget.onSave(recipe);
    if (!mounted) return;
    if (saved) {
      Navigator.of(context).pop();
    } else {
      setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final textTheme = Theme.of(context).textTheme;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(22, 12, 22, 20 + bottomInset),
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const SheetHandle(),
                const SizedBox(height: 20),
                Text(
                  _isEditing ? 'Edit recipe' : 'Add recipe',
                  style: textTheme.headlineSmall,
                ),
                const SizedBox(height: 6),
                Text(
                  'Save ingredients, quantities, and preparation steps.',
                  style: textTheme.bodyMedium,
                ),
                const SizedBox(height: 20),
                TextFormField(
                  controller: _titleController,
                  autofocus: !_isEditing,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Recipe name',
                    hintText: 'e.g. Tomato basil pasta',
                  ),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Add a recipe name'
                      : null,
                ),
                const SizedBox(height: 13),
                DropdownButtonFormField<String>(
                  value: _category,
                  decoration: const InputDecoration(labelText: 'Meal type'),
                  items: AppConstants.mealTypes
                      .map(
                        (type) => DropdownMenuItem(
                          value: type,
                          child: Text(type),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) setState(() => _category = value);
                  },
                ),
                const SizedBox(height: 13),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _prepController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Prep min (opt)',
                          hintText: '20',
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _servingsController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Servings (opt)',
                          hintText: '2',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Text('Ingredients', style: textTheme.titleSmall),
                    const Spacer(),
                    TextButton.icon(
                      onPressed: _addIngredientRow,
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: const Text('Add row'),
                    ),
                  ],
                ),
                ...List.generate(_ingredients.length, (index) {
                  final draft = _ingredients[index];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.cream,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: TextFormField(
                                  controller: draft.nameController,
                                  textCapitalization:
                                      TextCapitalization.sentences,
                                  decoration: const InputDecoration(
                                    labelText: 'Ingredient',
                                    hintText: 'e.g. Pasta',
                                    filled: true,
                                    fillColor: AppColors.white,
                                  ),
                                ),
                              ),
                              if (_ingredients.length > 1)
                                IconButton(
                                  tooltip: 'Remove ingredient',
                                  onPressed: () => _removeIngredientRow(index),
                                  icon: const Icon(
                                    Icons.close_rounded,
                                    color: AppColors.muted,
                                    size: 19,
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: TextFormField(
                                  controller: draft.quantityController,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                                  decoration: const InputDecoration(
                                    labelText: 'Qty',
                                    hintText: '200',
                                    filled: true,
                                    fillColor: AppColors.white,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: DropdownButtonFormField<String>(
                                  value: draft.unit,
                                  decoration: const InputDecoration(
                                    labelText: 'Unit',
                                    filled: true,
                                    fillColor: AppColors.white,
                                  ),
                                  items: AppConstants.measurementUnits
                                      .map(
                                        (unit) => DropdownMenuItem(
                                          value: unit,
                                          child: Text(unit),
                                        ),
                                      )
                                      .toList(),
                                  onChanged: (value) {
                                    if (value != null) {
                                      setState(() => draft.unit = value);
                                    }
                                  },
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                }),
                if (_ingredientError != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      _ingredientError!,
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.error,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _instructionsController,
                  textCapitalization: TextCapitalization.sentences,
                  minLines: 3,
                  maxLines: 6,
                  decoration: const InputDecoration(
                    labelText: 'Preparation instructions',
                    hintText: 'Step-by-step cooking notes...',
                    alignLabelWithHint: true,
                  ),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Add preparation instructions'
                      : null,
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _isSaving ? null : _submit,
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 15),
                    ),
                    child: Text(
                      _isSaving
                          ? 'Saving...'
                          : _isEditing
                              ? 'Update recipe'
                              : 'Save recipe',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
