import 'dart:math';
import 'package:flutter/material.dart' hide Text;
import 'package:cinora/widgets/cinora_text.dart';

enum BackdropStyle { home, movies, cinemas, list, games, soft }

class _DarkBg {
  final String asset;
  final Alignment align;
  final double top;
  final double mid;
  final double bottom;
  const _DarkBg(this.asset, this.align, this.top, this.mid, this.bottom);
}

// overlay numbers = how dark the fade is (higher = darker)
const _darkBgs = <BackdropStyle, _DarkBg>{
  BackdropStyle.movies: _DarkBg('assets/images/movies_dark_bg.png',
      Alignment.center, 0.30, 0.45, 0.70),
  BackdropStyle.cinemas: _DarkBg('assets/images/cinemas_dark_bg.png',
      Alignment.topCenter, 0.50, 0.65, 0.82),
  BackdropStyle.list: _DarkBg('assets/images/list_dark_bg.png',
      Alignment.center, 0.35, 0.50, 0.72),
  BackdropStyle.games: _DarkBg('assets/images/games_dark_bg.png',
      Alignment.center, 0.30, 0.45, 0.68),
};

class _DarkBackdrop extends StatelessWidget {
  final _DarkBg bg;
  const _DarkBackdrop(this.bg);

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          bg.asset,
          fit: BoxFit.cover,
          alignment: bg.align,
          filterQuality: FilterQuality.high,
          errorBuilder: (_, __, ___) => const SizedBox.shrink(),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.black.withValues(alpha: bg.top),
                Colors.black.withValues(alpha: bg.mid),
                Colors.black.withValues(alpha: bg.bottom),
              ],
              stops: const [0, 0.5, 1],
            ),
          ),
        ),
      ],
    );
  }
}

/// A Scaffold with a themed background: painted scenes in light mode,
/// photos in dark mode (for the pages listed in _darkBgs).
class BackdropScaffold extends StatelessWidget {
  final BackdropStyle style;
  final PreferredSizeWidget? appBar;
  final Widget? body;
  final Widget? bottomNavigationBar;

  const BackdropScaffold({
    super.key,
    required this.style,
    this.appBar,
    this.body,
    this.bottomNavigationBar,
  });

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final db = dark ? _darkBgs[style] : null;
    return Stack(
      fit: StackFit.expand,
      children: [
        if (!dark)
          Positioned.fill(
            child: RepaintBoundary(
              child: CustomPaint(painter: _LightPainter(style)),
            ),
          )
        else if (db != null)
          Positioned.fill(child: RepaintBoundary(child: _DarkBackdrop(db)))
        else
          const SizedBox.shrink(),
        Scaffold(
          backgroundColor: (!dark || db != null) ? Colors.transparent : null,
          appBar: appBar,
          body: body,
          bottomNavigationBar: bottomNavigationBar,
        ),
      ],
    );
  }
}

const _cream = Color(0xFFF6EEE9);
const _rose = Color(0xFFE6C3B8);
const _maroon = Color(0xFF5C1018);
const _red = Color(0xFF8E1220);
const _gold = Color(0xFFD9A441);

class _LightPainter extends CustomPainter {
  final BackdropStyle style;
  const _LightPainter(this.style);

  @override
  void paint(Canvas c, Size s) {
    switch (style) {
      case BackdropStyle.home:
        _home(c, s);
        break;
      case BackdropStyle.movies:
        _movies(c, s);
        break;
      case BackdropStyle.cinemas:
        _cinemas(c, s);
        break;
      case BackdropStyle.list:
        _list(c, s);
        break;
      case BackdropStyle.games:
        _games(c, s);
        break;
      case BackdropStyle.soft:
        _soft(c, s);
        break;
    }
  }

  @override
  bool shouldRepaint(covariant _LightPainter old) => old.style != style;
}

// ---------------------------------------------------------------
// shared helpers
// ---------------------------------------------------------------

void _fill(Canvas c, Size s, List<Color> colors, List<double> stops) {
  final r = Offset.zero & s;
  c.drawRect(
    r,
    Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: colors,
        stops: stops,
      ).createShader(r),
  );
}

