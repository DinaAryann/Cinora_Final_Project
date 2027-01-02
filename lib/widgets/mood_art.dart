import 'dart:math';
import 'package:flutter/material.dart' hide Text;
import 'package:cinora/widgets/cinora_text.dart';
import '../screens/movie_grid_screen.dart';
import '../models/movie.dart';
import '../services/tmdb_service.dart';

class MoodDef {
  final String id;
  final String name;
  final String tag;
  final List<int> genres;
  final bool all;
  final Color a;
  final Color b;
  const MoodDef(this.id, this.name, this.tag, this.genres, this.a, this.b,
      {this.all = false});
}

const kMoods = [
  MoodDef('happy', 'Happy', 'Feel-good', [35, 10751, 16],
      Color(0xFFFFA62B), Color(0xFFD9480F)),
  MoodDef('broken', 'Heartbroken', 'Tearjerkers', [18, 10749],
      Color(0xFFD7263D), Color(0xFF5A0F2B),
      all: true),
  MoodDef('hyped', 'Hyped', 'Adrenaline', [28, 12], Color(0xFFFF5D2A),
      Color(0xFF8E1220)),
  MoodDef('cozy', 'Cozy', 'Warm & soft', [10751, 16, 10749, 35],
      Color(0xFFB5651D), Color(0xFF4A2511)),
  MoodDef('scared', 'Scared', 'Chills', [27, 53], Color(0xFF6A4C93),
      Color(0xFF1B1035)),
  MoodDef('mind', 'Mind-blown', 'Twists', [878, 9648, 53],
      Color(0xFF3A86FF), Color(0xFF1B1B5E)),
];

class MoodRow extends StatefulWidget {
  const MoodRow({super.key});

  @override
  State<MoodRow> createState() => _MoodRowState();
}

class _MoodRowState extends State<MoodRow> {
  late final PageController _controller;

  @override
  void initState() {
    super.initState();

    _controller = PageController(
  initialPage: 2,
  viewportFraction: 0.40,
);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 205,
      child: PageView.builder(
        controller: _controller,
        itemCount: kMoods.length,
        physics: const BouncingScrollPhysics(),
        clipBehavior: Clip.none,
        itemBuilder: (context, index) {
          return AnimatedBuilder(
            animation: _controller,
            builder: (context, child) {
              double page = 0;

              if (_controller.hasClients) {
                page = _controller.page ??
                    _controller.initialPage.toDouble();
              }

              final distance = (page - index).abs();

              final scale = (1 - distance * 0.16)
                  .clamp(0.82, 1.0);

              final verticalOffset = distance * 12;

              return Transform.translate(
                offset: Offset(0, verticalOffset),
                child: Transform.scale(
                  scale: scale,
                  child: child,
                ),
              );
            },
            child: Center(
              child: _MoodCard(kMoods[index]),
            ),
          );
        },
      ),
    );
  }
}

class _MoodCard extends StatelessWidget {
  final MoodDef m;

  const _MoodCard(this.m);

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Movie>>(
      future: TmdbService.byGenres(m.genres, all: m.all),
      builder: (context, snapshot) {
        final movies = snapshot.data ?? [];

        final movie = movies.isNotEmpty
            ? movies.firstWhere(
                (movie) => movie.backdrop != null,
                orElse: () => movies.first,
              )
            : null;

        final imageUrl = movie?.backdrop ?? movie?.poster;

        return GestureDetector(
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => MovieGridScreen(
                title: m.name,
                future: TmdbService.byGenres(
                  m.genres,
                  all: m.all,
                ),
              ),
            ),
          ),
          child: Container(
            width: 220,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(28),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.15),
              ),
              color: const Color(0xFF280C13),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.30),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(28),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (imageUrl != null)
                    Image.network(
                      imageUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) =>
                          Container(color: m.b),
                    ),

                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          Colors.black.withValues(alpha: 0.25),
                          Colors.black.withValues(alpha: 0.9),
                        ],
                      ),
                    ),
                  ),

                  Positioned(
                    left: 16,
                    right: 12,
                    bottom: 18,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          m.name,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          m.tag,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
// ------------------------------------------------------------------
// Illustrations
// ------------------------------------------------------------------

class MoodPainter extends CustomPainter {
  final String id;
  const MoodPainter(this.id);

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    switch (id) {
      case 'happy':
        _happy(canvas, s);
        break;
      case 'broken':
        _broken(canvas, s);
        break;
      case 'hyped':
        _hyped(canvas, s);
        break;
      case 'cozy':
        _mug(canvas, s);
        break;
      case 'scared':
        _ghost(canvas, s);
        break;
      default:
        _bulb(canvas, s);
    }
  }

  @override
  bool shouldRepaint(covariant MoodPainter old) => old.id != id;
}

