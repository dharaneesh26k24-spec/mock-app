import 'package:flutter/material.dart';
import 'package:pantrymate/core/constants/app_constants.dart';
import 'package:pantrymate/core/theme/app_colors.dart';
import 'package:pantrymate/data/models/meal_plan_entry.dart';
import 'package:pantrymate/data/models/recipe_entry.dart';
import 'package:pantrymate/features/meals/recipes_view.dart';
import 'package:pantrymate/features/shared/widgets/app_cards.dart';
import 'package:pantrymate/services/ingredient_checker.dart';

enum _PlannerSegment { schedule, recipes }

/// Meal Planner tab combining a daily meal scheduler and a recipe manager.
class MealsPage extends StatefulWidget {
  const MealsPage({
    super.key,
    required this.entries,
    required this.recipes,
    required this.checkRecipe,
    required this.onAddMeal,
    required this.onEditMeal,
    required this.onDeleteMeal,
    required this.onAddRecipe,
    required this.onEditRecipe,
    required this.onDeleteRecipe,
    required this.onScheduleRecipe,
    required this.onAddMissingIngredients,
  });

  final List<MealPlanEntry> entries;
  final List<RecipeEntry> recipes;
  final RecipeCheckSummary Function(RecipeEntry) checkRecipe;
  final void Function({DateTime? date, String? mealType}) onAddMeal;
  final void Function(MealPlanEntry) onEditMeal;
  final Future<void> Function(MealPlanEntry) onDeleteMeal;
  final VoidCallback onAddRecipe;
  final void Function(RecipeEntry) onEditRecipe;
  final Future<void> Function(RecipeEntry) onDeleteRecipe;
  final void Function(RecipeEntry) onScheduleRecipe;
  final Future<void> Function(RecipeEntry) onAddMissingIngredients;

  @override
  State<MealsPage> createState() => _MealsPageState();
}

