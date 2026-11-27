import 'package:flutter/material.dart' hide Text;
import 'package:cinora/widgets/cinora_text.dart';
import '../services/auth_service.dart';
import '../theme.dart';
import '../widgets/auth_widgets.dart';
import 'main_shell.dart';
import 'sign_in_screen.dart';

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _city = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  final _answer = TextEditingController();
  String _question = AuthService.questions.first;
  bool _agree = false;
  bool _busy = false;

  void _msg(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  Future<void> _submit() async {
    if (_busy) return;
    if (_name.text.trim().length < 2) return _msg('Enter your full name');
    if (!AuthService.validEmail(_email.text)) return _msg('Enter a valid email');
    if (_city.text.trim().isEmpty) return _msg('Enter your city');
    final problem = AuthService.passwordProblem(_password.text);
    if (problem != null) return _msg(problem);
    if (_password.text != _confirm.text) return _msg('Passwords do not match');
    if (_answer.text.trim().length < 2) {
      return _msg('Enter an answer to your security question');
    }
    if (!_agree) return _msg('Please accept the Terms & Privacy Policy');

    setState(() => _busy = true);
    try {
      await AuthService.instance.register(
        name: _name.text,
        email: _email.text,
        password: _password.text,
        city: _city.text,
        question: _question,
        answer: _answer.text,
      );
      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const MainShell()),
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

  Widget _questionPicker(ColorScheme cs) => Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
        decoration: BoxDecoration(
          color: cs.surface,
          borderRadius: BorderRadius.circular(32),
          border: Border.all(color: cs.onSurface.withValues(alpha: 0.12)),
        ),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<String>(
            isExpanded: true,
            value: _question,
            dropdownColor: cs.surface,
            icon: const Icon(Icons.keyboard_arrow_down),
            items: [
              for (final q in AuthService.questions)
                DropdownMenuItem(
                  value: q,
                  child: Text(q, overflow: TextOverflow.ellipsis),
                ),
            ],
            onChanged: (v) => setState(() => _question = v ?? _question),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final link = TextStyle(color: AppTheme.link(context));
    final hint =
        TextStyle(fontSize: 12, color: cs.onSurface.withValues(alpha: 0.6));
    return AuthShell(
      title: 'Create Account',
      subtitle: 'Join Cinora and start your journey',
      showBack: true,
      children: [
        AuthField(
            hint: 'Full Name',
            icon: Icons.person_outline,
            controller: _name),
        AuthField(
            hint: 'Email Address',
            icon: Icons.mail_outline,
            controller: _email,
            keyboardType: TextInputType.emailAddress),
        AuthField(
            hint: 'City',
            icon: Icons.location_on_outlined,
            controller: _city),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final c in ['Sulaymaniyah', 'Erbil', 'Duhok', 'Kirkuk', 'Halabja'])
              ActionChip(
                label: Text(c),
                onPressed: () => setState(() => _city.text = c),
              ),
          ],
        ),
        const SizedBox(height: 14),
        AuthField(
            hint: 'Password',
            icon: Icons.lock_outline,
            controller: _password,
            isPassword: true),
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 0, 8, 12),
          child: Text('At least 8 characters with a letter and a number',
              style: hint),
        ),
        AuthField(
            hint: 'Confirm Password',
            icon: Icons.lock_outline,
            controller: _confirm,
            isPassword: true),
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
          child: Text('Security question',
              style: const TextStyle(fontWeight: FontWeight.w700)),
        ),
        _questionPicker(cs),
        AuthField(
            hint: 'Your answer',
            icon: Icons.shield_outlined,
            controller: _answer),
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 0, 8, 12),
          child: Text('Used to reset your password if you forget it.',
              style: hint),
        ),
        Row(
          children: [
            Checkbox(
                value: _agree,
                onChanged: (v) => setState(() => _agree = v ?? false)),
            Expanded(
              child: Text.rich(TextSpan(children: [
                const TextSpan(text: 'I agree to the '),
                TextSpan(text: 'Terms & Conditions', style: link),
                const TextSpan(text: ' and '),
                TextSpan(text: 'Privacy Policy', style: link),
              ])),
            ),
          ],
        ),
        const SizedBox(height: 12),
        PrimaryButton(
            label: _busy ? 'Please wait...' : 'Sign Up', onTap: _submit),
        const SizedBox(height: 24),
        const SocialRow(),
        const SizedBox(height: 24),
        AuthSwitch(
          question: 'Already have an account?',
          action: 'Sign In',
          onTap: () => Navigator.pushReplacement(context,
              MaterialPageRoute(builder: (_) => const SignInScreen())),
        ),
      ],
    );
  }
}