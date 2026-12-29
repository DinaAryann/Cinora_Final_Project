import 'package:flutter/material.dart' hide Text;
import 'package:cinora/widgets/cinora_text.dart';
import '../services/auth_service.dart';
import '../widgets/auth_widgets.dart';
import 'role_router.dart';

/// Forgot password: we email a 6-digit code, then the customer picks a new password.
class ForgotPasswordScreen extends StatefulWidget {
  final String email;
  const ForgotPasswordScreen({super.key, this.email = ''});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  late final TextEditingController _email =
      TextEditingController(text: widget.email);
  final _code = TextEditingController();
  final _pw = TextEditingController();
  final _confirm = TextEditingController();
  bool _sent = false;
  bool _busy = false;

  void _msg(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  Future<void> _send() async {
    if (_busy) return;
    if (!AuthService.validEmail(_email.text)) {
      _msg('Enter a valid email');
      return;
    }
    setState(() => _busy = true);
    try {
      await AuthService.instance.sendResetCode(_email.text);
      if (!mounted) return;
      setState(() {
        _busy = false;
        _sent = true;
      });
      _msg('We sent a 6-digit code to ${_email.text.trim()}');
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      _msg(e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _busy = false);
      _msg('Could not reach the server. Try again.');
    }
  }

  Future<void> _reset() async {
    if (_busy) return;
    if (_code.text.trim().length < 6) {
      _msg('Enter the 6-digit code from your email');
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
      await AuthService.instance.resetWithCode(
          email: _email.text, code: _code.text, newPassword: _pw.text);
      if (!mounted) return;
      _msg('Password updated. You are signed in.');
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
      _msg('Could not reach the server. Try again.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthShell(
      title: 'Reset Password',
      subtitle: _sent
          ? 'Enter the code we emailed you and choose a new password'
          : 'Enter your email and we will send you a code',
      showBack: true,
      children: [
        AuthField(
            hint: 'Email Address',
            icon: Icons.mail_outline,
            controller: _email,
            keyboardType: TextInputType.emailAddress),
        if (_sent) ...[
          AuthField(
              hint: '6-digit code',
              icon: Icons.pin_outlined,
              controller: _code,
              keyboardType: TextInputType.number),
          AuthField(
              hint: 'New Password',
              icon: Icons.lock_outline,
              controller: _pw,
              isPassword: true),
          AuthField(
              hint: 'Confirm New Password',
              icon: Icons.lock_outline,
              controller: _confirm,
              isPassword: true),
          const SizedBox(height: 8),
          PrimaryButton(
              label: _busy ? 'Please wait...' : 'Reset Password',
              onTap: _reset),
          const SizedBox(height: 12),
          Center(
            child: TextButton(
                onPressed: _busy ? null : _send,
                child: const Text('Send a new code')),
          ),
        ] else ...[
          const SizedBox(height: 8),
          PrimaryButton(
              label: _busy ? 'Please wait...' : 'Send Code', onTap: _send),
        ],
      ],
    );
  }
}