class _MealsPageState extends State<MealsPage> {
  _PlannerSegment _segment = _PlannerSegment.schedule;
  late DateTime _selectedDate;
  late DateTime _weekStart;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedDate = DateTime(now.year, now.month, now.day);
    _weekStart = _selectedDate.subtract(
      Duration(days: _selectedDate.weekday - 1),
    );
  }

  void _shiftWeek(int weeks) {
    setState(() {
      _weekStart = _weekStart.add(Duration(days: 7 * weeks));
      _selectedDate = _weekStart;
    });
  }

  List<MealPlanEntry> _mealsFor(DateTime day) {
    final matches = widget.entries.where((meal) {
      return meal.plannedDate.year == day.year &&
          meal.plannedDate.month == day.month &&
          meal.plannedDate.day == day.day;
    }).toList();
    matches.sort(
      (a, b) => mealTypeOrder(a.mealType).compareTo(mealTypeOrder(b.mealType)),
    );
    return matches;
  }

  bool _hasMealsOn(DateTime day) {
    return widget.entries.any(
      (meal) =>
          meal.plannedDate.year == day.year &&
          meal.plannedDate.month == day.month &&
          meal.plannedDate.day == day.day,
    );
  }

  String _selectedDayHeading() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final diff = _selectedDate.difference(today).inDays;
    final formatted =
        '${weekdayShort(_selectedDate.weekday)}, ${formatDate(_selectedDate)}';
    if (diff == 0) return 'Today · $formatted';
    if (diff == 1) return 'Tomorrow · $formatted';
    return formatted;
  }

  void _openRecipeDetail(RecipeEntry recipe) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) => RecipeDetailSheet(
        recipe: recipe,
        checkSummary: widget.checkRecipe(recipe),
        onSchedule: () => widget.onScheduleRecipe(recipe),
        onEdit: () => widget.onEditRecipe(recipe),
        onAddMissingToShoppingList: () =>
            widget.onAddMissingIngredients(recipe),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return ListView(
      padding: const EdgeInsets.fromLTRB(22, 24, 22, 110),
      children: [
        const PageHeader(
          eyebrow: 'YOUR WEEK',
          title: 'Meal Planner',
          description:
              'Schedule daily meals and keep your favorite recipes in one place.',
        ),
        const SizedBox(height: 18),
        _SegmentedToggle(
          selected: _segment,
          onSelected: (value) => setState(() => _segment = value),
        ),
        const SizedBox(height: 20),
        if (_segment == _PlannerSegment.schedule) ...[
          Row(
            children: [
              CountBadge(
                label:
                    '${widget.entries.length} ${widget.entries.length == 1 ? 'meal' : 'meals'} planned',
              ),
              const Spacer(),
              FilledButton.icon(
                onPressed: () => widget.onAddMeal(date: _selectedDate),
                style: FilledButton.styleFrom(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Plan meal'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _WeekStrip(
            weekStart: _weekStart,
            selectedDate: _selectedDate,
            hasMealsOn: _hasMealsOn,
            onSelectDay: (day) => setState(() => _selectedDate = day),
            onPrevWeek: () => _shiftWeek(-1),
            onNextWeek: () => _shiftWeek(1),
          ),
          const SizedBox(height: 20),
          Text(_selectedDayHeading(), style: textTheme.titleMedium),
          const SizedBox(height: 12),
          ...AppConstants.mealTypes.map((mealType) {
            final slotMeals = _mealsFor(_selectedDate)
                .where((meal) => meal.mealType == mealType)
                .toList();
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _MealSlotCard(
                mealType: mealType,
                meals: slotMeals,
                onAdd: () => widget.onAddMeal(
                  date: _selectedDate,
                  mealType: mealType,
                ),
                onEditMeal: widget.onEditMeal,
                onDeleteMeal: widget.onDeleteMeal,
              ),
            );
          }),
          if (widget.entries.isEmpty) ...[
            const SizedBox(height: 8),
            LargeEmptyState(
              icon: Icons.calendar_month_outlined,
              title: 'Your meal plan is wide open',
              description:
                  'Add breakfast, lunch, dinner, or snack ideas for the days ahead.',
              buttonLabel: 'Plan your first meal',
              onPressed: () => widget.onAddMeal(date: _selectedDate),
            ),
          ],
        ] else ...[
          Row(
            children: [
              CountBadge(
                label:
                    '${widget.recipes.length} ${widget.recipes.length == 1 ? 'recipe' : 'recipes'}',
              ),
              const Spacer(),
              FilledButton.icon(
                onPressed: widget.onAddRecipe,
                style: FilledButton.styleFrom(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Add recipe'),
              ),
            ],
          ),
          const SizedBox(height: 18),
          if (widget.recipes.isEmpty)
            LargeEmptyState(
              icon: Icons.menu_book_outlined,
              title: 'No recipes saved yet',
              description:
                  'Save your favorite recipes with ingredients, quantities, and preparation steps.',
              buttonLabel: 'Add your first recipe',
              onPressed: widget.onAddRecipe,
            )
          else
            ...widget.recipes.map(
              (recipe) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: RecipeCard(
                  recipe: recipe,
                  checkSummary: widget.checkRecipe(recipe),
                  onTap: () => _openRecipeDetail(recipe),
                  onSchedule: () => widget.onScheduleRecipe(recipe),
                  onEdit: () => widget.onEditRecipe(recipe),
                  onDelete: () => widget.onDeleteRecipe(recipe),
                ),
              ),
            ),
        ],
      ],
    );
  }
}

class _SegmentedToggle extends StatelessWidget {
  const _SegmentedToggle({
    required this.selected,
    required this.onSelected,
  });

  final _PlannerSegment selected;
  final ValueChanged<_PlannerSegment> onSelected;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
        boxShadow: AppShadows.tile,
      ),
      child: Row(
        children: [
          Expanded(
            child: _SegmentButton(
              label: 'Schedule',
              icon: Icons.calendar_month_outlined,
              isSelected: selected == _PlannerSegment.schedule,
              onTap: () => onSelected(_PlannerSegment.schedule),
            ),
          ),
          Expanded(
            child: _SegmentButton(
              label: 'Recipes',
              icon: Icons.menu_book_outlined,
              isSelected: selected == _PlannerSegment.recipes,
              onTap: () => onSelected(_PlannerSegment.recipes),
            ),
          ),
        ],
      ),
    );
  }
}

