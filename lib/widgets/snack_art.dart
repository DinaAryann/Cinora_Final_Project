import 'dart:math';
import 'package:flutter/material.dart' hide Text;
import 'package:cinora/widgets/cinora_text.dart';
import '../models/booking_models.dart';

/// Shows assets/images/menu/<id>.png if you add one,
/// otherwise draws a clean flat illustration.
class SnackArt extends StatelessWidget {
  final SnackItem item;
  const SnackArt(this.item, {super.key});

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/images/menu/${item.id}.png',
      fit: BoxFit.contain,
      errorBuilder: (_, __, ___) => CustomPaint(
        painter: _ArtPainter(item.id),
        child: const SizedBox.expand(),
      ),
    );
  }
}

extension _PathO on Path {
  void mv(Offset o) => moveTo(o.dx, o.dy);
  void ln(Offset o) => lineTo(o.dx, o.dy);
  void cu(Offset a, Offset b, Offset c) =>
      cubicTo(a.dx, a.dy, b.dx, b.dy, c.dx, c.dy);
  void qu(Offset a, Offset b) => quadraticBezierTo(a.dx, a.dy, b.dx, b.dy);
}

double _lerp(double a, double b, double t) => a + (b - a) * t;

const _red = Color(0xFFD62839);
const _amber = Color(0xFFC9772B);
const _orange = Color(0xFFF59E0B);

class _ArtPainter extends CustomPainter {
  final String id;
  _ArtPainter(this.id);

  @override
  void paint(Canvas canvas, Size size) {
    final s = min(size.width, size.height);
    canvas.translate((size.width - s) / 2, (size.height - s) / 2);
    Rect sq(double x, double y, double side) =>
        Rect.fromLTWH(x * s, y * s, side * s, side * s);

    switch (id) {
      case 'pop_s':
        _bucket(canvas, sq(0.10, 0.20, 0.80));
        break;
      case 'pop_m':
        _bucket(canvas, sq(0.05, 0.10, 0.90));
        break;
      case 'pop_l':
        _bucket(canvas, sq(0.0, 0.0, 1.0));
        break;
      case 'pop_c':
        _bucket(canvas, sq(0.04, 0.06, 0.92), caramel: true);
        break;
      case 'soda':
        _cup(canvas, sq(0.0, 0.0, 1.0), _red);
        break;
      case 'tea':
        _cup(canvas, sq(0.0, 0.0, 1.0), _amber, lemon: true);
        break;
      case 'juice':
        _cup(canvas, sq(0.0, 0.0, 1.0), _orange);
        break;
      case 'water':
        _bottle(canvas, sq(0.0, 0.0, 1.0));
        break;
      case 'combo1':
        _bucket(canvas, sq(0.0, 0.18, 0.80));
        _cup(canvas, sq(0.42, 0.40, 0.58), _red);
        break;
      case 'combo2':
        _bucket(canvas, sq(-0.04, 0.12, 0.88));
        _cup(canvas, sq(0.40, 0.42, 0.56), _red);
        _cup(canvas, sq(0.56, 0.38, 0.56), _amber, lemon: true);
        break;
      default:
        _bucket(canvas, sq(0.24, 0.02, 0.70));
        _bucket(canvas, sq(-0.04, 0.16, 0.80));
        _cup(canvas, sq(0.40, 0.46, 0.52), _red);
        _cup(canvas, sq(0.54, 0.42, 0.52), _amber);
        _cup(canvas, sq(0.66, 0.46, 0.50), _orange);
        break;
    }
  }

  @override
  bool shouldRepaint(covariant _ArtPainter old) => old.id != id;
}

void _shadow(Canvas c, Offset center, double w, double h) {
  c.drawOval(
    Rect.fromCenter(center: center, width: w, height: h),
    Paint()
      ..color = Colors.black.withValues(alpha: 0.28)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
  );
}

void _star(Canvas c, Offset center, double outer, Color color) {
  final inner = outer * 0.34;
  final path = Path();
  for (var i = 0; i < 8; i++) {
    final rad = i.isEven ? outer : inner;
    final a = -pi / 2 + i * pi / 4;
    final pt = center + Offset(cos(a) * rad, sin(a) * rad);
    if (i == 0) {
      path.moveTo(pt.dx, pt.dy);
    } else {
      path.lineTo(pt.dx, pt.dy);
    }
  }
  path.close();
  c.drawPath(path, Paint()..color = color);
}

