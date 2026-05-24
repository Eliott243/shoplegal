import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_routes.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../auth/data/auth_repository.dart';
import '../../../shared/widgets/app_button.dart';

class OnboardingPage extends ConsumerStatefulWidget {
  const OnboardingPage({super.key});

  @override
  ConsumerState<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends ConsumerState<OnboardingPage> {
  final _controller = PageController();
  int _currentPage = 0;

  static const _pages = [
    _OnboardingStep(
      title: 'Run your Shopify business from one place',
      subtitle: 'Manage clients, projects, audits and AI assistance.',
      illustration: _IllustrationType.workspace,
    ),
    _OnboardingStep(
      title: 'Track every Shopify store',
      subtitle: 'Analytics, store monitoring, and performance tracking.',
      illustration: _IllustrationType.stores,
    ),
    _OnboardingStep(
      title: 'Your AI Shopify Partner',
      subtitle: 'SEO suggestions, conversion optimization, audit reports, and client communication.',
      illustration: _IllustrationType.ai,
    ),
    _OnboardingStep(
      title: 'Stay organized',
      subtitle: 'Tasks, CRM, invoices, and notes — all in one workspace.',
      illustration: _IllustrationType.organize,
    ),
    _OnboardingStep(
      title: "Let's build your Shopify workspace",
      subtitle: 'Everything you need to run a premium freelance business.',
      illustration: _IllustrationType.cta,
      isCta: true,
    ),
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _next() async {
    if (_currentPage < _pages.length - 1) {
      _controller.nextPage(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOutCubic,
      );
    } else {
      final repo = ref.read(authRepositoryProvider);
      if (repo != null) {
        await repo.markOnboardingComplete();
        ref.invalidate(onboardingCompleteProvider);
      }
      if (mounted) context.go(AppRoutes.dashboard);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final page = _pages[_currentPage];

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Row(
                children: [
                  _Logo(),
                  const Spacer(),
                  if (_currentPage < _pages.length - 1)
                    TextButton(
                      onPressed: () async {
                        final repo = ref.read(authRepositoryProvider);
                        if (repo != null) {
                          await repo.markOnboardingComplete();
                          ref.invalidate(onboardingCompleteProvider);
                        }
                        if (context.mounted) context.go(AppRoutes.dashboard);
                      },
                      child: const Text('Skip'),
                    ),
                ],
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _controller,
                onPageChanged: (i) => setState(() => _currentPage = i),
                itemCount: _pages.length,
                itemBuilder: (_, i) => _OnboardingContent(step: _pages[i]),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.xxxl),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(
                      _pages.length,
                      (i) => AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        width: i == _currentPage ? 24 : 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: i == _currentPage
                              ? AppColors.accent
                              : (isDark
                                  ? AppColors.borderDark
                                  : AppColors.borderLight),
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xxl),
                  AppButton(
                    label: page.isCta ? 'Get Started' : 'Continue',
                    variant: page.isCta
                        ? AppButtonVariant.accent
                        : AppButtonVariant.primary,
                    isExpanded: true,
                    onPressed: _next,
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

class _Logo extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppColors.accent, Color(0xFF818CF8)],
            ),
            borderRadius: BorderRadius.circular(7),
          ),
          child: const Icon(Icons.shopping_bag_outlined,
              color: Colors.white, size: 16),
        ),
        const SizedBox(width: AppSpacing.sm),
        Text(
          'Freelancer OS',
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
        ),
      ],
    );
  }
}

class _OnboardingContent extends StatelessWidget {
  const _OnboardingContent({required this.step});

  final _OnboardingStep step;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xxxl),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _OnboardingIllustration(type: step.illustration)
              .animate()
              .fadeIn(duration: 500.ms)
              .scale(begin: const Offset(0.95, 0.95)),
          const SizedBox(height: AppSpacing.huge),
          Text(
            step.title,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.displaySmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.5,
                ),
          ).animate().fadeIn(delay: 100.ms).slideY(begin: 0.1),
          const SizedBox(height: AppSpacing.lg),
          Text(
            step.subtitle,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyLarge,
          ).animate().fadeIn(delay: 200.ms),
        ],
      ),
    );
  }
}

