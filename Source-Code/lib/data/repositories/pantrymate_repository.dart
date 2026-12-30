import 'dart:convert';

import 'package:pantrymate/core/constants/app_constants.dart';
import 'package:pantrymate/data/models/pantrymate_data.dart';
import 'package:pantrymate/services/local_storage_service.dart';
import 'package:pantrymate/services/pantrymate_database.dart';

/// Persists and loads PantryMate data using SQLite with no demo seeding.
/// Automatically performs a one-time migration from legacy SharedPreferences
/// JSON storage if present.
class PantryMateRepository {
  PantryMateRepository({
    PantryMateDatabase? database,
    LocalStorageService storage = const LocalStorageService(),
    this.storageKey = AppConstants.storageKey,
  })  : _database = database,
        _storage = storage;

  final PantryMateDatabase? _database;
  final LocalStorageService _storage;
  final String storageKey;

  PantryMateDatabase get _db => _database ?? PantryMateDatabase.instance;

  Future<PantryMateData> load() async {
    await _migrateLegacyJsonIfNeeded();
    return _db.loadAll();
  }

  Future<void> save(PantryMateData data) async {
    await _db.saveAll(data);
  }

  Future<void> _migrateLegacyJsonIfNeeded() async {
    final alreadyMigrated = await _storage.readBool(
      AppConstants.sqliteMigratedKey,
    );
    if (alreadyMigrated) return;

    final rawLegacy = await _storage.readString(storageKey);
    if (rawLegacy != null && rawLegacy.trim().isNotEmpty) {
      final legacyData = PantryMateData.fromJson(jsonDecode(rawLegacy));
      await _db.saveAll(legacyData);
      await _storage.remove(storageKey);
    }

    await _storage.writeBool(AppConstants.sqliteMigratedKey, true);
  }
}
