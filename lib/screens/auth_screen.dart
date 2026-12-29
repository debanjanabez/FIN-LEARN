import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../core/auth_service.dart';
import '../quiz/quiz_module.dart';

class AuthScreen extends StatefulWidget {
  final AuthService auth;
  final ValueChanged<FinoraUser> onSignedIn;
  const AuthScreen({super.key, required this.auth, required this.onSignedIn});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final form = GlobalKey<FormState>();
  final name = TextEditingController();
  final email = TextEditingController();
  final password = TextEditingController();
  final confirm = TextEditingController();
  bool register = false;
  bool obscure = true;
  bool busy = false;
  String? error;

  bool get demo => !widget.auth.configured;
  bool validEmail(String s) => RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(s);

  @override
  void dispose() { name.dispose(); email.dispose(); password.dispose(); confirm.dispose(); super.dispose(); }

  Future<void> submit() async {
    if (busy || !form.currentState!.validate()) return;
    setState(() { busy = true; error = null; });
    try {
      final FinoraUser user;
      if (demo) {
        user = await widget.auth.demo(name.text.trim(), email.text.trim());
      } else if (register) {
        user = await widget.auth.register(name.text.trim(), email.text.trim(), password.text);
      } else {
        user = await widget.auth.login(email.text.trim(), password.text);
      }
      if (!mounted) return;
      widget.onSignedIn(user);
    } on FirebaseAuthException catch (e) {
      if (mounted) setState(() => error = e.message ?? 'Unable to sign in. Please try again.');
    } catch (e) {
      if (mounted) setState(() => error = 'Unable to continue: $e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> reset() async {
    if (!validEmail(email.text.trim())) {
      setState(() => error = 'Enter your email address first.');
      return;
    }
    setState(() { busy = true; error = null; });
    try {
      await widget.auth.resetPassword(email.text.trim());
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('If this email is registered, check your inbox for a reset link.')));
    } on FirebaseAuthException catch (e) {
      if (mounted) setState(() => error = e.message ?? 'Password reset failed.');
    } catch (e) {
      if (mounted) setState(() => error = 'Password reset failed. Please try again.');
    } finally { if (mounted) setState(() => busy = false); }
  }

  Widget field(TextEditingController c, String label, IconData icon, String? Function(String?) validator,
      {bool secret = false, TextInputType? type}) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: TextFormField(controller: c, validator: validator, obscureText: secret && obscure,
      keyboardType: type, enabled: !busy, decoration: InputDecoration(
        labelText: label, prefixIcon: Icon(icon),
        suffixIcon: secret ? IconButton(tooltip: obscure ? 'Show password' : 'Hide password', onPressed: () => setState(() => obscure = !obscure), icon: Icon(obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined)) : null,
      )),
  );

  @override
  Widget build(BuildContext context) => Scaffold(body: SafeArea(child: Center(child: SingleChildScrollView(
    padding: const EdgeInsets.all(26),
    child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 440), child: Form(key: form, child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Center(child: Text('FINORA', style: TextStyle(fontSize: 29, color: purple, fontWeight: FontWeight.w900, letterSpacing: 3))),
        const FinoMascot(size: 128),
        Text(demo ? 'Welcome to FINORA' : register ? 'Create your account' : 'Welcome back!', textAlign: TextAlign.center, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: darkText)),
        const SizedBox(height: 8),
        Text(demo ? 'Start your money-learning journey.' : 'Learn. Practice. Grow.', textAlign: TextAlign.center, style: const TextStyle(color: Colors.black54)),
        const SizedBox(height: 24),
        if (demo) ...[
          Container(padding: const EdgeInsets.all(15), decoration: BoxDecoration(color: palePurple, borderRadius: BorderRadius.circular(14)), child: const Text(
            'Local demo mode • Firebase is not configured. This is one device-local profile; no real account or password is created.',
            style: TextStyle(color: darkText, height: 1.4))),
          const SizedBox(height: 18),
        ],
        if (register || demo) field(name, 'Full name', Icons.person_outline, (s) => s == null || s.trim().isEmpty ? 'Enter your name' : null),
        field(email, demo ? 'Email (optional)' : 'Email address', Icons.mail_outline,
          (s) => demo && (s ?? '').trim().isEmpty ? null : validEmail((s ?? '').trim()) ? null : 'Enter a valid email', type: TextInputType.emailAddress),
        if (!demo) ...[
          field(password, 'Password', Icons.lock_outline, (s) => (s ?? '').length < 6 ? 'Use at least 6 characters' : null, secret: true),
          if (register) field(confirm, 'Confirm password', Icons.lock_outline, (s) => s != password.text ? 'Passwords do not match' : null, secret: true),
          if (!register) Align(alignment: Alignment.centerRight, child: TextButton(onPressed: busy ? null : reset, child: const Text('Forgot password?'))),
        ],
        if (error != null) Padding(padding: const EdgeInsets.only(bottom: 12), child: Text(error!, style: TextStyle(color: Theme.of(context).colorScheme.error))),
        FilledButton(onPressed: busy ? null : submit, child: busy
          ? const SizedBox(width: 23, height: 23, child: CircularProgressIndicator(strokeWidth: 2))
          : Text(demo ? 'Continue in demo mode' : register ? 'Create account' : 'Log in')),
        if (!demo) TextButton(onPressed: busy ? null : () => setState(() { register = !register; error = null; confirm.clear(); }),
          child: Text(register ? 'Already have an account? Log in' : 'New to FINORA? Create account')),
      ],
    ))),
  ))));
}