void _bucket(Canvas c, Rect r, {bool caramel = false}) {
  final u = r.width;
  Offset p(double x, double y) => Offset(r.left + x * u, r.top + y * u);

  _shadow(c, p(0.5, 0.965), u * 0.62, u * 0.06);

  // popcorn
  final base = caramel ? const Color(0xFFD9993D) : const Color(0xFFF6D98A);
  final light = caramel ? const Color(0xFFF2BE6B) : const Color(0xFFFFF1C2);
  final shade = caramel ? const Color(0xFFB87522) : const Color(0xFFE2B95B);
  const pieces = <List<double>>[
    [0.50, 0.14, 0.11],
    [0.35, 0.21, 0.12],
    [0.65, 0.21, 0.12],
    [0.23, 0.30, 0.11],
    [0.77, 0.30, 0.11],
    [0.47, 0.28, 0.13],
    [0.61, 0.32, 0.12],
    [0.34, 0.37, 0.10],
    [0.70, 0.38, 0.10],
    [0.50, 0.40, 0.12],
  ];
  for (final k in pieces) {
    final ctr = p(k[0], k[1]);
    final rad = u * k[2];
    c.drawCircle(ctr + Offset(0, rad * 0.12), rad, Paint()..color = shade);
    c.drawCircle(ctr, rad, Paint()..color = base);
    c.drawCircle(ctr + Offset(rad * 0.7, -rad * 0.1), rad * 0.45,
        Paint()..color = base);
    c.drawCircle(ctr + Offset(-rad * 0.28, -rad * 0.3), rad * 0.55,
        Paint()..color = light);
  }

  // bucket body with stripes
  final tl = p(0.15, 0.42), tr = p(0.85, 0.42);
  final br = p(0.75, 0.95), bl = p(0.25, 0.95);
  final body = Path()..addPolygon([tl, tr, br, bl], true);
  c.save();
  c.clipPath(body);
  c.drawPath(body, Paint()..color = const Color(0xFFFBF5EC));
  const n = 7;
  for (var i = 0; i < n; i += 2) {
    final t0 = i / n;
    final t1 = (i + 1) / n;
    c.drawPath(
      Path()
        ..addPolygon([
          Offset(_lerp(tl.dx, tr.dx, t0), tl.dy),
          Offset(_lerp(tl.dx, tr.dx, t1), tl.dy),
          Offset(_lerp(bl.dx, br.dx, t1), bl.dy),
          Offset(_lerp(bl.dx, br.dx, t0), bl.dy),
        ], true),
      Paint()..color = _red,
    );
  }
  c.drawPath(
    body,
    Paint()
      ..shader = LinearGradient(
        colors: [
          Colors.white.withValues(alpha: 0.18),
          Colors.transparent,
          Colors.black.withValues(alpha: 0.18),
        ],
        stops: const [0, 0.4, 1],
      ).createShader(Rect.fromLTRB(tl.dx, tl.dy, tr.dx, br.dy)),
  );
  c.restore();

  // rim
  final rimTop = p(0, 0.38).dy;
  final rim = RRect.fromRectAndRadius(
    Rect.fromLTRB(p(0.11, 0).dx, rimTop, p(0.89, 0).dx, p(0, 0.46).dy),
    Radius.circular(u * 0.03),
  );
  c.drawRRect(rim, Paint()..color = const Color(0xFFB71C2C));
  c.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromLTRB(p(0.13, 0).dx, rimTop + u * 0.01, p(0.87, 0).dx,
          rimTop + u * 0.025),
      Radius.circular(u * 0.01),
    ),
    Paint()..color = Colors.white.withValues(alpha: 0.28),
  );

  // badge
  c.drawCircle(p(0.5, 0.69), u * 0.1, Paint()..color = Colors.white);
  _star(c, p(0.5, 0.69), u * 0.065, _red);
}