void _blob(Canvas c, Offset o, double r, Color col, double blur) {
  c.drawCircle(
    o,
    r,
    Paint()
      ..color = col
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, blur),
  );
}

void _sparkle(Canvas c, Offset o, double r, Color col) {
  final p = Path()
    ..moveTo(o.dx, o.dy - r)
    ..quadraticBezierTo(o.dx, o.dy, o.dx + r, o.dy)
    ..quadraticBezierTo(o.dx, o.dy, o.dx, o.dy + r)
    ..quadraticBezierTo(o.dx, o.dy, o.dx - r, o.dy)
    ..quadraticBezierTo(o.dx, o.dy, o.dx, o.dy - r)
    ..close();
  c.drawPath(p, Paint()..color = col);
}

void _confetti(Canvas c, Size s, int seed, int count) {
  final r = Random(seed);
  const cols = [_red, _gold, _maroon, Color(0xFFE08A6B)];
  for (var i = 0; i < count; i++) {
    final o = Offset(r.nextDouble() * s.width, r.nextDouble() * s.height);
    final size = 4 + r.nextDouble() * 6;
    final col =
        cols[r.nextInt(cols.length)].withValues(alpha: 0.22 + r.nextDouble() * 0.2);
    final fill = Paint()..color = col;
    final line = Paint()
      ..color = col
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round;
    switch (i % 5) {
      case 0:
        c.drawCircle(o, size * 0.6, fill);
        break;
      case 1:
        c.drawCircle(o, size, line);
        break;
      case 2:
        c.drawLine(o + Offset(-size, 0), o + Offset(size, 0), line);
        c.drawLine(o + Offset(0, -size), o + Offset(0, size), line);
        break;
      case 3:
        _sparkle(c, o, size * 1.2, col);
        break;
      default:
        c.drawCircle(o, size * 0.6, fill);
        c.drawCircle(o + Offset(size * 0.7, -size * 0.2), size * 0.5, fill);
        c.drawCircle(o + Offset(-size * 0.6, size * 0.3), size * 0.5, fill);
    }
  }
}

// ---------------------------------------------------------------
// HOME: theater stage
// ---------------------------------------------------------------

void _home(Canvas c, Size s) {
  final w = s.width, h = s.height;
  _fill(c, s, const [Color(0xFFF2DCD1), _cream, _cream], const [0, 0.5, 1]);

  final coneRect = Rect.fromLTWH(0, 0, w, h * 0.62);
  final cone = Path()
    ..moveTo(w * 0.40, 0)
    ..lineTo(w * 0.60, 0)
    ..lineTo(w * 1.05, h * 0.62)
    ..lineTo(-w * 0.05, h * 0.62)
    ..close();
  c.drawPath(
    cone,
    Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Colors.white.withValues(alpha: 0.8),
          Colors.white.withValues(alpha: 0),
        ],
      ).createShader(coneRect)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 28),
  );

  _drape(c, w, true);
  _drape(c, w, false);
  _valance(c, w);

  _sparkle(c, Offset(w * 0.32, 128), 7, _gold.withValues(alpha: 0.7));
  _sparkle(c, Offset(w * 0.70, 96), 5, _red.withValues(alpha: 0.30));
  _sparkle(c, Offset(w * 0.55, 210), 6, _gold.withValues(alpha: 0.55));
  _sparkle(c, Offset(w * 0.85, 330), 7, _red.withValues(alpha: 0.25));
  _sparkle(c, Offset(w * 0.15, h * 0.62), 6, _gold.withValues(alpha: 0.5));
  _blob(c, Offset(w * 0.5, h * 0.95), w * 0.6,
      _rose.withValues(alpha: 0.35), 70);
}

