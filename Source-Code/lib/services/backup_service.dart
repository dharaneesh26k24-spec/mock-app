import 'dart:convert';

import 'package:pantrymate/core/constants/app_constants.dart';
import 'package:pantrymate/data/models/meal_plan_entry.dart';
import 'package:pantrymate/data/models/pantry_entry.dart';
import 'package:pantrymate/data/models/pantrymate_data.dart';
import 'package:pantrymate/data/models/recipe_entry.dart';

/// How restored records should be applied to existing local data.
enum BackupRestoreMode { replace, merge }

/// Preferences snapshot optionally bundled inside a PantryMate JSON backup.
class BackupPreferences {
  const BackupPreferences({
    this.preferredUnit,
    this.lowStockThreshold,
    this.expiryWarningDays,
    this.lowStockAlertsEnabled,
    this.expiryAlertsEnabled,
  });

  final String? preferredUnit;
  final int? lowStockThreshold;
  final int? expiryWarningDays;
  final bool? lowStockAlertsEnabled;
  final bool? expiryAlertsEnabled;

  Map<String, Object?> toJson() => {
        'preferredUnit': preferredUnit,
        'lowStockThreshold': lowStockThreshold,
        'expiryWarningDays': expiryWarningDays,
        'lowStockAlertsEnabled': lowStockAlertsEnabled,
        'expiryAlertsEnabled': expiryAlertsEnabled,
      };

  factory BackupPreferences.fromJson(Object? value) {
    if (value is! Map) return const BackupPreferences();
    final map = Map<String, Object?>.from(value);
    final unit = map['preferredUnit'];
    final threshold = map['lowStockThreshold'];
    final warningDays = map['expiryWarningDays'];
    final lowAlerts = map['lowStockAlertsEnabled'];
    final expiryAlerts = map['expiryAlertsEnabled'];
    return BackupPreferences(
      preferredUnit:
          unit is String && AppConstants.measurementUnits.contains(unit)
              ? unit
              : null,
      lowStockThreshold:
          threshold is int && threshold >= 1 && threshold <= 20
              ? threshold
              : null,
      expiryWarningDays:
          warningDays is int && warningDays >= 1 && warningDays <= 14
              ? warningDays
              : null,
      lowStockAlertsEnabled: lowAlerts is bool ? lowAlerts : null,
      expiryAlertsEnabled: expiryAlerts is bool ? expiryAlerts : null,
    );
  }
}

/// Parsed and validated backup payload ready for previewing and restoring.
class ParsedBackup {
  const ParsedBackup({
    required this.data,
    required this.preferences,
    this.exportedAt,
    this.version = 1,
  });

  final PantryMateData data;
  final BackupPreferences preferences;
  final DateTime? exportedAt;
  final int version;

  int get totalRecords =>
      data.pantry.length +
      data.recipes.length +
      data.mealPlans.length +
      data.groceries.length;
}

/// Encodes, validates, previews, and merges portable JSON backups for
/// pantry inventory, recipes, meal plans, shopping lists, and preferences.
abstract final class BackupService {
  static const int currentVersion = 1;

  static String encode({
    required PantryMateData data,
    required BackupPreferences preferences,
    DateTime? exportedAt,
  }) {
    final payload = <String, Object?>{
      'app': AppConstants.appName,
      'version': currentVersion,
      'exportedAt': (exportedAt ?? DateTime.now()).toIso8601String(),
      'preferences': preferences.toJson(),
      'data': data.toJson(),
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  /// Strictly validates raw JSON backup text and returns a [ParsedBackup].
  static ParsedBackup parse(String rawJson) {
    final trimmed = rawJson.trim();
    if (trimmed.isEmpty) {
      throw const FormatException('Backup text is empty.');
    }
    final decoded = jsonDecode(trimmed);
    if (decoded is! Map) {
      throw const FormatException('Backup must be a JSON object.');
    }
    final map = Map<String, Object?>.from(decoded);
    final rawApp = map['app'];
    if (rawApp != null && rawApp != AppConstants.appName) {
      throw FormatException(
        'Backup belongs to "$rawApp", not ${AppConstants.appName}.',
      );
    }

    final rawVersion = map['version'];
    final version = rawVersion is int ? rawVersion : currentVersion;
    final rawExported = map['exportedAt'];
    final exportedAt =
        rawExported is String ? DateTime.tryParse(rawExported) : null;

    final rawData = map.containsKey('data') ? map['data'] : map;
    final data = PantryMateData.fromJson(rawData);
    final preferences = map.containsKey('preferences')
        ? BackupPreferences.fromJson(map['preferences'])
        : const BackupPreferences();

    return ParsedBackup(
      data: data,
      preferences: preferences,
      exportedAt: exportedAt,
      version: version,
    );
  }

  /// Merges [incoming] records into [existing] by ID so duplicate IDs are
  /// updated rather than duplicated while preserving unrelated local records.
  static PantryMateData mergeData({
    required PantryMateData existing,
    required PantryMateData incoming,
  }) {
    return PantryMateData(
      pantry: _mergeById<PantryEntry>(
        existing.pantry,
        incoming.pantry,
        (item) => item.id,
      ),
      groceries: _mergeById<PantryEntry>(
        existing.groceries,
        incoming.groceries,
        (item) => item.id,
      ),
      recipes: _mergeById<RecipeEntry>(
        existing.recipes,
        incoming.recipes,
        (item) => item.id,
      ),
      mealPlans: _mergeById<MealPlanEntry>(
        existing.mealPlans,
        incoming.mealPlans,
        (item) => item.id,
      ),
    );
  }

  static List<T> _mergeById<T>(
    List<T> existing,
    List<T> incoming,
    String Function(T) idOf,
  ) {
    final map = <String, T>{};
    for (final item in existing) {
      map[idOf(item)] = item;
    }
    for (final item in incoming) {
      map[idOf(item)] = item;
    }
    return map.values.toList();
  }
}