void _cup(Canvas c, Rect r, Color color, {bool lemon = false}) {
  final u = r.width;
  Offset p(double x, double y) => Offset(r.left + x * u, r.top + y * u);

  _shadow(c, p(0.5, 0.965), u * 0.5, u * 0.06);

  // straw
  c.drawPath(
    Path()
      ..mv(p(0.56, 0.30))
      ..ln(p(0.61, 0.06))
      ..ln(p(0.76, 0.03)),
    Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = u * 0.055
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round,
  );

  // dome
  c.drawPath(
    Path()
      ..addArc(
        Rect.fromLTRB(p(0.25, 0).dx, p(0, 0.16).dy, p(0.75, 0).dx, p(0, 0.40).dy),
        pi,
        pi,
      ),
    Paint()..color = Colors.white.withValues(alpha: 0.92),
  );

  // body
  final body = Path()
    ..addPolygon([p(0.21, 0.34), p(0.79, 0.34), p(0.70, 0.95), p(0.30, 0.95)], true);
  c.drawPath(
    body,
    Paint()
      ..shader = LinearGradient(
        colors: [
          Color.lerp(color, Colors.black, 0.25)!,
          Color.lerp(color, Colors.white, 0.15)!,
          Color.lerp(color, Colors.black, 0.30)!,
        ],
        stops: const [0, 0.35, 1],
      ).createShader(Rect.fromLTWH(r.left + u * 0.2, r.top, u * 0.6, u)),
  );

  // highlight
  c.drawPath(
    Path()
      ..addPolygon(
          [p(0.26, 0.38), p(0.30, 0.38), p(0.36, 0.90), p(0.33, 0.90)], true),
    Paint()..color = Colors.white.withValues(alpha: 0.16),
  );

  // label band
  double xl(double y) => _lerp(0.21, 0.30, (y - 0.34) / 0.61);
  c.drawPath(
    Path()
      ..addPolygon([
        p(xl(0.52), 0.52),
        p(1 - xl(0.52), 0.52),
        p(1 - xl(0.78), 0.78),
        p(xl(0.78), 0.78),
      ], true),
    Paint()..color = Colors.white.withValues(alpha: 0.92),
  );
  _star(c, p(0.5, 0.65), u * 0.06, color);

  // lid
  c.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromLTRB(p(0.18, 0).dx, p(0, 0.27).dy, p(0.82, 0).dx, p(0, 0.34).dy),
      Radius.circular(u * 0.03),
    ),
    Paint()..color = Colors.white,
  );

  // lemon slice
  if (lemon) {
    final lc = p(0.27, 0.30);
    c.drawCircle(lc, u * 0.085, Paint()..color = const Color(0xFFF4C430));
    c.drawCircle(lc, u * 0.065, Paint()..color = const Color(0xFFFFF2A8));
    final spoke = Paint()
      ..color = const Color(0xFFF4C430)
      ..strokeWidth = u * 0.012;
    for (var i = 0; i < 6; i++) {
      final a = i * pi / 3;
      c.drawLine(lc, lc + Offset(cos(a), sin(a)) * (u * 0.065), spoke);
    }
  }
}

void _bottle(Canvas c, Rect r) {
  final u = r.width;
  Offset p(double x, double y) => Offset(r.left + x * u, r.top + y * u);

  _shadow(c, p(0.5, 0.975), u * 0.5, u * 0.06);

  final body = Path()
    ..mv(p(0.43, 0.20))
    ..cu(p(0.43, 0.28), p(0.27, 0.28), p(0.27, 0.40))
    ..ln(p(0.27, 0.88))
    ..qu(p(0.27, 0.96), p(0.35, 0.96))
    ..ln(p(0.65, 0.96))
    ..qu(p(0.73, 0.96), p(0.73, 0.88))
    ..ln(p(0.73, 0.40))
    ..cu(p(0.73, 0.28), p(0.57, 0.28), p(0.57, 0.20))
    ..close();

  c.save();
  c.clipPath(body);
  c.drawPath(
    body,
    Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFD9EEFF), Color(0xFF8EC8F5)],
      ).createShader(Rect.fromLTWH(r.left, r.top, u, u)),
  );
  // label
  c.drawRect(
    Rect.fromLTRB(p(0.2, 0).dx, p(0, 0.52).dy, p(0.8, 0).dx, p(0, 0.76).dy),
    Paint()..color = const Color(0xFF1E88E5),
  );
  c.drawCircle(p(0.5, 0.64), u * 0.06, Paint()..color = Colors.white);
  // highlight
  c.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromLTRB(p(0.31, 0).dx, p(0, 0.40).dy, p(0.35, 0).dx, p(0, 0.86).dy),
      Radius.circular(u * 0.02),
    ),
    Paint()..color = Colors.white.withValues(alpha: 0.45),
  );
  c.restore();

  // cap
  c.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromLTRB(p(0.41, 0).dx, p(0, 0.05).dy, p(0.59, 0).dx, p(0, 0.14).dy),
      Radius.circular(u * 0.02),
    ),
    Paint()..color = const Color(0xFF1565C0),
  );
  c.drawRect(
    Rect.fromLTRB(p(0.42, 0).dx, p(0, 0.14).dy, p(0.58, 0).dx, p(0, 0.17).dy),
    Paint()..color = Colors.white.withValues(alpha: 0.75),
  );
}