class _SegmentButton extends StatelessWidget {
  const _SegmentButton({
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.forest : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 17,
              color: isSelected ? AppColors.white : AppColors.muted,
            ),
            const SizedBox(width: 7),
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: isSelected ? AppColors.white : AppColors.muted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WeekStrip extends StatelessWidget {
  const _WeekStrip({
    required this.weekStart,
    required this.selectedDate,
    required this.hasMealsOn,
    required this.onSelectDay,
    required this.onPrevWeek,
    required this.onNextWeek,
  });

  final DateTime weekStart;
  final DateTime selectedDate;
  final bool Function(DateTime) hasMealsOn;
  final ValueChanged<DateTime> onSelectDay;
  final VoidCallback onPrevWeek;
  final VoidCallback onNextWeek;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      radius: 22,
      padding: const EdgeInsets.fromLTRB(8, 10, 8, 12),
      shadows: AppShadows.tile,
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                tooltip: 'Previous week',
                onPressed: onPrevWeek,
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.chevron_left_rounded),
              ),
              Expanded(
                child: Text(
                  '${formatDate(weekStart)} – ${formatDate(weekStart.add(const Duration(days: 6)))}',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: AppColors.ink,
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ),
              IconButton(
                tooltip: 'Next week',
                onPressed: onNextWeek,
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.chevron_right_rounded),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: List.generate(7, (index) {
              final day = weekStart.add(Duration(days: index));
              final isSelected = day.year == selectedDate.year &&
                  day.month == selectedDate.month &&
                  day.day == selectedDate.day;
              final hasMeal = hasMealsOn(day);

              return Expanded(
                child: GestureDetector(
                  onTap: () => onSelectDay(day),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.symmetric(horizontal: 2),
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      color: isSelected ? AppColors.forest : AppColors.cream,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      children: [
                        Text(
                          weekdayShort(day.weekday).substring(0, 1),
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: isSelected
                                ? AppColors.sageDeep
                                : AppColors.muted,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${day.day}',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: isSelected ? AppColors.white : AppColors.ink,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Container(
                          width: 5,
                          height: 5,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: hasMeal
                                ? (isSelected
                                    ? AppColors.orange
                                    : AppColors.orangeDark)
                                : Colors.transparent,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }
}

class _MealSlotCard extends StatelessWidget {
  const _MealSlotCard({
    required this.mealType,
    required this.meals,
    required this.onAdd,
    required this.onEditMeal,
    required this.onDeleteMeal,
  });

  final String mealType;
  final List<MealPlanEntry> meals;
  final VoidCallback onAdd;
  final void Function(MealPlanEntry) onEditMeal;
  final Future<void> Function(MealPlanEntry) onDeleteMeal;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return AppCard(
      radius: 20,
      padding: const EdgeInsets.all(14),
      shadows: AppShadows.tile,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: meals.isEmpty ? AppColors.cream : AppColors.warmSand,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  mealTypeIcon(mealType),
                  color: meals.isEmpty ? AppColors.muted : AppColors.forest,
                  size: 19,
                ),
              ),
              const SizedBox(width: 10),
              Text(mealType, style: textTheme.titleSmall),
              const Spacer(),
              TextButton.icon(
                onPressed: onAdd,
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
                icon: const Icon(Icons.add_rounded, size: 16),
                label: Text(
                  meals.isEmpty ? 'Add' : 'Add more',
                  style: const TextStyle(fontSize: 12),
                ),
              ),
            ],
          ),
          if (meals.isNotEmpty) ...[
            const SizedBox(height: 8),
            ...meals.map(
              (meal) => Padding(
                padding: const EdgeInsets.only(top: 6),
                child: InkWell(
                  onTap: () => onEditMeal(meal),
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.cream,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                meal.title,
                                style: textTheme.titleSmall?.copyWith(
                                  fontSize: 13.5,
                                ),
                              ),
                              if (meal.notes.trim().isNotEmpty ||
                                  meal.recipeId != null)
                                Padding(
                                  padding: const EdgeInsets.only(top: 2),
                                  child: Text(
                                    [
                                      if (meal.recipeId != null) 'Saved recipe',
                                      if (meal.notes.trim().isNotEmpty)
                                        meal.notes.trim(),
                                    ].join(' · '),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: textTheme.bodySmall,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Remove ${meal.title}',
                          onPressed: () => onDeleteMeal(meal),
                          visualDensity: VisualDensity.compact,
                          icon: const Icon(
                            Icons.close_rounded,
                            size: 18,
                            color: AppColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Rounded list row card displaying a single planned meal (used on Home).
class MealPlanTile extends StatelessWidget {
  const MealPlanTile({
    super.key,
    required this.entry,
    required this.onDelete,
  });

  final MealPlanEntry entry;
  final Future<void> Function() onDelete;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final trimmedNotes = entry.notes.trim();
    final subtitle = trimmedNotes.isEmpty
        ? '${entry.mealType} · ${formatDate(entry.plannedDate)}'
        : '${entry.mealType} · ${formatDate(entry.plannedDate)} · $trimmedNotes';

    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      radius: 19,
      shadows: AppShadows.tile,
      child: Row(
        children: [
          Container(
            width: 41,
            height: 41,
            decoration: BoxDecoration(
              color: AppColors.warmSand,
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(
              mealTypeIcon(entry.mealType),
              color: AppColors.forest,
              size: 20,
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(entry.title, style: textTheme.titleSmall),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: textTheme.bodySmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Remove ${entry.title}',
            onPressed: onDelete,
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.more_horiz_rounded, color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}

/// Modal bottom sheet for scheduling or editing a meal plan entry.
class AddMealPlanSheet extends StatefulWidget {
  const AddMealPlanSheet({
    super.key,
    required this.onSave,
    this.recipes = const [],
    this.initialDate,
    this.initialMealType,
    this.initialRecipe,
    this.initialEntry,
  });

  final Future<bool> Function(MealPlanEntry) onSave;
  final List<RecipeEntry> recipes;
  final DateTime? initialDate;
  final String? initialMealType;
  final RecipeEntry? initialRecipe;
  final MealPlanEntry? initialEntry;

  @override
  State<AddMealPlanSheet> createState() => _AddMealPlanSheetState();
}

class _AddMealPlanSheetState extends State<AddMealPlanSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _notesController;
  late String _mealType;
  late DateTime _plannedDate;
  String? _selectedRecipeId;
  bool _isSaving = false;

  bool get _isEditing => widget.initialEntry != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.initialEntry;
    final linkedRecipe = widget.initialRecipe;
    _titleController = TextEditingController(
      text: existing?.title ?? linkedRecipe?.title ?? '',
    );
    _notesController = TextEditingController(text: existing?.notes ?? '');
    _mealType = existing?.mealType ??
        widget.initialMealType ??
        linkedRecipe?.category ??
        'Dinner';
    if (!AppConstants.mealTypes.contains(_mealType)) {
      _mealType = 'Dinner';
    }
    _plannedDate = existing?.plannedDate ?? widget.initialDate ?? DateTime.now();
    _selectedRecipeId = existing?.recipeId ?? linkedRecipe?.id;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate() || _isSaving) return;
    setState(() => _isSaving = true);
    final normalizedDate = DateTime(
      _plannedDate.year,
      _plannedDate.month,
      _plannedDate.day,
    );
    final existing = widget.initialEntry;
    final entry = existing != null
        ? existing.copyWith(
            title: _titleController.text.trim(),
            mealType: _mealType,
            plannedDate: normalizedDate,
            notes: _notesController.text.trim(),
            recipeId: _selectedRecipeId,
            clearRecipeId: _selectedRecipeId == null,
          )
        : MealPlanEntry(
            id: DateTime.now().microsecondsSinceEpoch.toString(),
            title: _titleController.text.trim(),
            mealType: _mealType,
            plannedDate: normalizedDate,
            notes: _notesController.text.trim(),
            recipeId: _selectedRecipeId,
          );
    final saved = await widget.onSave(entry);
    if (!mounted) return;
    if (saved) {
      Navigator.of(context).pop();
    } else {
      setState(() => _isSaving = false);
    }
  }

  Future<void> _selectDate() async {
    final now = DateTime.now();
    final selected = await showDatePicker(
      context: context,
      initialDate: _plannedDate,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 5),
      helpText: 'PLANNED DATE',
    );
    if (selected != null) setState(() => _plannedDate = selected);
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
                const SizedBox(height: 22),
                Text(
                  _isEditing ? 'Edit planned meal' : 'Plan a meal',
                  style: textTheme.headlineSmall,
                ),
                const SizedBox(height: 6),
                Text(
                  'Keep upcoming meals organized alongside your pantry.',
                  style: textTheme.bodyMedium,
                ),
                const SizedBox(height: 21),
                if (widget.recipes.isNotEmpty) ...[
                  DropdownButtonFormField<String?>(
                    value: widget.recipes
                            .any((recipe) => recipe.id == _selectedRecipeId)
                        ? _selectedRecipeId
                        : null,
                    decoration: const InputDecoration(
                      labelText: 'Choose saved recipe (optional)',
                    ),
                    items: [
                      const DropdownMenuItem<String?>(
                        value: null,
                        child: Text('Custom meal'),
                      ),
                      ...widget.recipes.map(
                        (recipe) => DropdownMenuItem<String?>(
                          value: recipe.id,
                          child: Text(
                            recipe.title,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ],
                    onChanged: (value) {
                      setState(() {
                        _selectedRecipeId = value;
                        if (value != null) {
                          final picked = widget.recipes
                              .firstWhere((recipe) => recipe.id == value);
                          _titleController.text = picked.title;
                          if (AppConstants.mealTypes
                              .contains(picked.category)) {
                            _mealType = picked.category;
                          }
                        }
                      });
                    },
                  ),
                  const SizedBox(height: 13),
                ],
                TextFormField(
                  controller: _titleController,
                  autofocus: !_isEditing && _titleController.text.isEmpty,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Meal name',
                    hintText: 'e.g. Vegetable stir-fry',
                  ),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Add a meal name'
                      : null,
                ),
                const SizedBox(height: 13),
                DropdownButtonFormField<String>(
                  value: _mealType,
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
                    if (value != null) setState(() => _mealType = value);
                  },
                ),
                const SizedBox(height: 13),
                OutlinedButton.icon(
                  onPressed: _selectDate,
                  icon: const Icon(Icons.event_outlined, size: 18),
                  label: Text('Planned for ${formatDate(_plannedDate)}'),
                ),
                const SizedBox(height: 13),
                TextFormField(
                  controller: _notesController,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Notes (optional)',
                    hintText: 'Ingredients or prep reminders',
                  ),
                  maxLines: 2,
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
                              ? 'Update meal'
                              : 'Save meal',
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
