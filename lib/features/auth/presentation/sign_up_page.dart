import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_routes.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/validation/input_validators.dart';
import '../../../core/router/app_router.dart';
import '../../../core/supabase/supabase_providers.dart';
import '../../../core/utils/result.dart';
import '../data/auth_repository.dart';
import '../../../shared/widgets/app_button.dart';

class SignUpPage extends ConsumerStatefulWidget {
  const SignUpPage({super.key});

  @override
  ConsumerState<SignUpPage> createState() => _SignUpPageState();
}

class _SignUpPageState extends ConsumerState<SignUpPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _signUp() async {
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

    final signUpResult = await repo.signUp(
      email: _emailController.text,
      password: _passwordController.text,
      fullName: _nameController.text,
    );

    if (!mounted) return;

    switch (signUpResult) {
      case Failure(message: final msg):
        setState(() => _error = msg);
      case Success(value: final result):
        if (result.needsEmailConfirmation) {
          await showDialog<void>(
            context: context,
            builder: (ctx) => AlertDialog(
              title: const Text('Vérifiez votre email'),
              content: Text(
                'Un lien de confirmation a été envoyé à ${_emailController.text.trim()}. '
                'Cliquez dessus, puis connectez-vous.',
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(ctx);
                    context.go(AppRoutes.signIn);
                  },
                  child: const Text('Aller à Sign In'),
                ),
              ],
            ),
          );
        } else if (result.session != null) {
          ref.invalidate(authStateProvider);
          ref.invalidate(onboardingCompleteProvider);
          context.go(AppRoutes.onboarding);
        } else {
          final signInResult = await repo.signIn(
            email: _emailController.text,
            password: _passwordController.text,
          );
          if (!mounted) return;
          switch (signInResult) {
            case Success():
              ref.invalidate(authStateProvider);
              ref.invalidate(onboardingCompleteProvider);
              context.go(AppRoutes.onboarding);
            case Failure(message: final msg):
              setState(() => _error = msg);
          }
        }
    }

    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => context.pop(),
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
                    Text('Create your account',
                        style: Theme.of(context).textTheme.headlineMedium),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      '14-day free trial · No credit card required',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: AppSpacing.lg),
                      Text(_error!,
                          style: const TextStyle(color: Colors.red, fontSize: 13)),
                    ],
                    const SizedBox(height: AppSpacing.xxl),
                    TextFormField(
                      controller: _nameController,
                      decoration: const InputDecoration(labelText: 'Full name'),
                      validator: (v) => InputValidators.requiredText(v, field: 'Name'),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    TextFormField(
                      controller: _emailController,
                      decoration: const InputDecoration(labelText: 'Email'),
                      keyboardType: TextInputType.emailAddress,
                      validator: InputValidators.email,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    TextFormField(
                      controller: _passwordController,
                      decoration: const InputDecoration(
                        labelText: 'Password',
                        helperText: 'Minimum 8 characters',
                      ),
                      obscureText: true,
                      validator: InputValidators.password,
                    ),
                    const SizedBox(height: AppSpacing.xxl),
                    AppButton(
                      label: 'Create Account',
                      isExpanded: true,
                      isLoading: _loading,
                      variant: AppButtonVariant.accent,
                      onPressed: _signUp,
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
