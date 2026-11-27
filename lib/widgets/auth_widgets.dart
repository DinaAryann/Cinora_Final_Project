import 'package:flutter/material.dart' hide Text;
import 'package:cinora/widgets/cinora_text.dart';
import '../theme.dart';
import 'theme_toggle.dart';



class CinoraLogo extends StatelessWidget {
  const CinoraLogo({super.key});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).colorScheme.onSurface;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.auto_awesome, color: AppTheme.link(context), size: 26),
        Text('Cinora', style: AppTheme.serif(46, text)),
        Text('Movies. More than movies.',
            style: TextStyle(color: text.withValues(alpha: 0.7))),
      ],
    );
  }
}

class AuthBackground extends StatelessWidget {
  final Widget child;
  const AuthBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Stack(
      fit: StackFit.expand,
      children: [
        if (isDark) ...[
          Image.asset('assets/images/splash_bg.jpg',
              fit: BoxFit.cover,
              alignment: Alignment.topCenter,
              filterQuality: FilterQuality.high),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.black.withValues(alpha: 0.2),
                  Colors.black.withValues(alpha: 0.85),
                  Colors.black,
                ],
                stops: const [0, 0.45, 0.7],
              ),
            ),
          ),
        ] else ...[
          // sharp photo in the top area
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: MediaQuery.of(context).size.height * 0.45,
            child: Image.asset('assets/images/splash_bg.jpg',
                fit: BoxFit.cover,
                alignment: const Alignment(0.4, 0.3),
                filterQuality: FilterQuality.high),
          ),
          // cream curve + maroon corner, drawn in code
          Positioned.fill(child: CustomPaint(painter: _LightWavePainter())),
        ],
        child,
      ],
    );
  }
}

class _LightWavePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height;

    final cream = Path()
      ..moveTo(0, 0)
      ..lineTo(w * 0.22, 0)
      ..cubicTo(w * 0.62, h * 0.04, w * 0.30, h * 0.26, w, h * 0.33)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(cream, Paint()..color = const Color(0xFFF6EEE9));

    final maroon = Path()
      ..moveTo(0, h * 0.93)
      ..cubicTo(w * 0.30, h * 0.88, w * 0.60, h * 0.98, w * 0.78, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(maroon, Paint()..color = const Color(0xFF5C1018));
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

class AuthShell extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool showBack;
  final List<Widget> children;

  const AuthShell({
    super.key,
    required this.title,
    required this.subtitle,
    required this.children,
    this.showBack = false,
  });

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).colorScheme.onSurface;
    return Scaffold(
      body: AuthBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                             Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    if (showBack)
                      IconButton(
                        icon: const Icon(Icons.arrow_back),
                        onPressed: () => Navigator.pop(context),
                      )
                    else
                      const SizedBox(height: 48),
                    const ThemeToggleButton(),
                  ],
                ),
                const CinoraLogo(),
                const SizedBox(height: 48),
                Text(title, style: AppTheme.serif(38, text)),
                const SizedBox(height: 6),
                Text(subtitle,
                    style: TextStyle(
                        fontSize: 16, color: text.withValues(alpha: 0.7))),
                const SizedBox(height: 24),
                ...children,
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class AuthField extends StatefulWidget {
  final String hint;
  final IconData icon;
  final bool isPassword;
  final TextEditingController controller;
  final TextInputType? keyboardType;

  const AuthField({
    super.key,
    required this.hint,
    required this.icon,
    required this.controller,
    this.isPassword = false,
    this.keyboardType,
  });

  @override
  State<AuthField> createState() => _AuthFieldState();
}

class _AuthFieldState extends State<AuthField> {
  bool _hidden = true;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(32),
      borderSide: BorderSide(color: cs.onSurface.withValues(alpha: 0.12)),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextField(
        controller: widget.controller,
        keyboardType: widget.keyboardType,
        obscureText: widget.isPassword && _hidden,
        decoration: InputDecoration(
          hintText: widget.hint.tr,
          filled: true,
          fillColor: cs.surface,
          prefixIcon: Icon(widget.icon),
          suffixIcon: widget.isPassword
              ? IconButton(
                  icon: Icon(_hidden
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined),
                  onPressed: () => setState(() => _hidden = !_hidden),
                )
              : null,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
          border: border,
          enabledBorder: border,
          focusedBorder: border.copyWith(
            borderSide: BorderSide(color: cs.primary, width: 1.5),
          ),
        ),
      ),
    );
  }
}

class PrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const PrimaryButton({super.key, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: Theme.of(context).colorScheme.primary,
          foregroundColor: Colors.white,
          shape: const StadiumBorder(),
          elevation: 0,
        ),
        onPressed: onTap,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(label,
                style:
                    const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
            const SizedBox(width: 8),
            const Icon(Icons.arrow_forward, size: 20),
          ],
        ),
      ),
    );
  }
}
class SocialRow extends StatelessWidget {
  const SocialRow({super.key});

  void _soon(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Coming soon'),
        content: const Text(
            'Sign-in with Google, Apple and Discord needs extra setup and is not available in this version. Please use your email and password.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('OK')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    Widget btn(IconData i) => GestureDetector(
          onTap: () => _soon(context),
          child: Container(
            width: 80,
            height: 56,
            margin: const EdgeInsets.symmetric(horizontal: 8),
            decoration: BoxDecoration(
              color: cs.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: cs.onSurface.withValues(alpha: 0.12)),
            ),
            child: Icon(i, size: 28),
          ),
        );
    return Column(
      children: [
        Row(children: [
          Expanded(child: Divider(color: cs.onSurface.withValues(alpha: 0.2))),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Text('Or continue with',
                style: TextStyle(color: cs.onSurface.withValues(alpha: 0.6))),
          ),
          Expanded(child: Divider(color: cs.onSurface.withValues(alpha: 0.2))),
        ]),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            btn(Icons.g_mobiledata),
            btn(Icons.apple),
            btn(Icons.forum_rounded),
          ],
        ),
      ],
    );
  }
}

class AuthSwitch extends StatelessWidget {
  final String question;
  final String action;
  final VoidCallback onTap;

  const AuthSwitch(
      {super.key,
      required this.question,
      required this.action,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(question),
          const SizedBox(width: 6),
          GestureDetector(
            onTap: onTap,
            child: Text(action,
                style: TextStyle(
                    color: AppTheme.link(context),
                    fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }
}