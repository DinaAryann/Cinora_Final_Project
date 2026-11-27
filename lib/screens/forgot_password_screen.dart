import 'package:flutter/material.dart' hide Text;
import 'package:cinora/widgets/cinora_text.dart';
import '../services/auth_service.dart';
import '../widgets/auth_widgets.dart';

class ForgotPasswordScreen extends StatefulWidget {
  final String email;
  const ForgotPasswordScreen({super.key, this.email = ''});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  late final TextEditingController _email =
      TextEditingController(text: widget.email);
  final _answer = TextEditingController();
  final _pw = TextEditingController();
  final _confirm = TextEditingController();
  String? _question;
  String _asked = '';
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    // if the email is edited after the question appears, start over
    _email.addListener(() {
      if (_question != null &&
          _email.text.trim().toLowerCase() != _asked) {
        setState(() => _question = null);
      }
    });
  }

  void _msg(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  Future<void> _lookup() async {
    if (_busy) return;
    if (!AuthService.validEmail(_email.text)) {
      _msg('Enter a valid email');
      return;
    }
    setState(() => _busy = true);
    final q = await AuthService.instance.questionFor(_email.text);
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (q != null) {
        _question = q;
        _asked = _email.text.trim().toLowerCase();
      }
    });
    if (q == null) _msg('No account found with this email.');
  }

  Future<void> _reset() async {
    if (_busy) return;
    if (_answer.text.trim().isEmpty) {
      _msg('Enter an answer to your security question');
      return;
    }
    final problem = AuthService.passwordProblem(_pw.text);
    if (problem != null) {
      _msg(problem);
      return;
    }
    if (_pw.text != _confirm.text) {
      _msg('Passwords do not match');
      return;
    }
    setState(() => _busy = true);
    try {
      await AuthService.instance.resetPassword(
          email: _email.text, answer: _answer.text, newPassword: _pw.text);
      if (!mounted) return;
      _msg('Password updated. You can sign in now.');
      Navigator.pop(context);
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
    final cs = Theme.of(context).colorScheme;
    return AuthShell(
      title: 'Reset Password',
      subtitle: 'Answer your security question to set a new password',
      showBack: true,
      children: [
        AuthField(
            hint: 'Email Address',
            icon: Icons.mail_outline,
            controller: _email,
            keyboardType: TextInputType.emailAddress),
        if (_question == null)
          PrimaryButton(
              label: _busy ? 'Please wait...' : 'Continue', onTap: _lookup)
        else ...[
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: cs.primary.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Security question',
                    style: TextStyle(
                        fontSize: 12,
                        color: cs.onSurface.withValues(alpha: 0.65))),
                const SizedBox(height: 4),
                Text(_question!,
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w700)),
              ],
            ),
          ),
          AuthField(
              hint: 'Your answer',
              icon: Icons.shield_outlined,
              controller: _answer),
          AuthField(
              hint: 'New password',
              icon: Icons.lock_outline,
              controller: _pw,
              isPassword: true),
          AuthField(
              hint: 'Confirm new password',
              icon: Icons.lock_outline,
              controller: _confirm,
              isPassword: true),
          PrimaryButton(
              label: _busy ? 'Please wait...' : 'Reset password',
              onTap: _reset),
        ],
      ],
    );
  }
}