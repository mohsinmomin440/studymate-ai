import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show AuthResponse;

import '../../core/auth_service.dart';
import '../../core/config.dart';
import '../../core/supabase.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';

String? _validateEmail(String? v) {
  final value = v?.trim() ?? '';
  if (value.isEmpty) return 'Enter your email';
  if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value)) return 'Enter a valid email';
  return null;
}

String? _validatePassword(String? v) {
  if ((v ?? '').length < 6) return 'At least 6 characters';
  return null;
}

/// Gradient logo, title and a frosted glass form card, shared by the auth screens.
class _AuthLayout extends StatelessWidget {
  const _AuthLayout({required this.title, required this.subtitle, required this.child});

  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Center(child: AppLogo(size: 92)),
                const SizedBox(height: 12),
                Text(
                  'StudyMate AI',
                  textAlign: TextAlign.center,
                  style: context.text.labelLarge?.copyWith(color: context.colors.primary, letterSpacing: 1.2),
                ),
                const SizedBox(height: 20),
                Text(title, textAlign: TextAlign.center, style: context.text.headlineMedium),
                const SizedBox(height: 6),
                Text(
                  subtitle,
                  textAlign: TextAlign.center,
                  style: context.text.bodyLarge?.copyWith(color: context.muted),
                ),
                const SizedBox(height: 24),
                GlassCard(padding: const EdgeInsets.all(20), child: child),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _hide = true;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (!_form.currentState!.validate()) return;
    await runAction(context, () async {
      await db.auth.signInWithPassword(email: _email.text.trim(), password: _password.text);
    });
    // The router moves to Home automatically once signed in.
  }

  @override
  Widget build(BuildContext context) {
    return _AuthLayout(
      title: 'Welcome back 👋',
      subtitle: 'Sign in to continue your study journey.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SocialButtons(),
          const OrDivider(),
          Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              decoration: const InputDecoration(
                labelText: 'Email',
                prefixIcon: Icon(Icons.mail_outline_rounded),
              ),
              validator: _validateEmail,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _password,
              obscureText: _hide,
              autofillHints: const [AutofillHints.password],
              decoration: InputDecoration(
                labelText: 'Password',
                prefixIcon: const Icon(Icons.lock_outline_rounded),
                suffixIcon: IconButton(
                  icon: Icon(_hide ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                  onPressed: () => setState(() => _hide = !_hide),
                ),
              ),
              validator: _validatePassword,
              onFieldSubmitted: (_) => _login(),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () => context.push('/forgot'),
                child: const Text('Forgot password?'),
              ),
            ),
            const SizedBox(height: 8),
            BusyButton(label: 'Sign in', onPressed: _login),
            const SizedBox(height: 10),
            TextButton.icon(
              onPressed: () => context.push('/email-code'),
              icon: const Icon(Icons.pin_outlined, size: 20),
              label: const Text('Sign in with an email code instead'),
            ),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text("Don't have an account?", style: TextStyle(color: context.muted)),
                TextButton(
                  onPressed: () => context.push('/register'),
                  child: const Text('Create one'),
                ),
              ],
            ),
          ],
        ),
      ),
          const GuestButton(),
        ],
      ),
    );
  }
}

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _hide = true;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    if (!_form.currentState!.validate()) return;
    AuthResponse? res;
    final ok = await runAction(context, () async {
      res = await db.auth.signUp(
        email: _email.text.trim(),
        password: _password.text,
        data: {'full_name': _name.text.trim()},
        emailRedirectTo: AppConfig.authRedirectUrl,
      );
    });
    if (!ok || !mounted) return;
    // If email confirmation is on, there is no session yet.
    if (res?.session == null) {
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          icon: const Icon(Icons.mark_email_read_outlined, size: 40),
          title: const Text('Check your email'),
          content: Text('We sent a confirmation link to ${_email.text.trim()}. '
              'Open it, then sign in.'),
          actions: [
            FilledButton(onPressed: () => Navigator.pop(ctx), child: const Text('OK')),
          ],
        ),
      );
      if (mounted) context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return _AuthLayout(
      title: 'Create account',
      subtitle: 'Your AI study partner is one step away.',
      child: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Full name',
                prefixIcon: Icon(Icons.person_outline_rounded),
              ),
              validator: (v) => (v?.trim().isEmpty ?? true) ? 'Enter your name' : null,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: 'Email',
                prefixIcon: Icon(Icons.mail_outline_rounded),
              ),
              validator: _validateEmail,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _password,
              obscureText: _hide,
              decoration: InputDecoration(
                labelText: 'Password',
                prefixIcon: const Icon(Icons.lock_outline_rounded),
                suffixIcon: IconButton(
                  icon: Icon(_hide ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                  onPressed: () => setState(() => _hide = !_hide),
                ),
              ),
              validator: _validatePassword,
            ),
            const SizedBox(height: 14),
            TextFormField(
              obscureText: _hide,
              decoration: const InputDecoration(
                labelText: 'Confirm password',
                prefixIcon: Icon(Icons.lock_outline_rounded),
              ),
              validator: (v) => v != _password.text ? 'Passwords do not match' : null,
            ),
            const SizedBox(height: 24),
            BusyButton(label: 'Create account', onPressed: _register),
            const SizedBox(height: 12),
            TextButton(
              onPressed: () => context.pop(),
              child: const Text('I already have an account'),
            ),
          ],
        ),
      ),
    );
  }
}

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (!_form.currentState!.validate()) return;
    final ok = await runAction(
      context,
      () => db.auth.resetPasswordForEmail(
        _email.text.trim(),
        redirectTo: AppConfig.authRedirectUrl,
      ),
      success: 'Reset link sent. Check your inbox.',
    );
    if (ok && mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    return _AuthLayout(
      title: 'Reset password',
      subtitle: "We'll email you a link to set a new password.",
      child: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: 'Email',
                prefixIcon: Icon(Icons.mail_outline_rounded),
              ),
              validator: _validateEmail,
            ),
            const SizedBox(height: 20),
            BusyButton(label: 'Send reset link', onPressed: _send),
            TextButton(onPressed: () => context.pop(), child: const Text('Back to sign in')),
          ],
        ),
      ),
    );
  }
}

