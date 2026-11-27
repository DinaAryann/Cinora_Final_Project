import 'package:flutter/material.dart' hide Text;
import 'package:cinora/widgets/cinora_text.dart';
import '../services/auth_service.dart';
import '../widgets/auth_widgets.dart';
import '../widgets/backdrops.dart';
import '../widgets/booking_widgets.dart';

class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _current = TextEditingController();
  final _new = TextEditingController();
  final _confirm = TextEditingController();
  bool _busy = false;

  void _msg(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  Future<void> _save() async {
    if (_busy) return;
    final problem = AuthService.passwordProblem(_new.text);
    if (_current.text.isEmpty) {
      _msg('Enter your current password');
      return;
    }
    if (problem != null) {
      _msg(problem);
      return;
    }
    if (_new.text != _confirm.text) {
      _msg('Passwords do not match');
      return;
    }
    setState(() => _busy = true);
    try {
      await AuthService.instance.changePassword(_current.text, _new.text);
      if (!mounted) return;
      _msg('Password changed');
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
    return BackdropScaffold(
      style: BackdropStyle.soft,
      appBar: flowAppBar(context, 'Change password'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
        children: [
          AuthField(
              hint: 'Current password',
              icon: Icons.lock_outline,
              controller: _current,
              isPassword: true),
          AuthField(
              hint: 'New password',
              icon: Icons.lock_reset,
              controller: _new,
              isPassword: true),
          AuthField(
              hint: 'Confirm new password',
              icon: Icons.lock_reset,
              controller: _confirm,
              isPassword: true),
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 20),
            child: Text('At least 8 characters with a letter and a number',
                style: TextStyle(
                    fontSize: 12, color: cs.onSurface.withValues(alpha: 0.6))),
          ),
          PrimaryButton(
              label: _busy ? 'Please wait...' : 'Save Changes', onTap: _save),
        ],
      ),
    );
  }
}