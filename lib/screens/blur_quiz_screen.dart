import 'dart:math';
import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart' hide Text;
import 'package:cinora/widgets/cinora_text.dart';
import 'package:flutter/services.dart';
import '../models/movie.dart';
import '../services/app_settings.dart';
import '../services/game_stats.dart';
import '../services/tmdb_service.dart';
import '../widgets/auth_widgets.dart';
import '../widgets/booking_widgets.dart';
import '../widgets/game_widgets.dart';
import '../widgets/movie_widgets.dart';

class _Q {
  final Movie movie;
  final List<Movie> options;
  final int correct;
  _Q(this.movie, this.options, this.correct);
}

class BlurQuizScreen extends StatefulWidget {
  final bool daily;
  const BlurQuizScreen({super.key, this.daily = false});

  @override
  State<BlurQuizScreen> createState() => _BlurQuizScreenState();
}

class _BlurQuizScreenState extends State<BlurQuizScreen>
    with SingleTickerProviderStateMixin {
  static const rounds = 10;
  static const seconds = 15;

  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(seconds: seconds));

  List<_Q> _qs = [];
  bool _loading = true;
  bool _imgLoading = false;
  bool _error = false;
  bool _finished = false;
  int _i = 0;
  int _score = 0;
  int _correct = 0;
  int _lastPts = 0;
  int? _picked;
  int _gen = 0;

  bool get _answered => _picked != null;

  @override
  void initState() {
    super.initState();
    _c.addStatusListener((s) {
      if (s == AnimationStatus.completed && !_answered && mounted) _answer(-1);
    });
    _load();
  }

  @override
  void dispose() {
    _gen++;
    _c.dispose();
    super.dispose();
  }

  int _seed() {
    final n = DateTime.now();
    return n.year * 10000 + n.month * 100 + n.day;
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = false;
      _finished = false;
      _i = 0;
      _score = 0;
      _correct = 0;
      _picked = null;
    });
    try {
      final pool = await TmdbService.pool();
      final list = pool.where((m) => m.posterPath != null).toList();
      if (list.length < rounds + 4) throw Exception('few');
      final rnd = widget.daily ? Random(_seed()) : Random();
      if (widget.daily) list.sort((a, b) => a.id.compareTo(b.id));
      list.shuffle(rnd);
      final qs = <_Q>[];
      for (var k = 0; k < rounds; k++) {
        final m = list[k];
        final others = list.skip(rounds).toList()..shuffle(rnd);
        final opts = [m, ...others.take(3)]..shuffle(rnd);
        qs.add(_Q(m, opts, opts.indexOf(m)));
      }
      if (!mounted) return;
      _qs = qs;
      await _startRound();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = true;
      });
    }
  }

  Future<void> _startRound() async {
    final gen = ++_gen;
    setState(() {
      _imgLoading = true;
      _picked = null;
    });
    _c.reset();
    final u = _qs[_i].movie.poster;
    if (u != null && mounted) {
      try {
        await precacheImage(NetworkImage(u), context)
            .timeout(const Duration(seconds: 8));
      } catch (_) {}
    }
    if (!mounted || gen != _gen) return;
    setState(() {
      _loading = false;
      _imgLoading = false;
    });
    _c.forward(from: 0);
  }

  void _answer(int idx) {
    if (_answered) return;
    _c.stop();
    final q = _qs[_i];
    final ok = idx == q.correct;
    var pts = 0;
    if (ok) {
      pts = (20 + 80 * (1 - _c.value)).round();
      _score += pts;
      _correct++;
    } else if (AppSettings.instance.haptics) {
      HapticFeedback.mediumImpact();
    }
    setState(() {
      _picked = idx;
      _lastPts = pts;
    });
    final gen = _gen;
    Future.delayed(const Duration(milliseconds: 2600), () {
      if (mounted && gen == _gen && _picked != null) _next();
    });
  }

  void _next() {
    if (_i + 1 >= _qs.length) {
      _finish();
      return;
    }
    setState(() {
      _i++;
    });
    _startRound();
  }

  Future<void> _finish() async {
    _gen++;
    await GameStats.instance.recordBlur(_score);
    if (widget.daily) await GameStats.instance.completeDaily();
    if (!mounted) return;
    setState(() {
      _finished = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: flowAppBar(
          context, widget.daily ? 'Daily Challenge' : 'Blurred Poster Quiz'),
      body: _error
          ? Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                const Text('Could not load movies. Check your internet.'),
                const SizedBox(height: 12),
                ElevatedButton(onPressed: _load, child: const Text('Try again')),
              ]),
            )
          : _loading
              ? const Center(child: CircularProgressIndicator())
              : _finished
                  ? GameResult(
                      emoji: '🖼️',
                      title: ratingTitle(_score),
                      score: _score,
                      lines: [
                        'Correct answers: $_correct/$rounds',
                        'Best: ${GameStats.instance.bestBlur}',
                        if (widget.daily)
                          'Daily streak: ${GameStats.instance.activeStreak} days',
                      ],
                      onAgain: widget.daily
                          ? () => Navigator.pushReplacement(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => const BlurQuizScreen()))
                          : _load,
                    )
                  : _quiz(cs),
    );
  }

  Widget _quiz(ColorScheme cs) {
    final q = _qs[_i];
    final answered = _answered;
    final ok = answered && _picked == q.correct;
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 4, 24, 28),
      children: [
        Row(children: [
          Text('Round ${_i + 1}/$rounds',
              style: const TextStyle(fontWeight: FontWeight.w700)),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              color: cs.primary.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text('⭐ $_score',
                style: const TextStyle(fontWeight: FontWeight.w800)),
          ),
        ]),
        const SizedBox(height: 14),
        Center(
          child: Container(
            width: 230,
            height: 345,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                    color: cs.primary.withValues(alpha: 0.35), blurRadius: 30)
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  AnimatedBuilder(
                    animation: _c,
                    builder: (_, __) {
                      final s = answered
                          ? 0.0
                          : (26 * (1 - _c.value)).clamp(0.0, 26.0).toDouble();
                      return ImageFiltered(
                        imageFilter: ImageFilter.blur(sigmaX: s, sigmaY: s),
                        child: NetImage(q.movie.poster),
                      );
                    },
                  ),
                  if (_imgLoading)
                    const Center(child: CircularProgressIndicator()),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        AnimatedBuilder(
          animation: _c,
          builder: (_, __) {
            final left = 1 - _c.value;
            return ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: left,
                minHeight: 8,
                backgroundColor: cs.onSurface.withValues(alpha: 0.1),
                color: left < 0.3 ? gameRed : cs.primary,
              ),
            );
          },
        ),
        const SizedBox(height: 16),
        for (int k = 0; k < q.options.length; k++)
          GameOption(
            text: q.options[k].title,
            answered: answered,
            isCorrect: k == q.correct,
            isPicked: _picked == k,
            onTap: () => _answer(k),
          ),
        if (!answered)
          Center(
            child: Text('Tap the right title before it sharpens!',
                style: TextStyle(
                    fontSize: 12, color: cs.onSurface.withValues(alpha: 0.55))),
          )
        else ...[
          const SizedBox(height: 6),
          Text(
              ok
                  ? 'Correct! +$_lastPts'
                  : (_picked == -1 ? "Time's up!" : 'Not quite'),
              style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: ok ? gameGreen : gameRed)),
          if (!ok)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text('It was ${q.movie.title}'),
            ),
          const SizedBox(height: 14),
          PrimaryButton(
              label: _i + 1 >= _qs.length ? 'See results' : 'Next',
              onTap: _next),
        ],
      ],
    );
  }
}