Path _heartPath(Rect r) {
  final w = r.width, h = r.height;
  return Path()
    ..moveTo(r.left + w * 0.5, r.top + h * 0.95)
    ..cubicTo(r.left - w * 0.15, r.top + h * 0.55, r.left + w * 0.05,
        r.top - h * 0.05, r.left + w * 0.5, r.top + h * 0.28)
    ..cubicTo(r.left + w * 0.95, r.top - h * 0.05, r.right + w * 0.15,
        r.top + h * 0.55, r.left + w * 0.5, r.top + h * 0.95)
    ..close();
}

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

void _happy(Canvas c, double s) {
  final ctr = Offset(s / 2, s / 2);
  final ray = Paint()
    ..color = Colors.white.withValues(alpha: 0.85)
    ..strokeWidth = s * 0.055
    ..strokeCap = StrokeCap.round;
  for (var i = 0; i < 10; i++) {
    final a = i * 2 * pi / 10;
    final d = Offset(cos(a), sin(a));
    c.drawLine(ctr + d * (s * 0.36), ctr + d * (s * (i.isEven ? 0.48 : 0.43)),
        ray);
  }
  final face = Rect.fromCircle(center: ctr, radius: s * 0.28);
  c.drawCircle(
    ctr,
    s * 0.28,
    Paint()
      ..shader = const RadialGradient(
        center: Alignment(-0.3, -0.4),
        colors: [Color(0xFFFFF59D), Color(0xFFFFC107)],
      ).createShader(face),
  );
  const brown = Color(0xFF5D3A00);
  final dark = Paint()..color = brown;
  c.drawOval(
      Rect.fromCenter(
          center: ctr + Offset(-s * 0.09, -s * 0.05),
          width: s * 0.07,
          height: s * 0.10),
      dark);
  c.drawOval(
      Rect.fromCenter(
          center: ctr + Offset(s * 0.09, -s * 0.05),
          width: s * 0.07,
          height: s * 0.10),
      dark);
  c.drawArc(
    Rect.fromCenter(
        center: ctr + Offset(0, s * 0.02), width: s * 0.30, height: s * 0.24),
    0.25,
    pi - 0.5,
    false,
    Paint()
      ..color = brown
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.04
      ..strokeCap = StrokeCap.round,
  );
  final cheek = Paint()..color = const Color(0xFFFF8A65).withValues(alpha: 0.6);
  c.drawCircle(ctr + Offset(-s * 0.17, s * 0.07), s * 0.04, cheek);
  c.drawCircle(ctr + Offset(s * 0.17, s * 0.07), s * 0.04, cheek);
}

void _broken(Canvas c, double s) {
  final r = Rect.fromLTWH(s * 0.10, s * 0.10, s * 0.80, s * 0.74);
  final heart = _heartPath(r);
  c.drawPath(
    heart,
    Paint()
      ..color = const Color(0xFFFF4D6D).withValues(alpha: 0.35)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, s * 0.08),
  );

  double zx(double x) => r.left + x * r.width;
  double zy(double y) => r.top + y * r.height;
  final zig = [
    Offset(zx(0.50), zy(-0.10)),
    Offset(zx(0.58), zy(0.18)),
    Offset(zx(0.44), zy(0.38)),
    Offset(zx(0.57), zy(0.58)),
    Offset(zx(0.45), zy(0.76)),
    Offset(zx(0.52), zy(1.10)),
  ];
  final left = Path()..moveTo(zig.first.dx, zig.first.dy);
  final right = Path()..moveTo(zig.first.dx, zig.first.dy);
  for (final p in zig.skip(1)) {
    left.lineTo(p.dx, p.dy);
    right.lineTo(p.dx, p.dy);
  }
  left
    ..lineTo(r.left - r.width * 0.3, zy(1.10))
    ..lineTo(r.left - r.width * 0.3, zy(-0.10))
    ..close();
  right
    ..lineTo(r.right + r.width * 0.3, zy(1.10))
    ..lineTo(r.right + r.width * 0.3, zy(-0.10))
    ..close();

  void half(Path clip, double dx, double dy, double rot, List<Color> cols) {
    c.save();
    final cen = r.center;
    c.translate(cen.dx + dx, cen.dy + dy);
    c.rotate(rot);
    c.translate(-cen.dx, -cen.dy);
    c.clipPath(clip);
    c.drawPath(
      heart,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: cols,
        ).createShader(r),
    );
    c.restore();
  }

  half(left, -s * 0.035, s * 0.012, -0.10,
      const [Color(0xFFFF6B8B), Color(0xFFC9184A)]);
  half(right, s * 0.035, s * 0.012, 0.10,
      const [Color(0xFFFF4D6D), Color(0xFF9D0208)]);

  // tear drop
  final o = Offset(s * 0.5, s * 0.90);
  final drop = Path()
    ..moveTo(o.dx, o.dy - s * 0.07)
    ..cubicTo(o.dx + s * 0.05, o.dy - s * 0.01, o.dx + s * 0.04, o.dy + s * 0.05,
        o.dx, o.dy + s * 0.05)
    ..cubicTo(o.dx - s * 0.04, o.dy + s * 0.05, o.dx - s * 0.05, o.dy - s * 0.01,
        o.dx, o.dy - s * 0.07)
    ..close();
  c.drawPath(drop, Paint()..color = const Color(0xFF9AD7FF));
}