void _valance(Canvas c, double w) {
  const n = 7;
  final sw = w / n;
  const base = 30.0;
  final fill = Path()
    ..moveTo(0, 0)
    ..lineTo(w, 0)
    ..lineTo(w, base);
  final edge = Path()..moveTo(w, base);
  for (var i = n - 1; i >= 0; i--) {
    final x1 = i * sw;
    fill.quadraticBezierTo(x1 + sw / 2, base + 26, x1, base);
    edge.quadraticBezierTo(x1 + sw / 2, base + 26, x1, base);
  }
  fill.close();
  c.drawPath(
    fill,
    Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          _maroon.withValues(alpha: 0.22),
          _red.withValues(alpha: 0.10),
        ],
      ).createShader(Rect.fromLTWH(0, 0, w, base + 26)),
  );
  c.drawPath(
    edge,
    Paint()
      ..color = _gold.withValues(alpha: 0.45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6,
  );
}

void _drape(Canvas c, double w, bool left) {
  double x(double v) => left ? v : w - v;
  final path = Path()
    ..moveTo(x(0), 0)
    ..lineTo(x(w * 0.30), 0)
    ..cubicTo(x(w * 0.30), 140, x(w * 0.11), 190, x(w * 0.07), 300)
    ..quadraticBezierTo(x(w * 0.045), 340, x(0), 346)
    ..close();
  c.drawPath(
    path,
    Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          _maroon.withValues(alpha: 0.20),
          _red.withValues(alpha: 0.02),
        ],
      ).createShader(Rect.fromLTWH(0, 0, w, 346)),
  );
  final pleat = Paint()
    ..color = _maroon.withValues(alpha: 0.10)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2;
  for (var i = 1; i <= 4; i++) {
    c.drawPath(
      Path()
        ..moveTo(x(w * 0.06 * i), 34)
        ..cubicTo(x(w * 0.06 * i), 150, x(w * (0.02 * i + 0.01)), 210,
            x(w * 0.012 * i), 322),
      pleat,
    );
  }
  c.drawLine(
    Offset(x(0), 250),
    Offset(x(w * 0.085), 262),
    Paint()
      ..color = _gold.withValues(alpha: 0.5)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round,
  );
}

// ---------------------------------------------------------------
// MOVIES: film strips + confetti
// ---------------------------------------------------------------

void _movies(Canvas c, Size s) {
  final w = s.width, h = s.height;
  _fill(c, s, const [Color(0xFFF7E8DF), _cream, Color(0xFFF3DDD3)],
      const [0, 0.5, 1]);
  _blob(c, Offset(w * 0.92, h * 0.10), w * 0.42,
      const Color(0xFFF2B8A2).withValues(alpha: 0.38), 60);
  _blob(c, Offset(w * 0.02, h * 0.52), w * 0.40,
      _rose.withValues(alpha: 0.5), 70);
  _blob(c, Offset(w * 0.88, h * 0.94), w * 0.50,
      const Color(0xFFE9B96E).withValues(alpha: 0.25), 80);
  _filmStrip(c, Offset(w * 0.80, 150), w * 1.6, -0.38, _maroon, 0.07);
  _filmStrip(c, Offset(w * 0.12, h * 0.80), w * 1.6, -0.38, _maroon, 0.06);
  _confetti(c, s, 11, 26);
}

void _filmStrip(
    Canvas c, Offset ctr, double len, double angle, Color col, double a) {
  c.save();
  c.translate(ctr.dx, ctr.dy);
  c.rotate(angle);
  const hh = 62.0;
  final l = -len / 2, r = len / 2;
  c.drawRect(Rect.fromLTRB(l, -hh / 2, r, hh / 2),
      Paint()..color = col.withValues(alpha: a));
  final hole = Paint()..color = col.withValues(alpha: a * 2.2);
  for (var x = l + 6; x < r; x += 16) {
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
    ..color = col.withValues(alpha: a * 1.6)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.5;
  for (var x = l + 12; x < r - 60; x += 70) {
    c.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(x, -hh / 2 + 16, 58, hh - 32),
            const Radius.circular(5)),
        frame);
  }
  c.restore();
}

// ---------------------------------------------------------------
// CINEMAS: marquee lights + seat silhouettes
// ---------------------------------------------------------------

