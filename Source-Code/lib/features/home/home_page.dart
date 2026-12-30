import 'package:flutter/material.dart';
import 'package:pantrymate/core/constants/app_constants.dart';
import 'package:pantrymate/core/theme/app_colors.dart';
import 'package:pantrymate/data/models/meal_plan_entry.dart';
import 'package:pantrymate/data/models/pantry_entry.dart';
import 'package:pantrymate/features/meals/meals_page.dart';
import 'package:pantrymate/features/shared/widgets/app_cards.dart';
import 'package:pantrymate/features/shared/widgets/entry_list_page.dart';
import 'package:pantrymate/features/shared/widgets/inventory_alerts.dart';
import 'package:pantrymate/features/shared/widgets/pantrymate_logo.dart';

/// Colorful PantryMate dashboard with stats, shortcuts, and previews.
class HomePage extends StatelessWidget {
  const HomePage({
    super.key,
    required this.totalItems,
    required this.availableItems,
    required this.lowStockItems,
    required this.shoppingListItems,
    required this.lowStockThreshold,
    required this.expiryWarningDays,
    required this.lowStockAlertsEnabled,
    required this.expiryAlertsEnabled,
    required this.replenishmentItems,
    required this.expiryAlertItems,
    required this.recentPantry,
    required this.upcomingMeals,
    required this.onAddPantry,
    required this.onPlanMeal,
    required this.onOpenPantryTab,
    required this.onOpenMealsTab,
    required this.onOpenShoppingTab,
    required this.onEditPantry,
    required this.onRestockPantry,
    required this.onRemovePantry,
    required this.onRemoveMealPlan,
  });

  final int totalItems;
  final int availableItems;
  final int lowStockItems;
  final int shoppingListItems;
  final int lowStockThreshold;
  final int expiryWarningDays;
  final bool lowStockAlertsEnabled;
  final bool expiryAlertsEnabled;
  final List<PantryEntry> replenishmentItems;
  final List<PantryEntry> expiryAlertItems;
  final List<PantryEntry> recentPantry;
  final List<MealPlanEntry> upcomingMeals;
  final VoidCallback onAddPantry;
  final VoidCallback onPlanMeal;
  final VoidCallback onOpenPantryTab;
  final VoidCallback onOpenMealsTab;
  final VoidCallback onOpenShoppingTab;
  final void Function(PantryEntry) onEditPantry;
  final Future<void> Function(PantryEntry) onRestockPantry;
  final Future<void> Function(PantryEntry) onRemovePantry;
  final Future<void> Function(MealPlanEntry) onRemoveMealPlan;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final now = DateTime.now();