Path _flamePath(double s) => Path()
  ..moveTo(0.50 * s, 0.04 * s)
  ..cubicTo(0.55 * s, 0.28 * s, 0.88 * s, 0.38 * s, 0.82 * s, 0.66 * s)
  ..cubicTo(0.78 * s, 0.88 * s, 0.62 * s, 0.96 * s, 0.50 * s, 0.96 * s)
  ..cubicTo(0.38 * s, 0.96 * s, 0.22 * s, 0.88 * s, 0.18 * s, 0.66 * s)
  ..cubicTo(0.15 * s, 0.48 * s, 0.30 * s, 0.40 * s, 0.34 * s, 0.26 * s)
  ..cubicTo(0.38 * s, 0.34 * s, 0.42 * s, 0.38 * s, 0.46 * s, 0.36 * s)
  ..cubicTo(0.46 * s, 0.24 * s, 0.46 * s, 0.12 * s, 0.50 * s, 0.04 * s)
  ..close();

void _hyped(Canvas c, double s) {
  final box = Rect.fromLTWH(0, 0, s, s);
  final flame = _flamePath(s);
  c.drawPath(
    flame,
    Paint()
      ..color = const Color(0xFFFFB300).withValues(alpha: 0.4)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, s * 0.08),
  );
  c.drawPath(
    flame,
    Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFFFD60A), Color(0xFFFF6D00), Color(0xFFE5383B)],
      ).createShader(box),
  );
  // inner flame
  c.save();
  c.translate(0.5 * s, 0.96 * s);
  c.scale(0.55);
  c.translate(-0.5 * s, -0.96 * s);
  c.drawPath(
    flame,
    Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFFFF9C4), Color(0xFFFFC300)],
      ).createShader(box),
  );
  c.restore();
  _spark(c, Offset(s * 0.86, s * 0.16), s * 0.06, Colors.white);
  _spark(c, Offset(s * 0.12, s * 0.40), s * 0.04, Colors.white70);
}

void _mug(Canvas c, double s) {
  // saucer
  c.drawOval(Rect.fromLTRB(s * 0.08, s * 0.84, s * 0.74, s * 0.95),
      Paint()..color = Colors.white.withValues(alpha: 0.25));
  // handle
  c.drawArc(
    Rect.fromLTWH(s * 0.50, s * 0.46, s * 0.32, s * 0.28),
    -pi / 2,
    pi,
    false,
    Paint()
      ..color = const Color(0xFFF2B98B)
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.065
      ..strokeCap = StrokeCap.round,
  );
  // body
  final body = RRect.fromLTRBR(
      s * 0.16, s * 0.38, s * 0.66, s * 0.86, Radius.circular(s * 0.10));
  c.drawRRect(
    body,
    Paint()
      ..shader = const LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: [Color(0xFFFFE8D1), Color(0xFFF2B98B)],
      ).createShader(body.outerRect),
  );
  // coffee
  c.drawOval(Rect.fromLTRB(s * 0.18, s * 0.35, s * 0.64, s * 0.43),
      Paint()..color = const Color(0xFF4E2A14));
  c.drawOval(Rect.fromLTRB(s * 0.23, s * 0.365, s * 0.59, s * 0.405),
      Paint()..color = const Color(0xFF7B4A28));
  // heart on the mug
  c.drawPath(_heartPath(Rect.fromLTWH(s * 0.31, s * 0.54, s * 0.20, s * 0.19)),
      Paint()..color = const Color(0xFFD62839));
  // steam
  final st = Paint()
    ..color = Colors.white.withValues(alpha: 0.85)
    ..style = PaintingStyle.stroke
    ..strokeWidth = s * 0.04
    ..strokeCap = StrokeCap.round;
  c.drawPath(
      Path()
        ..moveTo(s * 0.30, s * 0.30)
        ..cubicTo(s * 0.22, s * 0.22, s * 0.38, s * 0.16, s * 0.30, s * 0.06),
      st);
  c.drawPath(
      Path()
        ..moveTo(s * 0.46, s * 0.30)
        ..cubicTo(s * 0.38, s * 0.22, s * 0.54, s * 0.16, s * 0.46, s * 0.06),
      st);
}

