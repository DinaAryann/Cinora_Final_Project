import 'dart:math';
import 'package:flutter/material.dart' hide Text;
import 'package:cinora/widgets/cinora_text.dart';
import 'package:flutter/services.dart';
import '../models/movie.dart';
import '../services/tmdb_service.dart';
import '../theme.dart';
import '../widgets/auth_widgets.dart';
import '../widgets/booking_widgets.dart';
import '../widgets/movie_widgets.dart';
import 'cinemas_screen.dart';
import '../services/app_settings.dart';
import '../widgets/booking_gate.dart';

class SurpriseScreen extends StatefulWidget {
  const SurpriseScreen({super.key});

  @override
  State<SurpriseScreen> createState() => _SurpriseScreenState();
}

class _SurpriseScreenState extends State<SurpriseScreen> {
  static const double _w = 150; // poster width
  static const double _h = 225; // poster height
  static const double _extent = 164; // poster + gap
  static const int _winnerIndex = 38;
  static const int _reelLength = 42;

  final _rnd = Random();
  final _ctrl = ScrollController();
  List<Movie> _pool = [];
  List<Movie> _reel = [];
  bool _loading = true;
  bool _spinning = false;
  bool _landed = false;
  bool _error = false;
  int _gen = 0;

  Movie get _winner => _reel[_winnerIndex];

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void dispose() {
    _gen++; // stops any running spin
    _ctrl.dispose();
    super.dispose();
  }

  List<Movie> _makeReel() {
    final shuffled = [..._pool]..shuffle(_rnd);
    return [for (var i = 0; i < _reelLength; i++) shuffled[i % shuffled.length]];
  }

  Future<void> _preload(List<Movie> reel) async {
    final futures = <Future<void>>[];
    for (final m in reel) {
      final u = m.poster;
      if (u == null) continue;
      futures.add(precacheImage(NetworkImage(u), context).catchError((_) {}));
    }
    await Future.wait(futures)
        .timeout(const Duration(seconds: 10), onTimeout: () => <void>[]);
  }

