import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_routes.dart';
import '../../../core/router/app_router.dart';
import '../../../core/supabase/supabase_providers.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/result.dart';
import '../../../core/validation/input_validators.dart';
import '../data/auth_repository.dart';
import '../../../shared/widgets/app_button.dart';

class SignInPage extends ConsumerStatefulWidget {
  const SignInPage({super.key});

  @override
  ConsumerState<SignInPage> createState() => _SignInPageState();
}

class _SignInPageState extends ConsumerState<SignInPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    if (!_formKey.currentState!.validate()) return;

    final repo = ref.read(authRepositoryProvider);
    if (repo == null) {
      setState(() => _error = 'Supabase non configuré. Vérifiez le fichier .env');
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    final result = await repo.signIn(
      email: _emailController.text,
      password: _passwordController.text,
    );

    if (!mounted) return;

    switch (result) {
      case Failure(message: final msg):
        setState(() {
          _error = msg;
          _loading = false;
        });
        return;
      case Success():
        break;
    }

    await _waitForSession();
    ref.invalidate(authStateProvider);
    ref.invalidate(onboardingCompleteProvider);

    if (!mounted) return;

    final onboardingDone = await repo.isOnboardingComplete();
    final target =
        onboardingDone ? AppRoutes.dashboard : AppRoutes.onboarding;

    if (!mounted) return;
    context.go(target);

    if (mounted) setState(() => _loading = false);
  }

  Future<void> _waitForSession() async {
    final client = ref.read(supabaseClientProvider);
    for (var i = 0; i < 30; i++) {
      if (client?.auth.currentSession != null) return;
      await Future.delayed(const Duration(milliseconds: 50));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => context.go(AppRoutes.welcome),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.xxxl),
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Welcome back',
                        style: Theme.of(context).textTheme.headlineMedium),
                    const SizedBox(height: AppSpacing.sm),
                    Text('Sign in with your email and password',
                        style: Theme.of(context).textTheme.bodyMedium),
                    if (_error != null) ...[
                      const SizedBox(height: AppSpacing.lg),
                      Text(_error!,
                          style: const TextStyle(color: Colors.red, fontSize: 13)),
                    ],
                    const SizedBox(height: AppSpacing.xxl),
                    TextFormField(
                      controller: _emailController,
                      decoration: const InputDecoration(labelText: 'Email'),
                      keyboardType: TextInputType.emailAddress,
                      autocorrect: false,
                      validator: InputValidators.email,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    TextFormField(
                      controller: _passwordController,
                      decoration: const InputDecoration(labelText: 'Password'),
                      obscureText: true,
                      validator: InputValidators.password,
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () => context.push(AppRoutes.resetPassword),
                        child: const Text('Forgot password?'),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    AppButton(
                      label: 'Sign In',
                      isExpanded: true,
                      isLoading: _loading,
                      variant: AppButtonVariant.accent,
                      onPressed: _signIn,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
