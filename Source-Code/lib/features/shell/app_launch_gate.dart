import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pantrymate/core/constants/app_constants.dart';
import 'package:pantrymate/data/repositories/pantrymate_repository.dart';
import 'package:pantrymate/features/onboarding/onboarding_screen.dart';
import 'package:pantrymate/features/shell/pantrymate_shell.dart';
import 'package:pantrymate/features/splash/splash_screen.dart';
import 'package:pantrymate/services/local_storage_service.dart';

enum _LaunchStage { splash, onboarding, ready }

/// Coordinates the splash screen, first-run onboarding, and main app shell.
class AppLaunchGate extends StatefulWidget {
  const AppLaunchGate({
    super.key,
    this.storage = const LocalStorageService(),
    this.repository,
  });

  final LocalStorageService storage;
  final PantryMateRepository? repository;

  @override
  State<AppLaunchGate> createState() => _AppLaunchGateState();
}

class _AppLaunchGateState extends State<AppLaunchGate> {
  _LaunchStage _stage = _LaunchStage.splash;
  bool _onboardingCompleted = false;
  bool _splashFinished = false;
  bool _prefsLoaded = false;

  @override
  void initState() {
    super.initState();
    _loadOnboardingState();
  }

  Future<void> _loadOnboardingState() async {
    bool completed = false;
    try {
      completed = await widget.storage.readBool(
        AppConstants.onboardingCompleteKey,
      );
    } on PlatformException {
      completed = false;
    }
    if (!mounted) return;
    _onboardingCompleted = completed;
    _prefsLoaded = true;
    _advanceIfReady();
  }

  void _onSplashFinished() {
    _splashFinished = true;
    _advanceIfReady();
  }

  void _advanceIfReady() {
    if (!_splashFinished || !_prefsLoaded || !mounted) return;
    setState(() {
      _stage =
          _onboardingCompleted ? _LaunchStage.ready : _LaunchStage.onboarding;
    });
  }

  Future<void> _completeOnboarding() async {
    try {
      await widget.storage.writeBool(AppConstants.onboardingCompleteKey, true);
    } on PlatformException {
      // Proceed to the app even if saving the onboarding flag fails.
    }
    if (!mounted) return;
    setState(() => _stage = _LaunchStage.ready);
  }

  Future<void> _replayOnboarding() async {
    try {
      await widget.storage.writeBool(AppConstants.onboardingCompleteKey, false);
    } on PlatformException {
      // Allow replaying onboarding even if persisting the flag fails.
    }
    if (!mounted) return;
    setState(() => _stage = _LaunchStage.onboarding);
  }

  @override
  Widget build(BuildContext context) {
    final Widget child;
    switch (_stage) {
      case _LaunchStage.splash:
        child = SplashScreen(
          key: const ValueKey('splash'),
          onFinished: _onSplashFinished,
        );
      case _LaunchStage.onboarding:
        child = OnboardingScreen(
          key: const ValueKey('onboarding'),
          onComplete: _completeOnboarding,
        );
      case _LaunchStage.ready:
        child = PantryMateShell(
          key: const ValueKey('shell'),
          repository: widget.repository,
          onReplayOnboarding: _replayOnboarding,
        );
    }

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 420),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (widget, animation) {
        return FadeTransition(opacity: animation, child: widget);
      },
      child: child,
    );
  }
}