    return ListView(
      padding: const EdgeInsets.fromLTRB(22, 14, 22, 110),
      children: [
        Row(
          children: [
            const PantryMateLogo(size: 42),
            const SizedBox(width: 11),
            Text(
              AppConstants.appName,
              style: textTheme.titleLarge?.copyWith(
                color: AppColors.forestDark,
                fontSize: 21,
                letterSpacing: -0.7,
              ),
            ),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(AppRadii.pill),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.wb_sunny_rounded,
                    size: 16,
                    color: AppColors.orange,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    weekdayShort(now.weekday),
                    style: textTheme.labelMedium?.copyWith(
                      color: AppColors.muted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        Text(
          greetingForHour(now.hour),
          style: textTheme.labelSmall?.copyWith(
            color: AppColors.muted,
            fontSize: 12,
            letterSpacing: 0.9,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          'A little more in order.',
          style: textTheme.displaySmall?.copyWith(fontSize: 29),
        ),
        const SizedBox(height: 18),
        _HeroCard(
          totalItems: totalItems,
          upcomingMealCount: upcomingMeals.length,
          shoppingListItems: shoppingListItems,
          onAddItems: onAddPantry,
          onPlanMeal: onPlanMeal,
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(
              child: _DashboardStatCard(
                icon: Icons.inventory_2_rounded,
                label: 'Total Items',
                value: '$totalItems',
                backgroundColor: AppColors.sage,
                accentColor: AppColors.forest,
                iconBgColor: AppColors.white,
                onTap: onOpenPantryTab,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _DashboardStatCard(
                icon: Icons.check_circle_rounded,
                label: 'Available Items',
                value: '$availableItems',
                backgroundColor: AppColors.leafSoft,
                accentColor: AppColors.leafDark,
                iconBgColor: AppColors.white,
                onTap: onOpenPantryTab,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _DashboardStatCard(
                icon: Icons.warning_amber_rounded,
                label: 'Low Stock Items',
                value: '$lowStockItems',
                backgroundColor: AppColors.orangeSoft,
                accentColor: AppColors.orangeDark,
                iconBgColor: AppColors.white,
                onTap: onOpenPantryTab,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _DashboardStatCard(
                icon: Icons.shopping_basket_rounded,
                label: 'Shopping List Items',
                value: '$shoppingListItems',
                backgroundColor: AppColors.amberSoft,
                accentColor: AppColors.amberDark,
                iconBgColor: AppColors.white,
                onTap: onOpenShoppingTab,
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(
              child: _ShortcutCard(
                icon: Icons.add_circle_outline_rounded,
                label: 'Add Items',
                subtitle: 'Stock your pantry',
                filled: true,
                onTap: onAddPantry,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _ShortcutCard(
                icon: Icons.shopping_basket_outlined,
                label: 'View Shopping List',
                subtitle: shoppingListItems == 1
                    ? '1 item to buy'
                    : '$shoppingListItems items to buy',
                filled: false,
                onTap: onOpenShoppingTab,
              ),
            ),
          ],
        ),
        if (expiryAlertsEnabled && expiryAlertItems.isNotEmpty) ...[
          const SizedBox(height: 18),
          ExpiryAlertBanner(
            items: expiryAlertItems,
            warningDays: expiryWarningDays,
            onViewAll: onOpenPantryTab,
          ),
        ],
        if (lowStockAlertsEnabled && replenishmentItems.isNotEmpty) ...[
          const SizedBox(height: 12),
          LowStockAlertBanner(
            items: replenishmentItems,
            lowStockThreshold: lowStockThreshold,
            onRestock: onRestockPantry,
            onViewAll: onOpenPantryTab,
          ),
        ],
        const SizedBox(height: 24),
        SectionHeading(
          title: 'Recent Pantry Items',
          actionLabel: recentPantry.isEmpty ? null : 'See all',
          onAction: onOpenPantryTab,
        ),
        const SizedBox(height: 12),
        if (recentPantry.isEmpty)
          EmptyCard(
            icon: Icons.shelves,
            title: 'Your shelves are yours to fill',
            description:
                'Keep track of what you have and make every grocery run count.',
            buttonLabel: 'Add your first item',
            onPressed: onAddPantry,
          )
        else
          ...recentPantry.take(3).map(
                (entry) => Padding(
                  padding: const EdgeInsets.only(bottom: 9),
                  child: EntryTile(
                    entry: entry,
                    icon: categoryIcon(entry.category),
                    lowStockThreshold: lowStockThreshold,
                    expiryWarningDays: expiryWarningDays,
                    onEdit: () => onEditPantry(entry),
                    onRestock: () => onRestockPantry(entry),
                    trailing: Text(
                      entry.quantityLabel,
                      style: textTheme.labelMedium?.copyWith(
                        color: AppColors.muted,
                        fontSize: 12.5,
                      ),
                    ),
                    onDelete: () => onRemovePantry(entry),
                  ),
                ),
              ),
        const SizedBox(height: 24),
        SectionHeading(
          title: 'Upcoming Meals',
          actionLabel: upcomingMeals.isEmpty ? null : 'See all',
          onAction: onOpenMealsTab,
        ),
        const SizedBox(height: 12),
        if (upcomingMeals.isEmpty)
          EmptyCard(
            icon: Icons.calendar_month_outlined,
            title: 'No meals planned yet',
            description:
                'Map out upcoming meals around the ingredients in your kitchen.',
            buttonLabel: 'Plan your first meal',
            onPressed: onPlanMeal,
          )
        else
          ...upcomingMeals.take(3).map(
                (entry) => Padding(
                  padding: const EdgeInsets.only(bottom: 9),
                  child: MealPlanTile(
                    entry: entry,
                    onDelete: () => onRemoveMealPlan(entry),
                  ),
                ),
              ),
      ],
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({
    required this.totalItems,
    required this.upcomingMealCount,
    required this.shoppingListItems,
    required this.onAddItems,
    required this.onPlanMeal,
  });

  final int totalItems;
  final int upcomingMealCount;
  final int shoppingListItems;
  final VoidCallback onAddItems;
  final VoidCallback onPlanMeal;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.forest, AppColors.forestDark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(AppRadii.hero),
        boxShadow: AppShadows.hero,
      ),
      child: Stack(
        children: [
          Positioned(
            right: -22,
            top: -32,
            child: Container(
              width: 156,
              height: 156,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: AppColors.white.withOpacity(0.09),
                  width: 25,
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(21, 22, 21, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppColors.white.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(AppRadii.lg),
                  ),
                  child: Text(
                    'YOUR KITCHEN, IN GOOD HANDS',
                    style: textTheme.labelSmall?.copyWith(
                      color: AppColors.sageDeep,
                      fontSize: 9,
                      letterSpacing: 1.1,
                    ),
                  ),
                ),
                const SizedBox(height: 13),
                Text(
                  'Good food starts\nwith a little care.',
                  style: textTheme.headlineMedium?.copyWith(
                    color: AppColors.white,
                    fontSize: 24,
                    height: 1.14,
                    letterSpacing: -0.6,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '$totalItems in pantry · $upcomingMealCount upcoming meals · $shoppingListItems to buy',
                  style: textTheme.bodySmall?.copyWith(
                    color: AppColors.sageMuted,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 18),
                Wrap(
                  spacing: 9,
                  runSpacing: 9,
                  children: [
                    _HeroAction(
                      label: 'Add to pantry',
                      icon: Icons.add_rounded,
                      filled: true,
                      onPressed: onAddItems,
                    ),
                    _HeroAction(
                      label: 'Plan a meal',
                      icon: Icons.calendar_month_outlined,
                      filled: false,
                      onPressed: onPlanMeal,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroAction extends StatelessWidget {
  const _HeroAction({
    required this.label,
    required this.icon,
    required this.filled,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final bool filled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return FilledButton.icon(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor:
            filled ? AppColors.white : AppColors.white.withOpacity(0.12),
        foregroundColor: filled ? AppColors.forest : AppColors.white,
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: Theme.of(context).textTheme.labelMedium?.copyWith(
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
      ),
      icon: Icon(icon, size: 17),
      label: Text(label),
    );
  }
}

class _DashboardStatCard extends StatelessWidget {
  const _DashboardStatCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.backgroundColor,
    required this.accentColor,
    required this.iconBgColor,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color backgroundColor;
  final Color accentColor;
  final Color iconBgColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Material(
      color: backgroundColor,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: accentColor.withOpacity(0.12)),
            boxShadow: AppShadows.tile,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: iconBgColor,
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: Icon(icon, color: accentColor, size: 20),
                  ),
                  const Spacer(),
                  Text(
                    value,
                    style: textTheme.headlineSmall?.copyWith(
                      fontSize: 25,
                      color: accentColor,
                      letterSpacing: -0.8,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.labelMedium?.copyWith(
                  color: AppColors.ink,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ShortcutCard extends StatelessWidget {
  const _ShortcutCard({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.filled,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String subtitle;
  final bool filled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final bgColor = filled ? AppColors.orange : AppColors.white;
    final fgColor = filled ? AppColors.white : AppColors.forestDark;
    final subColor =
        filled ? AppColors.white.withOpacity(0.88) : AppColors.muted;

    return Material(
      color: bgColor,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: filled ? null : Border.all(color: AppColors.border),
            boxShadow: AppShadows.tile,
          ),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: filled
                      ? AppColors.white.withOpacity(0.22)
                      : AppColors.sage,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: fgColor, size: 19),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.labelLarge?.copyWith(
                        color: fgColor,
                        fontSize: 12.5,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodySmall?.copyWith(
                        color: subColor,
                        fontSize: 10.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
