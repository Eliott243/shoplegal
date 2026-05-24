import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../constants/app_routes.dart';
import '../supabase/supabase_providers.dart';
import '../../features/ai_assistant/presentation/ai_assistant_page.dart';
import '../../features/auth/data/auth_repository.dart';
import '../../features/auth/presentation/reset_password_page.dart';
import '../../features/auth/presentation/sign_in_page.dart';
import '../../features/auth/presentation/sign_up_page.dart';
import '../../features/auth/presentation/welcome_page.dart';
import '../../features/billing/presentation/pricing_page.dart';
import '../../features/clients/presentation/clients_page.dart';
import '../../features/dashboard/presentation/dashboard_page.dart';
import '../../features/onboarding/presentation/onboarding_page.dart';
import '../../features/settings/presentation/settings_page.dart';
import '../../features/setup/presentation/setup_page.dart';
import '../../features/shopify_audit/presentation/shopify_audit_page.dart';
import '../../features/subscription/data/subscription_repository.dart';
import '../../shared/navigation/app_shell.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>();
final _shellNavigatorKey = GlobalKey<NavigatorState>();

final onboardingCompleteProvider = FutureProvider<bool>((ref) async {
  if (!ref.watch(supabaseConfiguredProvider)) return false;
  if (!ref.watch(isAuthenticatedProvider)) return false;
  final repo = ref.watch(authRepositoryProvider);
  if (repo == null) return false;
  try {
    return await repo.isOnboardingComplete();
  } catch (_) {
    return false;
  }
});

/// Stable GoRouter instance — never recreated on auth/subscription updates.
final appRouterProvider = Provider<GoRouter>((ref) {
  final notifier = _AppRouterNotifier(ref);

  ref.onDispose(notifier.dispose);

  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: AppRoutes.welcome,
    refreshListenable: notifier,
    redirect: notifier.redirect,
    routes: [
      GoRoute(
        path: AppRoutes.setup,
        builder: (_, __) => const SetupPage(),
      ),
      GoRoute(
        path: AppRoutes.onboarding,
        builder: (_, __) => const OnboardingPage(),
      ),
      GoRoute(
        path: AppRoutes.welcome,
        builder: (_, __) => const WelcomePage(),
      ),
      GoRoute(
        path: AppRoutes.signIn,
        builder: (_, __) => const SignInPage(),
      ),
      GoRoute(
        path: AppRoutes.signUp,
        builder: (_, __) => const SignUpPage(),
      ),
      GoRoute(
        path: AppRoutes.resetPassword,
        builder: (_, __) => const ResetPasswordPage(),
      ),
      GoRoute(
        path: AppRoutes.pricing,
        builder: (_, __) => const PricingPage(),
      ),
      ShellRoute(
        navigatorKey: _shellNavigatorKey,
        builder: (_, __, child) => AppShell(child: child),
        routes: [
          GoRoute(
            path: AppRoutes.dashboard,
            pageBuilder: (_, s) => _fadePage(s, const DashboardPage()),
          ),
          GoRoute(
            path: AppRoutes.clients,
            pageBuilder: (_, s) => _fadePage(s, const ClientsPage()),
          ),
          GoRoute(
            path: AppRoutes.shopifyAudit,
            pageBuilder: (_, s) => _fadePage(s, const ShopifyAuditPage()),
          ),
          GoRoute(
            path: AppRoutes.aiAssistant,
            pageBuilder: (_, s) => _fadePage(s, const AiAssistantPage()),
          ),
          GoRoute(
            path: AppRoutes.settings,
            pageBuilder: (_, s) => _fadePage(s, const SettingsPage()),
          ),
        ],
      ),
    ],
  );
});

class _AppRouterNotifier extends ChangeNotifier {
  _AppRouterNotifier(this._ref) {
    _ref.listen(authStateProvider, (_, __) => notifyListeners());
    _ref.listen(onboardingCompleteProvider, (_, __) => notifyListeners());
    _ref.listen(subscriptionStatusProvider, (_, __) => notifyListeners());
    _ref.listen(supabaseConfiguredProvider, (_, __) => notifyListeners());
  }

  final Ref _ref;

  String? redirect(BuildContext context, GoRouterState state) {
    final path = state.uri.path;
    final configured = _ref.read(supabaseConfiguredProvider);

    if (!configured) {
      return path == AppRoutes.setup ? null : AppRoutes.setup;
    }

    final authState = _ref.read(authStateProvider);
    final client = _ref.read(supabaseClientProvider);

    // Prefer stream, fall back to live session (fixes post-login redirect race).
    final session = authState.valueOrNull?.session ?? client?.auth.currentSession;
    final isAuth = session != null;

    if (authState.isLoading && !isAuth) return null;

    const publicRoutes = {
      AppRoutes.welcome,
      AppRoutes.signIn,
      AppRoutes.signUp,
      AppRoutes.resetPassword,
      AppRoutes.setup,
    };

    if (!isAuth) {
      if (publicRoutes.contains(path) || path == AppRoutes.onboarding) {
        return null;
      }
      return AppRoutes.welcome;
    }

    final onboardingAsync = _ref.read(onboardingCompleteProvider);
    if (onboardingAsync.isLoading) return null;

    final onboardingDone = onboardingAsync.valueOrNull ?? false;
    if (!onboardingDone && path != AppRoutes.onboarding) {
      return AppRoutes.onboarding;
    }
    if (onboardingDone &&
        (publicRoutes.contains(path) || path == AppRoutes.onboarding)) {
      return AppRoutes.dashboard;
    }

    const premiumRoutes = {AppRoutes.shopifyAudit, AppRoutes.aiAssistant};
    if (premiumRoutes.contains(path)) {
      final subAsync = _ref.read(subscriptionStatusProvider);
      if (!subAsync.isLoading) {
        final subActive = subAsync.valueOrNull?.isActive ?? false;
        if (!subActive) return AppRoutes.pricing;
      }
    }

    return null;
  }
}

CustomTransitionPage<void> _fadePage(GoRouterState state, Widget child) {
  return CustomTransitionPage(
    key: state.pageKey,
    child: child,
    transitionDuration: const Duration(milliseconds: 200),
    transitionsBuilder: (_, animation, __, child) => FadeTransition(
      opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
      child: child,
    ),
  );
}