void _cinemas(Canvas c, Size s) {
  final w = s.width, h = s.height;
  _fill(c, s, const [Color(0xFFF1D6CA), _cream, Color(0xFFF2DED4)],
      const [0, 0.38, 1]);

  for (var i = 1; i < 6; i++) {
    final x = w * i / 6;
    final beam = Path()
      ..moveTo(x - 6, 50)
      ..lineTo(x + 6, 50)
      ..lineTo(x + 40, h * 0.5)
      ..lineTo(x - 40, h * 0.5)
      ..close();
    c.drawPath(
      beam,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            const Color(0xFFFFF3C4).withValues(alpha: 0.45),
            const Color(0xFFFFF3C4).withValues(alpha: 0),
          ],
        ).createShader(Rect.fromLTWH(0, 50, w, h * 0.45)),
    );
  }
  _marquee(c, w);
  _seats(c, s);
}

void _marquee(Canvas c, double w) {
  Offset pt(double t) {
    final u = 1 - t;
    return Offset(
      u * u * -10 + 2 * u * t * (w / 2) + t * t * (w + 10),
      u * u * 20 + 2 * u * t * 64 + t * t * 20,
    );
  }

  c.drawPath(
    Path()
      ..moveTo(-10, 20)
      ..quadraticBezierTo(w / 2, 64, w + 10, 20),
    Paint()
      ..color = _maroon.withValues(alpha: 0.16)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round,
  );
  final n = (w / 28).floor();
  for (var i = 0; i <= n; i++) {
    final o = pt(i / n);
    _blob(c, o, 8, const Color(0xFFFFC542).withValues(alpha: 0.45), 5);
    c.drawCircle(o, 4.2, Paint()..color = const Color(0xFFFFE9A8));
    c.drawCircle(
      o,
      4.2,
      Paint()
        ..color = _gold.withValues(alpha: 0.6)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
  }
}

void _seats(Canvas c, Size s) {
  final w = s.width, h = s.height;
  const rows = [
    [0.60, 0.80, 0.045],
    [0.85, 0.89, 0.07],
    [1.15, 0.99, 0.10],
  ];
  for (final row in rows) {
    final k = row[0];
    final y = h * row[1];
    final sw = 50 * k, gap = 10 * k;
    final p = Paint()..color = _maroon.withValues(alpha: row[2]);
    final n = (w / (sw + gap)).ceil() + 1;
    final start = (w - n * (sw + gap) + gap) / 2;
    for (var i = 0; i < n; i++) {
      final x = start + i * (sw + gap);
      c.drawRRect(
        RRect.fromRectAndCorners(
          Rect.fromLTWH(x + 4 * k, y - 62 * k, sw - 8 * k, 46 * k),
          topLeft: Radius.circular(18 * k),
          topRight: Radius.circular(18 * k),
          bottomLeft: Radius.circular(6 * k),
          bottomRight: Radius.circular(6 * k),
        ),
        p,
      );
      c.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromLTWH(x - 2 * k, y - 32 * k, 9 * k, 30 * k),
              Radius.circular(4 * k)),
          p);
      c.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromLTWH(x + sw - 7 * k, y - 32 * k, 9 * k, 30 * k),
              Radius.circular(4 * k)),
          p);
      c.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromLTWH(x + 6 * k, y - 18 * k, sw - 12 * k, 18 * k),
              Radius.circular(7 * k)),
          p);
    }
  }
}

// ---------------------------------------------------------------
// MY LIST: dotted paper, bookmarks, ticket stubs
// ---------------------------------------------------------------

