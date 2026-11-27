import 'package:flutter/material.dart' hide Text;
import 'package:cinora/widgets/cinora_text.dart';

class ProfileBackground extends StatelessWidget {
  const ProfileBackground({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = Theme.of(context).scaffoldBackgroundColor;
    return IgnorePointer(
      child: SizedBox(
        height: 460,
        width: double.infinity,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (isDark) ...[
              Image.asset(
                'assets/images/splash_bg.jpg',
                fit: BoxFit.cover,
                alignment: const Alignment(0, 0.2),
                filterQuality: FilterQuality.high,
              ),
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      const Color(0xFF5C1018).withValues(alpha: 0.55),
                      const Color(0xFF14070A).withValues(alpha: 0.80),
                      bg,
                    ],
                    stops: const [0, 0.62, 1],
                  ),
                ),
              ),
            ],
            CustomPaint(painter: _DecoPainter(isDark, bg)),
          ],
        ),
      ),
    );
  }
}

class _DecoPainter extends CustomPainter {
  final bool isDark;
  final Color bg;
  const _DecoPainter(this.isDark, this.bg);

  void _spark(Canvas c, Offset o, double r, Color col) {
    final p = Path()
      ..moveTo(o.dx, o.dy - r)
      ..quadraticBezierTo(o.dx, o.dy, o.dx + r, o.dy)
      ..quadraticBezierTo(o.dx, o.dy, o.dx, o.dy + r)
      ..quadraticBezierTo(o.dx, o.dy, o.dx - r, o.dy)
      ..quadraticBezierTo(o.dx, o.dy, o.dx, o.dy - r)
      ..close();
    c.drawPath(p, Paint()..color = col);
  }

  void _strip(Canvas c, double w, Color base, double alpha) {
    c.save();
    c.translate(w * 0.5, 96);
    c.rotate(-0.2);
    const hh = 64.0;
    final left = -w * 0.9;
    final right = w * 0.9;
    c.drawRect(Rect.fromLTRB(left, -hh / 2, right, hh / 2),
        Paint()..color = base.withValues(alpha: alpha));
    final hole = Paint()..color = base.withValues(alpha: alpha * 2.2);
    for (var x = left; x < right; x += 16) {
      c.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromLTWH(x, -hh / 2 + 6, 8, 6), const Radius.circular(2)),
          hole);
      c.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromLTWH(x, hh / 2 - 12, 8, 6), const Radius.circular(2)),
          hole);
    }
    final frame = Paint()
      ..color = base.withValues(alpha: alpha * 1.6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    for (var x = left + 6; x < right - 60; x += 70) {
      c.drawRRect(
          RRect.fromRectAndRadius(Rect.fromLTWH(x, -hh / 2 + 16, 58, hh - 32),
              const Radius.circular(5)),
          frame);
    }
    c.restore();
  }

  void _bokeh(Canvas c, double w, Color color, double a) {
    final p = Paint()
      ..color = color.withValues(alpha: a)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);
    const spots = [
      [0.15, 190.0, 22.0],
      [0.82, 120.0, 16.0],
      [0.65, 260.0, 26.0],
      [0.30, 320.0, 14.0],
      [0.92, 300.0, 18.0],
    ];
    for (final s in spots) {
      c.drawCircle(Offset(w * s[0], s[1]), s[2], p);
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final rect = Offset.zero & size;

    if (!isDark) {
      canvas.drawRect(
        rect,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [const Color(0xFFE6C3B8), const Color(0xFFF1DAD1), bg],
            stops: const [0, 0.62, 1],
          ).createShader(rect),
      );
      final beam = Path()
        ..moveTo(w * 0.70, 0)
        ..lineTo(w * 1.05, 0)
        ..lineTo(w * 0.40, h * 0.86)
        ..lineTo(-w * 0.10, h * 0.86)
        ..close();
      canvas.drawPath(
        beam,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
            colors: [
              Colors.white.withValues(alpha: 0.7),
              Colors.white.withValues(alpha: 0),
            ],
          ).createShader(rect)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 26),
      );
      _strip(canvas, w, const Color(0xFF5C1018), 0.07);
      _bokeh(canvas, w, const Color(0xFF8E1220), 0.10);
    } else {
      canvas.drawCircle(
        Offset(w * 0.85, 20),
        w * 0.5,
        Paint()
          ..color = const Color(0xFFE23B52).withValues(alpha: 0.16)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 60),
      );
      _strip(canvas, w, Colors.white, 0.05);
      _bokeh(canvas, w, const Color(0xFFFFC542), 0.10);
    }

    final sp = isDark
        ? Colors.white.withValues(alpha: 0.55)
        : const Color(0xFF8E1220).withValues(alpha: 0.35);
    _spark(canvas, Offset(w * 0.12, 70), 9, sp);
    _spark(canvas, Offset(w * 0.88, 150), 7, sp);
    _spark(canvas, Offset(w * 0.20, 250), 6, sp);
    _spark(canvas, Offset(w * 0.78, 300), 8, sp);
  }

  @override
  bool shouldRepaint(covariant _DecoPainter old) =>
      old.isDark != isDark || old.bg != bg;
}