enum _IllustrationType { workspace, stores, ai, organize, cta }

class _OnboardingIllustration extends StatelessWidget {
  const _OnboardingIllustration({required this.type});

  final _IllustrationType type;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      width: 320,
      height: 240,
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(AppSpacing.radiusCard),
        border: Border.all(
          color: isDark ? AppColors.borderDark : AppColors.borderLight,
        ),
      ),
      child: _buildContent(isDark),
    );
  }

  Widget _buildContent(bool isDark) {
    switch (type) {
      case _IllustrationType.workspace:
        return _MockDashboard();
      case _IllustrationType.stores:
        return _MockStores();
      case _IllustrationType.ai:
        return _MockAi();
      case _IllustrationType.organize:
        return _MockOrganize();
      case _IllustrationType.cta:
        return const Center(
          child: Icon(Icons.rocket_launch_outlined,
              size: 64, color: AppColors.accent),
        );
    }
  }
}

class _MockDashboard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: List.generate(
              3,
              (_) => Expanded(
                child: Container(
                  height: 40,
                  margin: const EdgeInsets.only(right: 8),
                  decoration: BoxDecoration(
                    color: AppColors.accent.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.accent.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MockStores extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        children: List.generate(3, (i) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: AppColors.success.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        height: 8,
                        width: 100,
                        color: AppColors.borderLight,
                      ),
                      const SizedBox(height: 4),
                      Container(
                        height: 6,
                        width: 60,
                        color: AppColors.accent.withValues(alpha: 0.3),
                      ),
                    ],
                  ),
                ),
                Text('${85 - i * 5}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      color: AppColors.success,
                      fontSize: 12,
                    )),
              ],
            ),
          );
        }),
      ),
    );
  }
}

class _MockAi extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Align(
            alignment: Alignment.centerRight,
            child: _Bubble(isUser: true, width: 120),
          ),
          const SizedBox(height: 8),
          _Bubble(isUser: false, width: 180),
          const Spacer(),
          Container(
            height: 36,
            decoration: BoxDecoration(
              border: Border.all(color: AppColors.borderLight),
              borderRadius: BorderRadius.circular(8),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: const Row(
              children: [
                Expanded(
                  child: Text('Ask anything...',
                      style: TextStyle(fontSize: 11, color: AppColors.textSecondaryLight)),
                ),
                Icon(Icons.send_rounded, size: 14, color: AppColors.accent),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.isUser, required this.width});

  final bool isUser;
  final double width;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: 32,
      decoration: BoxDecoration(
        color: isUser
            ? AppColors.accent.withValues(alpha: 0.15)
            : AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(8),
        border: isUser ? null : Border.all(color: AppColors.borderLight),
      ),
    );
  }
}

class _MockOrganize extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Row(
        children: [
          Expanded(
            child: Column(
              children: ['Backlog', 'In Progress', 'Done']
                  .map((c) => Expanded(
                        child: Container(
                          margin: const EdgeInsets.only(right: 4, bottom: 4),
                          decoration: BoxDecoration(
                            color: AppColors.accent.withValues(alpha: 0.06),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: AppColors.borderLight),
                          ),
                          child: Center(
                            child: Text(c,
                                style: const TextStyle(
                                    fontSize: 9,
                                    color: AppColors.textSecondaryLight)),
                          ),
                        ),
                      ))
                  .toList(),
            ),
          ),
        ],
      ),
    );
  }
}

class _OnboardingStep {
  const _OnboardingStep({
    required this.title,
    required this.subtitle,
    required this.illustration,
    this.isCta = false,
  });

  final String title;
  final String subtitle;
  final _IllustrationType illustration;
  final bool isCta;
}