void _list(Canvas c, Size s) {
  final w = s.width, h = s.height;
  _fill(c, s, const [Color(0xFFF4E2D9), _cream, _cream], const [0, 0.5, 1]);
  final dot = Paint()..color = _maroon.withValues(alpha: 0.07);
  for (var y = 22.0; y < h; y += 26) {
    for (var x = 22.0; x < w; x += 26) {
      c.drawCircle(Offset(x, y), 1.2, dot);
    }
  }
  _blob(c, Offset(w * 0.95, h * 0.2), w * 0.35,
      _rose.withValues(alpha: 0.45), 60);
  _blob(c, Offset(w * 0.05, h * 0.78), w * 0.35,
      const Color(0xFFE9B96E).withValues(alpha: 0.22), 70);
  _bookmark(c, w * 0.10, 150, 26, _red, 0.20);
  _bookmark(c, w * 0.18, 96, 20, _gold, 0.30);
  _bookmark(c, w * 0.90, 190, 28, _maroon, 0.16);
  _ticket(c, Offset(w * 0.78, h * 0.30), 150, 62, 0.35);
  _ticket(c, Offset(w * 0.22, h * 0.62), 150, 62, -0.30);
  _ticket(c, Offset(w * 0.80, h * 0.84), 150, 62, -0.18);
}

void _bookmark(
    Canvas c, double x, double len, double bw, Color col, double a) {
  final p = Path()
    ..moveTo(x - bw / 2, -2)
    ..lineTo(x + bw / 2, -2)
    ..lineTo(x + bw / 2, len)
    ..lineTo(x, len - bw * 0.45)
    ..lineTo(x - bw / 2, len)
    ..close();
  c.drawPath(p, Paint()..color = col.withValues(alpha: a));
  c.drawLine(
    Offset(x - bw * 0.28, 4),
    Offset(x - bw * 0.28, len - bw * 0.7),
    Paint()
      ..color = Colors.white.withValues(alpha: 0.35)
      ..strokeWidth = 1.5,
  );
}

void _ticket(Canvas c, Offset ctr, double w, double h, double angle) {
  c.save();
  c.translate(ctr.dx, ctr.dy);
  c.rotate(angle);
  final body = Path()
    ..addRRect(RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset.zero, width: w, height: h),
        const Radius.circular(10)));
  final notch = Path()
    ..addOval(Rect.fromCircle(center: Offset(-w / 2, 0), radius: 9))
    ..addOval(Rect.fromCircle(center: Offset(w / 2, 0), radius: 9));
  final shape = Path.combine(PathOperation.difference, body, notch);
  c.drawPath(shape, Paint()..color = _red.withValues(alpha: 0.07));
  c.drawPath(
    shape,
    Paint()
      ..color = _red.withValues(alpha: 0.20)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4,
  );
  final dash = Paint()
    ..color = _red.withValues(alpha: 0.22)
    ..strokeWidth = 1.4;
  for (var y = -h / 2 + 8; y < h / 2 - 6; y += 8) {
    c.drawLine(Offset(-w / 2 + w * 0.26, y), Offset(-w / 2 + w * 0.26, y + 4), dash);
  }
  _sparkle(c, Offset(-w / 2 + w * 0.13, 0), 8, _gold.withValues(alpha: 0.6));
  final bar = Paint()..color = _red.withValues(alpha: 0.16);
  c.drawRRect(
      RRect.fromRectAndRadius(
          Rect.fromLTWH(-w / 2 + w * 0.34, -12, w * 0.46, 7),
          const Radius.circular(3)),
      bar);
  c.drawRRect(
      RRect.fromRectAndRadius(
          Rect.fromLTWH(-w / 2 + w * 0.34, 2, w * 0.30, 6),
          const Radius.circular(3)),
      bar);
  c.restore();
}

// ---------------------------------------------------------------
// GAMES: stripes, dice, rings
// ---------------------------------------------------------------