void _ghost(Canvas c, double s) {
  c.drawCircle(
    Offset(s * 0.5, s * 0.5),
    s * 0.42,
    Paint()
      ..color = const Color(0xFFB388FF).withValues(alpha: 0.30)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, s * 0.10),
  );
  final body = Path()
    ..moveTo(s * 0.20, s * 0.90)
    ..lineTo(s * 0.20, s * 0.45)
    ..arcToPoint(Offset(s * 0.80, s * 0.45), radius: Radius.circular(s * 0.30))
    ..lineTo(s * 0.80, s * 0.90)
    ..quadraticBezierTo(s * 0.73, s * 0.78, s * 0.66, s * 0.90)
    ..quadraticBezierTo(s * 0.58, s * 0.78, s * 0.50, s * 0.90)
    ..quadraticBezierTo(s * 0.42, s * 0.78, s * 0.34, s * 0.90)
    ..quadraticBezierTo(s * 0.27, s * 0.78, s * 0.20, s * 0.90)
    ..close();
  c.drawPath(
    body,
    Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Colors.white, Color(0xFFD6C8FF)],
      ).createShader(Rect.fromLTWH(s * 0.2, s * 0.15, s * 0.6, s * 0.75)),
  );
  final dark = Paint()..color = const Color(0xFF2B1B4D);
  c.drawOval(
      Rect.fromCenter(
          center: Offset(s * 0.40, s * 0.46), width: s * 0.08, height: s * 0.12),
      dark);
  c.drawOval(
      Rect.fromCenter(
          center: Offset(s * 0.60, s * 0.46), width: s * 0.08, height: s * 0.12),
      dark);
  final shine = Paint()..color = Colors.white;
  c.drawCircle(Offset(s * 0.385, s * 0.44), s * 0.014, shine);
  c.drawCircle(Offset(s * 0.585, s * 0.44), s * 0.014, shine);
  c.drawOval(
      Rect.fromCenter(
          center: Offset(s * 0.5, s * 0.64), width: s * 0.10, height: s * 0.13),
      dark);
  final cheek = Paint()..color = const Color(0xFFFF8FB1).withValues(alpha: 0.6);
  c.drawCircle(Offset(s * 0.31, s * 0.56), s * 0.03, cheek);
  c.drawCircle(Offset(s * 0.69, s * 0.56), s * 0.03, cheek);
  _spark(c, Offset(s * 0.88, s * 0.14), s * 0.05, Colors.white);
}

void _bulb(Canvas c, double s) {
  final ctr = Offset(s * 0.5, s * 0.42);
  c.drawCircle(
    ctr,
    s * 0.36,
    Paint()
      ..color = const Color(0xFFFFEB3B).withValues(alpha: 0.30)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, s * 0.10),
  );
  final ray = Paint()
    ..color = Colors.white.withValues(alpha: 0.9)
    ..strokeWidth = s * 0.04
    ..strokeCap = StrokeCap.round;
  for (var i = 0; i <= 8; i++) {
    final a = pi + i * pi / 8;
    final d = Offset(cos(a), sin(a));
    c.drawLine(ctr + d * (s * 0.30), ctr + d * (s * 0.40), ray);
  }
  // neck + base
  final neck = RRect.fromLTRBR(
      s * 0.40, s * 0.60, s * 0.60, s * 0.72, Radius.circular(s * 0.03));
  c.drawRRect(neck, Paint()..color = const Color(0xFFB0BEC5));
  c.drawRRect(
      RRect.fromLTRBR(
          s * 0.42, s * 0.72, s * 0.58, s * 0.79, Radius.circular(s * 0.03)),
      Paint()..color = const Color(0xFF78909C));
  // glass
  final bulb = Rect.fromCircle(center: ctr, radius: s * 0.22);
  c.drawCircle(
    ctr,
    s * 0.22,
    Paint()
      ..shader = const RadialGradient(
        center: Alignment(-0.3, -0.4),
        colors: [Color(0xFFFFF9C4), Color(0xFFFFD54F)],
      ).createShader(bulb),
  );
  // filament
  c.drawPath(
    Path()
      ..moveTo(s * 0.42, s * 0.58)
      ..lineTo(s * 0.42, s * 0.44)
      ..lineTo(s * 0.46, s * 0.38)
      ..lineTo(s * 0.50, s * 0.44)
      ..lineTo(s * 0.54, s * 0.38)
      ..lineTo(s * 0.58, s * 0.44)
      ..lineTo(s * 0.58, s * 0.58),
    Paint()
      ..color = const Color(0xFFB26A00)
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.02
      ..strokeJoin = StrokeJoin.round,
  );
  _spark(c, Offset(s * 0.86, s * 0.12), s * 0.07, Colors.white);
  _spark(c, Offset(s * 0.12, s * 0.18), s * 0.05, Colors.white70);
}