  Future<void> _start() async {
    final gen = ++_gen;
    setState(() {
      _loading = true;
      _spinning = false;
      _landed = false;
      _error = false;
    });
    try {
      if (_pool.isEmpty) _pool = await TmdbService.pool();
      if (_pool.length < 5) throw Exception('not enough movies');
      if (!mounted || gen != _gen) return;
      _reel = _makeReel();
      if (_ctrl.hasClients) _ctrl.jumpTo(0);
      await _preload(_reel);
      if (!mounted || gen != _gen) return;
      setState(() {
        _loading = false;
        _spinning = true;
      });
      await Future.delayed(const Duration(milliseconds: 500));
      if (!mounted || gen != _gen) return;
      await _ctrl.animateTo(
        _winnerIndex * _extent,
        duration: const Duration(milliseconds: 3800),
        curve: Curves.easeOutQuart,
      );
      if (!mounted || gen != _gen) return;
            if (AppSettings.instance.haptics) HapticFeedback.heavyImpact();
      setState(() {
        _spinning = false;
        _landed = true;
      });
    } catch (_) {
      if (!mounted || gen != _gen) return;
      setState(() {
        _loading = false;
        _spinning = false;
        _error = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: flowAppBar(context, 'Surprise Me'),
      body: _error
          ? Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                const Text('Could not load movies. Check your internet.'),
                const SizedBox(height: 12),
                ElevatedButton(
                    onPressed: _start, child: const Text('Try again')),
              ]),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.only(bottom: 32),
              child: Column(
                children: [
                  const SizedBox(height: 8),
                  _reelView(cs),
                  const SizedBox(height: 18),
                  if (_spinning)
                    Text('Rolling the reel...',
                        style: TextStyle(
                            fontSize: 15,
                            letterSpacing: 1,
                            color: cs.onSurface.withValues(alpha: 0.65))),
                  if (_landed) _result(cs),
                ],
              ),
            ),
    );
  }

  Widget _reelView(ColorScheme cs) {
    final bg = Theme.of(context).scaffoldBackgroundColor;
    final link = AppTheme.link(context);
    return SizedBox(
      height: 330,
      child: LayoutBuilder(
        builder: (context, cons) {
          final pad = (cons.maxWidth - _extent) / 2;
          return Stack(
            children: [
              ListView.builder(
                controller: _ctrl,
                scrollDirection: Axis.horizontal,
                physics: const NeverScrollableScrollPhysics(),
                padding: EdgeInsets.symmetric(horizontal: pad),
                itemExtent: _extent,
                itemCount: _reel.length,
                itemBuilder: (_, i) => AnimatedBuilder(
                  animation: _ctrl,
                  builder: (_, __) {
                    final off = _ctrl.hasClients ? _ctrl.offset : 0.0;
                    final d = ((off - i * _extent).abs() / _extent)
                        .clamp(0.0, 1.0)
                        .toDouble();
                    return Center(
                      child: Transform.scale(
                        scale: 1 + 0.22 * (1 - d),
                        child: SizedBox(
                          width: _w,
                          height: _h,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(16),
                            child: NetImage(_reel[i].poster),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              // soft fade on both edges
              Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                width: 70,
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                          colors: [bg, bg.withValues(alpha: 0)]),
                    ),
                  ),
                ),
              ),
              Positioned(
                right: 0,
                top: 0,
                bottom: 0,
                width: 70,
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                          colors: [bg.withValues(alpha: 0), bg]),
                    ),
                  ),
                ),
              ),
              // glowing frame in the middle
              Center(
                child: IgnorePointer(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 400),
                    width: _w * 1.22 + 10,
                    height: _h * 1.22 + 10,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(
                        color: link.withValues(alpha: _landed ? 1 : 0.5),
                        width: _landed ? 3 : 2,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: link.withValues(alpha: _landed ? 0.6 : 0.18),
                          blurRadius: _landed ? 36 : 12,
                          spreadRadius: _landed ? 2 : 0,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              if (_loading)
                Positioned.fill(
                  child: Container(
                    color: bg.withValues(alpha: _reel.isEmpty ? 0 : 0.75),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const CircularProgressIndicator(),
                        const SizedBox(height: 14),
                        Text('Loading the reel...',
                            style: TextStyle(
                                color: cs.onSurface.withValues(alpha: 0.7))),
                      ],
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _result(ColorScheme cs) {
    final m = _winner;
    final year = (m.releaseDate != null && m.releaseDate!.length >= 4)
        ? m.releaseDate!.substring(0, 4)
        : null;
    return TweenAnimationBuilder<double>(
      key: ValueKey(m.id),
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 550),
      builder: (context, v, child) => Opacity(
        opacity: v,
        child: Transform.translate(offset: Offset(0, 18 * (1 - v)), child: child),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          children: [
            Text("TONIGHT'S PICK",
                style: TextStyle(
                    fontSize: 12,
                    letterSpacing: 2.5,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.link(context))),
            const SizedBox(height: 8),
            Text(m.title,
                textAlign: TextAlign.center,
                style: AppTheme.serif(30, cs.onSurface).copyWith(height: 1.1)),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.star, color: Color(0xFFF5A623), size: 18),
                const SizedBox(width: 4),
                Text('${m.rating.toStringAsFixed(1)}/10',
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                if (year != null) ...[
                  const SizedBox(width: 12),
                  Text(year,
                      style: TextStyle(
                          color: cs.onSurface.withValues(alpha: 0.65))),
                ],
              ],
            ),
            const SizedBox(height: 12),
            Text(m.overview,
                maxLines: 3,
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    height: 1.4, color: cs.onSurface.withValues(alpha: 0.75))),
            const SizedBox(height: 22),
            PrimaryButton(
                label: 'See details & trailer',
                onTap: () => openMovie(context, m)),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(
                child: OutlinedButton.icon(
                  style: _outlined(cs),
                                    onPressed: () => openBooking(context, m),
                  icon: const Icon(Icons.confirmation_number_outlined, size: 18),
                  label: const Text('Book'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  style: _outlined(cs),
                  onPressed: _start,
                  icon: const Icon(Icons.casino_outlined, size: 18),
                  label: const Text('Spin again'),
                ),
              ),
            ]),
          ],
        ),
      ),
    );
  }

  ButtonStyle _outlined(ColorScheme cs) => OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(50),
        shape: const StadiumBorder(),
        foregroundColor: cs.onSurface,
        side: BorderSide(color: cs.onSurface.withValues(alpha: 0.25)),
      );
}