void _games(Canvas c, Size s) {
  final w = s.width, h = s.height;
  _fill(c, s, const [Color(0xFFF7E2D4), _cream, Color(0xFFF3D8CD)],
      const [0, 0.5, 1]);

  c.save();
  c.translate(w / 2, h / 2);
  c.rotate(-0.5);
  final stripe = Paint()..color = _maroon.withValues(alpha: 0.035);
  final big = max(w, h) * 1.6;
  for (var x = -big; x < big; x += 64) {
    c.drawRect(Rect.fromLTWH(x, -big, 28, big * 2), stripe);
  }
  c.restore();

  _blob(c, Offset(w * 0.1, h * 0.25), w * 0.35,
      _rose.withValues(alpha: 0.45), 70);
  _blob(c, Offset(w * 0.95, h * 0.65), w * 0.35,
      const Color(0xFFE9B96E).withValues(alpha: 0.25), 70);

  _die(c, Offset(w * 0.84, 110), 58, 0.35, 5, 0.18);
  _die(c, Offset(w * 0.12, h * 0.50), 46, -0.4, 3, 0.14);
  _die(c, Offset(w * 0.86, h * 0.86), 52, 0.2, 6, 0.14);

  final ring = Paint()
    ..color = _gold.withValues(alpha: 0.4)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 3;
  c.drawCircle(Offset(w * 0.10, 80), 22, ring);
  c.drawCircle(Offset(w * 0.92, h * 0.58), 16, ring);
  final tri = Path()
    ..moveTo(w * 0.26, h * 0.86)
    ..lineTo(w * 0.26 + 26, h * 0.86 + 44)
    ..lineTo(w * 0.26 - 26, h * 0.86 + 44)
    ..close();
  c.drawPath(
    tri,
    Paint()
      ..color = _red.withValues(alpha: 0.22)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeJoin = StrokeJoin.round,
  );
  _confetti(c, s, 5, 18);
}

void _die(Canvas c, Offset ctr, double size, double angle, int n, double a) {
  c.save();
  c.translate(ctr.dx, ctr.dy);
  c.rotate(angle);
  final rect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset.zero, width: size, height: size),
      Radius.circular(size * 0.22));
  c.drawRRect(rect, Paint()..color = Colors.white.withValues(alpha: 0.55));
  c.drawRRect(
    rect,
    Paint()
      ..color = _red.withValues(alpha: a + 0.08)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2,
  );
  final pip = Paint()..color = _red.withValues(alpha: a + 0.12);
  final d = size * 0.22;
  const pos = {
    1: [[0, 0]],
    2: [[-1, -1], [1, 1]],
    3: [[-1, -1], [0, 0], [1, 1]],
    4: [[-1, -1], [1, -1], [-1, 1], [1, 1]],
    5: [[-1, -1], [1, -1], [0, 0], [-1, 1], [1, 1]],
    6: [[-1, -1], [1, -1], [-1, 0], [1, 0], [-1, 1], [1, 1]],
  };
  for (final p in pos[n]!) {
    c.drawCircle(Offset(p[0] * d, p[1] * d), size * 0.07, pip);
  }
  c.restore();
}

// ---------------------------------------------------------------
// SOFT: quiet blush gradient for secondary pages
// ---------------------------------------------------------------

void _soft(Canvas c, Size s) {
  final w = s.width, h = s.height;
  _fill(c, s, const [Color(0xFFF3DED4), _cream, _cream], const [0, 0.45, 1]);
  _blob(c, Offset(w * 0.9, 40), w * 0.4, _rose.withValues(alpha: 0.5), 60);
  _blob(c, Offset(w * 0.05, h * 0.8), w * 0.35,
      const Color(0xFFE9B96E).withValues(alpha: 0.22), 70);
  final beam = Path()
    ..moveTo(w * 0.62, 0)
    ..lineTo(w * 1.0, 0)
    ..lineTo(w * 0.25, h * 0.7)
    ..lineTo(-w * 0.1, h * 0.7)
    ..close();
  c.drawPath(
    beam,
    Paint()
      ..shader = LinearGradient(
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        colors: [
          Colors.white.withValues(alpha: 0.5),
          Colors.white.withValues(alpha: 0),
        ],
      ).createShader(Offset.zero & s)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 26),
  );
  _sparkle(c, Offset(w * 0.12, 70), 7, _red.withValues(alpha: 0.25));
  _sparkle(c, Offset(w * 0.86, 190), 6, _gold.withValues(alpha: 0.5));
  _sparkle(c, Offset(w * 0.30, h * 0.55), 5, _gold.withValues(alpha: 0.4));
  _sparkle(c, Offset(w * 0.78, h * 0.80), 7, _red.withValues(alpha: 0.2));
}