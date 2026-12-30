import 'package:flutter/material.dart';

/// Shared constants and formatting helpers for PantryMate.
abstract final class AppConstants {
  static const appName = 'PantryMate';
  static const appVersion = '1.0.0';
  static const databaseName = 'pantrymate.db';
  static const databaseVersion = 1;
  static const storageKey = 'pantrymate.local-data.v1';
  static const sqliteMigratedKey = 'pantrymate.sqlite-migrated.v1';
  static const onboardingCompleteKey = 'pantrymate.onboarding-complete.v1';
  static const lowStockThresholdKey = 'pantrymate.low-stock-threshold.v1';
  static const defaultLowStockThreshold = 2;
  static const expiryWarningDaysKey = 'pantrymate.expiry-warning-days.v1';
  static const defaultExpiryWarningDays = 3;
  static const preferredUnitKey = 'pantrymate.preferred-unit.v1';
  static const defaultPreferredUnit = 'pcs';
  static const lowStockAlertsEnabledKey = 'pantrymate.low-stock-alerts.v1';
  static const expiryAlertsEnabledKey = 'pantrymate.expiry-alerts.v1';
  static const lastBackupAtKey = 'pantrymate.last-backup-at.v1';

  static const categories = <String>[
    'Produce',
    'Dairy',
    'Bakery',
    'Pantry',
    'Meat & fish',
    'Frozen',
    'Other',
  ];

  static const measurementUnits = <String>[
    'pcs',
    'kg',
    'g',
    'L',
    'ml',
    'bag',
    'box',
    'pack',
    'bottle',
    'can',
    'jar',
    'dozen',
    'cup',
    'tbsp',
    'bunch',
  ];

  static const mealTypes = <String>[
    'Breakfast',
    'Lunch',
    'Dinner',
    'Snack',
  ];
}

IconData categoryIcon(String category) {
  switch (category) {
    case 'Produce':
      return Icons.eco_outlined;
    case 'Dairy':
      return Icons.egg_alt_outlined;
    case 'Bakery':
      return Icons.bakery_dining_outlined;
    case 'Meat & fish':
      return Icons.set_meal_outlined;
    case 'Frozen':
      return Icons.ac_unit_rounded;
    case 'Pantry':
      return Icons.inventory_2_outlined;
    default:
      return Icons.local_grocery_store_outlined;
  }
}

IconData mealTypeIcon(String mealType) {
  switch (mealType) {
    case 'Breakfast':
      return Icons.free_breakfast_outlined;
    case 'Lunch':
      return Icons.lunch_dining_outlined;
    case 'Dinner':
      return Icons.dinner_dining_outlined;
    case 'Snack':
      return Icons.cookie_outlined;
    default:
      return Icons.restaurant_outlined;
  }
}

int mealTypeOrder(String mealType) {
  final index = AppConstants.mealTypes.indexOf(mealType);
  return index == -1 ? AppConstants.mealTypes.length : index;
}

String formatDate(DateTime date) =>
    '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';

String greetingForHour(int hour) {
  if (hour < 12) return 'GOOD MORNING';
  if (hour < 17) return 'GOOD AFTERNOON';
  return 'GOOD EVENING';
}

String weekdayShort(int weekday) {
  const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  return days[weekday - 1];
}
