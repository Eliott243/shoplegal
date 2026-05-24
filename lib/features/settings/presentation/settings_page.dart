import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/constants/app_routes.dart';
import '../../../core/constants/plans.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/result.dart';
import '../../auth/data/auth_repository.dart';
import '../../subscription/data/subscription_repository.dart';
import '../data/profile_repository.dart';
import '../domain/user_profile.dart';
import '../providers/theme_provider.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/app_search_field.dart';
import '../../../shared/widgets/async_view.dart';
import '../../../shared/widgets/page_scaffold.dart';
import '../../../shared/widgets/skeleton_loader.dart';

class SettingsPage extends ConsumerStatefulWidget {
  const SettingsPage({super.key});

  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends ConsumerState<SettingsPage> {
  final _nameController = TextEditingController();
  bool _savingName = false;
  bool _signingOut = false;
  String? _loadedProfileId;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _syncNameField(UserProfile profile) {
    if (_loadedProfileId != profile.id) {
      _loadedProfileId = profile.id;
      _nameController.text = profile.fullName;
    }
  }

  Future<void> _refresh() async {
    try {
      ref.invalidate(userProfileProvider);
      await ref.read(userProfileProvider.future);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not refresh: $e')),
      );
      rethrow;
    }
  }

  Future<void> _saveName() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Name cannot be empty')),
      );
      return;
    }

    setState(() => _savingName = true);
    try {
      await ref.read(profileRepositoryProvider)?.updateFullName(name);
      ref.invalidate(userProfileProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile updated')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save: $e')),
      );
    } finally {
      if (mounted) setState(() => _savingName = false);
    }
  }

  Future<void> _signOut() async {
    setState(() => _signingOut = true);
    try {
      final result = await ref.read(authRepositoryProvider)?.signOut();
      if (!mounted) return;
      if (result is Failure) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(result.message)),
        );
        return;
      }
      context.go(AppRoutes.signIn);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Sign out failed: $e')),
      );
    } finally {
      if (mounted) setState(() => _signingOut = false);
    }
  }

  Future<void> _billing(bool active) async {
    try {
      final repo = ref.read(subscriptionRepositoryProvider);
      final origin = Uri.base.origin;
      if (!active) {
        if (mounted) context.go(AppRoutes.pricing);
        return;
      }
      final url = await repo.createPortalSession(returnUrl: '$origin/settings');
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Billing: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeMode = ref.watch(themeModeProvider);
    final profileAsync = ref.watch(userProfileProvider);
    final subAsync = ref.watch(subscriptionStatusProvider);

    return PageScaffold(
      onRefresh: _refresh,
      child: AsyncView(
        value: profileAsync,
        loading: const _SettingsSkeleton(),
        builder: (profile) {
          _syncNameField(profile);

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const AppPageHeader(
                title: 'Settings',
                subtitle: 'Account, billing, and preferences',
              ),
              _Section(
                title: 'Profile',
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextFormField(
                        controller: _nameController,
                        decoration: const InputDecoration(
                          labelText: 'Full name',
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      InputDecorator(
                        decoration: const InputDecoration(
                          labelText: 'Email',
                          helperText: 'Email is managed by Supabase Auth',
                        ),
                        child: Text(profile.email),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      AppButton(
                        label: 'Save name',
                        isLoading: _savingName,
                        variant: AppButtonVariant.accent,
                        onPressed: _savingName ? null : _saveName,
                      ),
                    ],
                  ),
                ),
              ),
              _Section(
                title: 'Plan',
                child: ListTile(
                  leading: Icon(
                    Icons.verified_outlined,
                    color: AppColors.accent.withValues(alpha: 0.9),
                  ),
                  title: Text(
                    profile.plan.displayName,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    profile.plan == PlanTier.trial
                        ? '14-day trial · upgrade for Solo (\$29) or Agency (\$79)'
                        : '\$${profile.plan.monthlyPriceUsd}/month',
                  ),
                  trailing: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.xs,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.accent.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      profile.plan.name.toUpperCase(),
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppColors.accent,
                      ),
                    ),
                  ),
                ),
              ),
              _Section(
                title: 'Subscription',
                child: subAsync.when(
                  loading: () => const Padding(
                    padding: EdgeInsets.all(AppSpacing.lg),
                    child: LinearProgressIndicator(),
                  ),
                  error: (e, _) => Padding(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Text('$e'),
                  ),
                  data: (sub) => Padding(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Status: ${sub.displayLabel}'),
                        if (sub.trialEndsAt != null)
                          Padding(
                            padding: const EdgeInsets.only(top: AppSpacing.sm),
                            child: Text(
                              'Trial ends ${sub.trialEndsAt!.toLocal()}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ),
                        const SizedBox(height: AppSpacing.lg),
                        AppButton(
                          label: sub.isActive ? 'Manage billing' : 'Upgrade',
                          variant: AppButtonVariant.secondary,
                          onPressed: () => _billing(sub.isActive),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              _Section(
                title: 'Appearance',
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: SegmentedButton<ThemeMode>(
                    segments: const [
                      ButtonSegment(value: ThemeMode.light, label: Text('Light')),
                      ButtonSegment(value: ThemeMode.dark, label: Text('Dark')),
                      ButtonSegment(
                        value: ThemeMode.system,
                        label: Text('System'),
                      ),
                    ],
                    selected: {themeMode},
                    onSelectionChanged: (s) =>
                        ref.read(themeModeProvider.notifier).state = s.first,
                  ),
                ),
              ),
              _Section(
                title: 'Security',
                child: const Padding(
                  padding: EdgeInsets.all(AppSpacing.lg),
                  child: Text(
                    'All data is isolated per account via Supabase Row Level Security. '
                    'API keys and Shopify tokens are never stored in the client app.',
                    style: TextStyle(fontSize: 13),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xxl),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.red.shade600,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppSpacing.radiusButton),
                    ),
                  ),
                  onPressed: _signingOut ? null : _signOut,
                  child: _signingOut
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          'Sign Out',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: AppSpacing.xxl),
            ],
          );
        },
      ),
    );
  }
}

class _SettingsSkeleton extends StatelessWidget {
  const _SettingsSkeleton();

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SkeletonBox(width: 120, height: 28),
        SizedBox(height: AppSpacing.xxl),
        SkeletonBox(height: 180, radius: 16),
        SizedBox(height: AppSpacing.lg),
        SkeletonBox(height: 72, radius: 16),
      ],
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xxl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: AppSpacing.md),
          AppCard(padding: EdgeInsets.zero, child: child),
        ],
      ),
    );
  }
}
