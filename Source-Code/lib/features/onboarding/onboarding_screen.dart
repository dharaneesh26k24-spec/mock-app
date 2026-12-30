import 'package:flutter/material.dart';
import 'package:pantrymate/core/constants/app_constants.dart';
import 'package:pantrymate/core/theme/app_colors.dart';
import 'package:pantrymate/features/shared/widgets/app_cards.dart';
import 'package:pantrymate/features/shared/widgets/pantrymate_logo.dart';

/// Three-page onboarding carousel introducing pantry, meal plans, and groceries.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({
    super.key,
    required this.onComplete,
  });

  final Future<void> Function() onComplete;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _pageController = PageController();
  int _currentPage = 0;
  bool _isFinishing = false;

  static const _pages = <_OnboardingPageData>[
    _OnboardingPageData(
      eyebrow: 'PANTRY INVENTORY',
      title: 'Manage your pantry',
      description:
          'Keep track of household staples, quantities, categories, and optional best-before dates in one calm place.',
      illustrationType: _OnboardingIllustrationType.pantry,
    ),
    _OnboardingPageData(
      eyebrow: 'WEEKLY PLANNING',
      title: 'Plan your meals',
      description:
          'Map out breakfast, lunch, dinner, and snack ideas by date around what you already have on your shelves.',
      illustrationType: _OnboardingIllustrationType.meals,
    ),
    _OnboardingPageData(
      eyebrow: 'EFFORTLESS GROCERIES',
      title: 'Shop smarter',
      description:
          'Build a focused grocery list, avoid duplicate buys, and check off each item as you pick it up.',
      illustrationType: _OnboardingIllustrationType.shop,
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    if (_isFinishing) return;
    setState(() => _isFinishing = true);
    await widget.onComplete();
  }

  void _nextPage() {
    if (_currentPage < _pages.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 340),
        curve: Curves.easeOutCubic,
      );
    } else {
      _finish();
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final isLastPage = _currentPage == _pages.length - 1;

    return Scaffold(
      backgroundColor: AppColors.cream,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 14, 16, 6),
              child: Row(
                children: [
                  const PantryMateLogo(size: 36),
                  const SizedBox(width: 10),
                  Text(
                    AppConstants.appName,
                    style: textTheme.titleLarge?.copyWith(
                      color: AppColors.forestDark,
                      fontSize: 19,
                    ),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: _isFinishing ? null : _finish,
                    child: const Text('Skip'),
                  ),
                ],
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: _pages.length,
                onPageChanged: (index) => setState(() => _currentPage = index),
                itemBuilder: (context, index) => _OnboardingPageView(
                  data: _pages[index],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(_pages.length, (index) {
                      final isActive = index == _currentPage;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 240),
                        curve: Curves.easeOutCubic,
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        width: isActive ? 26 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: isActive
                              ? AppColors.forest
                              : AppColors.borderStrong,
                          borderRadius: BorderRadius.circular(8),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 22),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: _isFinishing ? null : _nextPage,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.forest,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            isLastPage ? 'Get Started' : 'Next',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Icon(
                            isLastPage
                                ? Icons.arrow_forward_rounded
                                : Icons.chevron_right_rounded,
                            size: 20,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

enum _OnboardingIllustrationType { pantry, meals, shop }

class _OnboardingPageData {
  const _OnboardingPageData({
    required this.eyebrow,
    required this.title,
    required this.description,
    required this.illustrationType,
  });

  final String eyebrow;
  final String title;
  final String description;
  final _OnboardingIllustrationType illustrationType;
}

class _OnboardingPageView extends StatelessWidget {
  const _OnboardingPageView({required this.data});

  final _OnboardingPageData data;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 18, 24, 12),
      child: Column(
        children: [
          _OnboardingIllustration(type: data.illustrationType),
          const SizedBox(height: 30),
          Text(
            data.eyebrow,
            style: textTheme.labelSmall,
          ),
          const SizedBox(height: 10),
          Text(
            data.title,
            textAlign: TextAlign.center,
            style: textTheme.displaySmall?.copyWith(fontSize: 29),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Text(
              data.description,
              textAlign: TextAlign.center,
              style: textTheme.bodyLarge?.copyWith(
                color: AppColors.muted,
                fontSize: 14.5,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OnboardingIllustration extends StatelessWidget {
  const _OnboardingIllustration({required this.type});

  final _OnboardingIllustrationType type;

  @override
  Widget build(BuildContext context) {
    final Color bgTint;
    final IconData? primaryIcon;
    final IconData badgeOne;
    final IconData badgeTwo;
    final Color accent;

    switch (type) {
      case _OnboardingIllustrationType.pantry:
        bgTint = AppColors.sage;
        primaryIcon = Icons.kitchen_rounded;
        badgeOne = Icons.eco_outlined;
        badgeTwo = Icons.event_outlined;
        accent = AppColors.forest;
      case _OnboardingIllustrationType.meals:
        bgTint = AppColors.warmSand;
        primaryIcon = Icons.calendar_month_rounded;
        badgeOne = Icons.free_breakfast_outlined;
        badgeTwo = Icons.dinner_dining_outlined;
        accent = AppColors.orangeDark;
      case _OnboardingIllustrationType.shop:
        bgTint = AppColors.orangeSoft;
        primaryIcon = null;
        badgeOne = Icons.checklist_rounded;
        badgeTwo = Icons.local_grocery_store_outlined;
        accent = AppColors.orange;
    }

    return AppCard(
      radius: 30,
      padding: const EdgeInsets.all(24),
      shadows: AppShadows.card,
      child: Container(
        height: 248,
        width: double.infinity,
        decoration: BoxDecoration(
          color: bgTint,
          borderRadius: BorderRadius.circular(22),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Positioned(
              right: -28,
              top: -28,
              child: Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.white.withOpacity(0.45),
                ),
              ),
            ),
            Positioned(
              left: -20,
              bottom: -24,
              child: Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.white.withOpacity(0.35),
                ),
              ),
            ),
            if (primaryIcon == null)
              const PantryMateLogo(
                size: 112,
                badgeColor: AppColors.forest,
              )
            else
              Container(
                width: 112,
                height: 112,
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(32),
                  boxShadow: AppShadows.card,
                ),
                child: Icon(primaryIcon, size: 54, color: accent),
              ),
            Positioned(
              left: 28,
              top: 34,
              child: _FloatingIconChip(icon: badgeOne, color: AppColors.forest),
            ),
            Positioned(
              right: 28,
              bottom: 34,
              child: _FloatingIconChip(icon: badgeTwo, color: AppColors.orange),
            ),
          ],
        ),
      ),
    );
  }
}

class _FloatingIconChip extends StatelessWidget {
  const _FloatingIconChip({required this.icon, required this.color});

  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: AppShadows.tile,
      ),
      child: Icon(icon, color: color, size: 22),
    );
  }
}