/// "Continue with Google" and "Continue with GitHub" buttons.
class SocialButtons extends StatelessWidget {
  const SocialButtons({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _SocialButton(
          label: 'Continue with Google',
          icon: Image(image: AssetImage('assets/images/google.png'), width: 22, height: 22),
          onPressed: AuthService.signInWithGoogle,
        ),
        const SizedBox(height: 12),
        _SocialButton(
          label: 'Continue with GitHub',
          icon: Image.asset(
            'assets/images/github.png',
            width: 24,
            height: 24,
            // White in dark mode, near-black in light mode.
            color: context.isDark ? Colors.white : const Color(0xFF1F2328),
          ),
          onPressed: AuthService.signInWithGitHub,
        ),
      ],
    );
  }
}

class _SocialButton extends StatefulWidget {
  const _SocialButton({required this.label, required this.icon, required this.onPressed});

  final String label;
  final Widget icon;
  final Future<bool> Function() onPressed;

  @override
  State<_SocialButton> createState() => _SocialButtonState();
}

class _SocialButtonState extends State<_SocialButton> {
  bool _busy = false;

  Future<void> _run() async {
    setState(() => _busy = true);
    await runAction(context, widget.onPressed);
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(54),
        backgroundColor: Glass.fill(context.isDark),
        foregroundColor: context.colors.onSurface,
      ),
      onPressed: _busy ? null : _run,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (_busy)
            const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4))
          else
            SizedBox(width: 24, height: 24, child: Center(child: widget.icon)),
          const SizedBox(width: 12),
          Text(widget.label, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}

class OrDivider extends StatelessWidget {
  const OrDivider({super.key});

  @override
  Widget build(BuildContext context) {
    final line = Expanded(child: Divider(color: context.colors.onSurface.withValues(alpha: 0.18)));
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 18),
      child: Row(
        children: [
          line,
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Text('or use email', style: TextStyle(color: context.muted)),
          ),
          line,
        ],
      ),
    );
  }
}

/// "Skip for now" – anonymous guest account.
class GuestButton extends StatelessWidget {
  const GuestButton({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: TextButton.icon(
        onPressed: () => runAction(context, AuthService.signInAsGuest),
        icon: const Icon(Icons.person_outline_rounded),
        label: const Text('Skip for now – continue as guest'),
      ),
    );
  }
}

/// Passwordless sign-in: type email → get a 6-digit code → type the code.
class EmailCodeScreen extends StatefulWidget {
  const EmailCodeScreen({super.key});

  @override
  State<EmailCodeScreen> createState() => _EmailCodeScreenState();
}

class _EmailCodeScreenState extends State<EmailCodeScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _code = TextEditingController();
  bool _sent = false;

  @override
  void dispose() {
    _email.dispose();
    _code.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (!_form.currentState!.validate()) return;
    final ok = await runAction(
      context,
      () => AuthService.sendEmailCode(_email.text.trim()),
      success: 'Code sent. Check your inbox (and spam).',
    );
    if (ok && mounted) setState(() => _sent = true);
  }

  Future<void> _verify() async {
    final code = _code.text.trim();
    if (code.length < 6) {
      showSnack(context, 'Enter the code from the email', error: true);
      return;
    }
    await runAction(context, () => AuthService.verifyEmailCode(_email.text.trim(), code));
    // The router opens Home automatically once signed in.
  }

  @override
  Widget build(BuildContext context) {
    return _AuthLayout(
      title: _sent ? 'Enter the code' : 'Sign in with a code',
      subtitle: _sent
          ? 'We emailed a code to ${_email.text.trim()}. You can also just tap the link in that email.'
          : 'No password needed. New here? An account is made for you.',
      child: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormField(
              controller: _email,
              enabled: !_sent,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(labelText: 'Email', prefixIcon: Icon(Icons.mail_outline_rounded)),
              validator: _validateEmail,
            ),
            if (_sent) ...[
              const SizedBox(height: 14),
              TextField(
                controller: _code,
                autofocus: true,
                keyboardType: TextInputType.number,
                maxLength: 8,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700, letterSpacing: 10),
                decoration: const InputDecoration(hintText: '••••••', counterText: ''),
                onSubmitted: (_) => _verify(),
              ),
              const SizedBox(height: 18),
              BusyButton(label: 'Verify & sign in', onPressed: _verify),
              TextButton(
                onPressed: () => setState(() {
                  _sent = false;
                  _code.clear();
                }),
                child: const Text('Use a different email / resend'),
              ),
            ] else ...[
              const SizedBox(height: 18),
              BusyButton(label: 'Send code', onPressed: _send),
              TextButton(onPressed: () => context.pop(), child: const Text('Back to sign in')),
            ],
          ],
        ),
      ),
    );
  }
}
