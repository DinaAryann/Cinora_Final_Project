import 'package:flutter/material.dart' hide Text;
import 'package:cinora/widgets/cinora_text.dart';
import '../services/auth_service.dart';
import '../theme.dart';
import '../widgets/auth_widgets.dart';
import 'forgot_password_screen.dart';
import 'main_shell.dart';
import 'sign_up_screen.dart';
import 'role_router.dart';

class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key});

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _remember = true;
  bool _busy = false;

  void _msg(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  Future<void> _submit() async {
    if (_busy) return;
    if (!AuthService.validEmail(_email.text) || _password.text.isEmpty) {
      _msg('Enter your email and password');
      return;
    }
    setState(() => _busy = true);
    try {
      await AuthService.instance
          .login(_email.text, _password.text, remember: _remember);
      if (!mounted) return;
            Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => homeForSession()),
          (_) => false);
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      _msg(e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _busy = false);
      _msg('Something went wrong. Please try again.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthShell(
      title: 'Welcome Back',
      subtitle: 'Sign in to continue your journey',
      showBack: true,
      children: [
        AuthField(
            hint: 'Email Address',
            icon: Icons.person_outline,
            controller: _email,
            keyboardType: TextInputType.emailAddress),
        AuthField(
            hint: 'Password',
            icon: Icons.lock_outline,
            controller: _password,
            isPassword: true),
        Row(
          children: [
            Checkbox(
                value: _remember,
                onChanged: (v) => setState(() => _remember = v ?? false)),
            const Text('Remember Me'),
            const Spacer(),
            GestureDetector(
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => ForgotPasswordScreen(email: _email.text)),
              ),
              child: Text('Forgot Password?',
                  style: TextStyle(color: AppTheme.link(context))),
            ),
          ],
        ),
        const SizedBox(height: 12),
        PrimaryButton(
            label: _busy ? 'Please wait...' : 'Sign In', onTap: _submit),
        const SizedBox(height: 24),
        const SocialRow(),
        const SizedBox(height: 24),
        AuthSwitch(
          question: "Don't have an account?",
          action: 'Sign Up',
          onTap: () => Navigator.pushReplacement(context,
              MaterialPageRoute(builder: (_) => const SignUpScreen())),
        ),
      ],
    );
  }
}