import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../main.dart' show supabase;
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../widgets/common/app_back_button.dart';
import '../widgets/common/app_components.dart';

// ============================================================
// LOGIN SCREEN
// ============================================================
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _loading = false;
  bool _obscurePassword = true;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      await supabase.auth.signInWithPassword(
        email: _emailCtrl.text.trim(),
        password: _passCtrl.text,
      );
    } on AuthException catch (e) {
      _showError(e.message);
    } catch (_) {
      _showError('Something went wrong. Please try again.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _sendPasswordReset() async {
    if (_emailCtrl.text.isEmpty) {
      _showError('Enter your email first');
      return;
    }
    try {
      await supabase.auth.resetPasswordForEmail(
        _emailCtrl.text.trim(),
        redirectTo: kIsWeb ? Uri.base.origin : null,
      );
      _showInfo('Password reset link sent. Check your email.');
    } on AuthException catch (e) {
      _showError(e.message);
    } catch (e) {
      _showError('Could not send the reset email: $e');
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    showErrorSnack(context, message);
  }

  void _showInfo(String message) {
    if (!mounted) return;
    showSuccessSnack(context, message);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = context.colors;
    final text = context.texts;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: AppContent(
            maxWidth: 420,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const AppLogo(size: 88),
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    'Rental App',
                    style: text.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Find and manage rental properties',
                    textAlign: TextAlign.center,
                    style: text.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xxl),
                  Form(
                    key: _formKey,
                    child: Column(
                      children: [
                        TextFormField(
                          controller: _emailCtrl,
                          keyboardType: TextInputType.emailAddress,
                          autofillHints: const [AutofillHints.email],
                          validator: (v) => FormValidators.combine([
                            FormValidators.required,
                            FormValidators.email,
                          ], v),
                          decoration: const InputDecoration(
                            labelText: 'Email',
                            prefixIcon: Icon(Icons.email_outlined),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        TextFormField(
                          controller: _passCtrl,
                          obscureText: _obscurePassword,
                          autofillHints: const [AutofillHints.password],
                          onFieldSubmitted: (_) => _loading ? null : _signIn(),
                          validator: FormValidators.required,
                          decoration: InputDecoration(
                            labelText: 'Password',
                            prefixIcon: const Icon(Icons.lock_outline),
                            suffixIcon: IconButton(
                              tooltip: _obscurePassword
                                  ? 'Show password'
                                  : 'Hide password',
                              icon: Icon(
                                _obscurePassword
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                              ),
                              onPressed: () => setState(
                                () => _obscurePassword = !_obscurePassword,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: FilledButton(
                      onPressed: _loading ? null : _signIn,
                      child: _loading
                          ? SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: scheme.onPrimary,
                              ),
                            )
                          : const Text('Login'),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  TextButton(
                    onPressed: _sendPasswordReset,
                    child: const Text('Forgot password?'),
                  ),
                  Divider(height: AppSpacing.xxl, color: scheme.outlineVariant),
                  TextButton(
                    onPressed: () => context.go('/signup'),
                    child: const Text("Don't have an account? Sign up"),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================
// SIGN UP SCREEN
// ============================================================
class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _loading = false;
  bool _obscurePassword = true;
  int _passwordScore = 0;

  @override
  void initState() {
    super.initState();
    _passCtrl.addListener(_updateStrength);
  }

  void _updateStrength() => setState(
    () => _passwordScore = FormValidators.passwordScore(_passCtrl.text),
  );

  @override
  void dispose() {
    _passCtrl.removeListener(_updateStrength);
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _signUp() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _loading = true);
    try {
      final res = await supabase.auth.signUp(
        email: _emailCtrl.text.trim(),
        password: _passCtrl.text,
        data: {'full_name': _nameCtrl.text.trim()},
      );

      if (res.session == null) {
        // Stay on this screen: popping here would leave the URL on /signup
        // while the router stack moved back, which desyncs browser history.
        _showInfo(
          'Account created. Check your email to confirm before logging in.',
        );
      }
      if (res.session != null) {
        // Do not auto-login after registration: sign out the freshly created
        // session and send the user to the login screen so they sign in
        // explicitly (session persistence is handled by Supabase afterwards).
        await supabase.auth.signOut();
        if (!mounted) return;
        _showInfo('Account created. Please sign in to continue.');
        context.go('/login');
      }
    } on AuthException catch (e) {
      final msg = e.message.toLowerCase();
      if (msg.contains('already') || msg.contains('registered')) {
        showAppSnack(
          context,
          'An account with this email already exists. Please sign in instead.',
          kind: AppSnackKind.info,
        );
      } else if (msg.contains('invalid') ||
          msg.contains('not allowed') ||
          msg.contains('unsupported') ||
          msg.contains('domain')) {
        showAppSnack(
          context,
          'This email is not supported. Please use a different email address.',
          kind: AppSnackKind.info,
        );
      } else if (msg.contains('sending mail') ||
          msg.contains('mail') ||
          msg.contains('smtp')) {
        showAppSnack(
          context,
          'Could not send the confirmation email. The address may already be registered or not supported. Please try signing in or use a different email.',
          kind: AppSnackKind.info,
        );
      } else {
        _showError(e.message);
      }
    } catch (_) {
      _showError('Something went wrong. Please try again.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    showErrorSnack(context, message);
  }

  void _showInfo(String message) {
    if (!mounted) return;
    showSuccessSnack(context, message);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = context.colors;

    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(to: '/login'),
        title: Row(
          children: [
            const AppLogo(size: 28),
            const SizedBox(width: AppSpacing.sm),
            const Text('Create Account'),
          ],
        ),
      ),
      body: SafeArea(
        child: AppContent(
          maxWidth: 420,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              children: [
                Form(
                  key: _formKey,
                  child: Column(
                    children: [
                      TextFormField(
                        controller: _nameCtrl,
                        textCapitalization: TextCapitalization.words,
                        validator: FormValidators.required,
                        decoration: const InputDecoration(
                          labelText: 'Full Name',
                          prefixIcon: Icon(Icons.person_outline),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      TextFormField(
                        controller: _emailCtrl,
                        keyboardType: TextInputType.emailAddress,
                        autofillHints: const [AutofillHints.email],
                        validator: (v) => FormValidators.combine([
                          FormValidators.required,
                          FormValidators.email,
                        ], v),
                        decoration: const InputDecoration(
                          labelText: 'Email',
                          prefixIcon: Icon(Icons.email_outlined),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      TextFormField(
                        controller: _passCtrl,
                        obscureText: _obscurePassword,
                        autofillHints: const [AutofillHints.newPassword],
                        onFieldSubmitted: (_) => _loading ? null : _signUp(),
                        validator: (v) => FormValidators.combine([
                          FormValidators.required,
                          FormValidators.passwordStrong,
                        ], v),
                        decoration: InputDecoration(
                          labelText: 'Password (min 6 chars)',
                          prefixIcon: const Icon(Icons.lock_outline),
                          suffixIcon: IconButton(
                            tooltip: _obscurePassword
                                ? 'Show password'
                                : 'Hide password',
                            icon: Icon(
                              _obscurePassword
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                            ),
                            onPressed: () => setState(
                              () => _obscurePassword = !_obscurePassword,
                            ),
                          ),
                        ),
                      ),
                      PasswordStrengthMeter(score: _passwordScore),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: FilledButton(
                    onPressed: _loading ? null : _signUp,
                    child: _loading
                        ? SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: scheme.onPrimary,
                            ),
                          )
                        : const Text('Create Account'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
