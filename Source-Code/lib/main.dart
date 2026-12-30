import 'package:flutter/material.dart';
import 'package:pantrymate/core/constants/app_constants.dart';
import 'package:pantrymate/core/theme/app_theme.dart';
import 'package:pantrymate/data/repositories/pantrymate_repository.dart';
import 'package:pantrymate/features/shell/app_launch_gate.dart';

void main() {
  runApp(const PantryMateApp());
}

/// Root widget for the PantryMate application.
class PantryMateApp extends StatelessWidget {
  const PantryMateApp({super.key, this.repository});

  final PantryMateRepository? repository;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: AppLaunchGate(repository: repository),
    );
  }
}
