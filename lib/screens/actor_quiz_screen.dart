import 'dart:math';
import 'package:flutter/material.dart' hide Text;
import 'package:cinora/widgets/cinora_text.dart';
import '../models/movie.dart';
import '../services/game_stats.dart';
import '../services/tmdb_service.dart';
import '../theme.dart';
import '../widgets/auth_widgets.dart';
import '../widgets/booking_widgets.dart';
import '../widgets/game_widgets.dart';
import '../widgets/movie_widgets.dart';

const _gold = Color(0xFFFFC542);

class _ActorQ {
  final String actor;
  final String photo;
  final List<Movie> options;
  final int correct;
  _ActorQ(this.actor, this.photo, this.options, this.correct);
}

class ActorQuizScreen extends StatefulWidget {
  const ActorQuizScreen({super.key});

  @override
  State<ActorQuizScreen> createState() => _ActorQuizScreenState();
}

class _ActorQuizScreenState extends State<ActorQuizScreen> {
  static const rounds = 10;
  final _rnd = Random();
  List<Movie> _pool = [];
  int _ci = 0;
  Future<_ActorQ?>? _upcoming;
  _ActorQ? _q;
  int _i = 0;
  int _score = 0;
  int _correct = 0;
  int _combo = 0;
  int _bestCombo = 0;
  int _lastPts = 0;
  int? _picked;
  bool _loading = true;
  bool _error = false;
  bool _finished = false;
  int _gen = 0;

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void dispose() {
    _gen++;
    super.dispose();
  }

  Future<void> _start() async {
    setState(() {
      _loading = true;
      _error = false;
      _finished = false;
      _i = 0;
      _score = 0;
      _correct = 0;
      _combo = 0;
      _bestCombo = 0;
      _picked = null;
    });
    try {
      if (_pool.isEmpty) _pool = await TmdbService.pool();
      if (_pool.length < 8) throw Exception('few');
      _pool.shuffle(_rnd);
      _ci = 0;
      _upcoming = _make();
      await _show();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = true;
      });
    }
  }

  Future<_ActorQ?> _make() async {
    var tries = 0;
    while (_ci < _pool.length && tries < 14) {
      final m = _pool[_ci++];
      tries++;
      try {
        final cast = await TmdbService.castWithPhotos(m.id);
        if (cast.isEmpty) continue;
        final a = cast[_rnd.nextInt(cast.length < 3 ? cast.length : 3)];
        final credits = await TmdbService.personMovieIds(a['id'] as int);
        final cands = _pool
            .where((p) => p.id != m.id && !credits.contains(p.id))
            .toList()
          ..shuffle(_rnd);
        if (cands.length < 3) continue;
        final opts = [m, ...cands.take(3)]..shuffle(_rnd);
        final photo = a['photo'] as String;
        if (mounted) {
          try {
            await precacheImage(NetworkImage(photo), context)
                .timeout(const Duration(seconds: 6));
          } catch (_) {}
        }
        return _ActorQ(a['name'] as String, photo, opts, opts.indexOf(m));
      } catch (_) {
        continue;
      }
    }
    return null;
  }

  Future<void> _show() async {
    final gen = ++_gen;
    setState(() {
      _loading = true;
      _picked = null;
    });
    final q = await _upcoming;
    if (!mounted || gen != _gen) return;
    if (q == null) {
      setState(() {
        _loading = false;
        _error = true;
      });
      return;
    }
    _q = q;
    setState(() {
      _loading = false;
    });
    _upcoming = (_i + 1 < rounds) ? _make() : null;
  }

  void _answer(int k) {
    if (_picked != null) return;
    final ok = k == _q!.correct;
    var pts = 0;
    if (ok) {
      pts = 100 + 25 * _combo;
      _score += pts;
      _correct++;
      _combo++;
      if (_combo > _bestCombo) _bestCombo = _combo;
    } else {
      _combo = 0;
    }
    setState(() {
      _picked = k;
      _lastPts = pts;
    });
  }

  Future<void> _next() async {
    if (_i + 1 >= rounds) {
      await GameStats.instance.recordActor(_score);
      if (!mounted) return;
      setState(() {
        _finished = true;
      });
      return;
    }
    setState(() {
      _i++;
    });
    _show();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: flowAppBar(context, "Who's That Actor?"),
      body: _error
          ? Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                const Text('Could not load movies. Check your internet.'),
                const SizedBox(height: 12),
                ElevatedButton(onPressed: _start, child: const Text('Try again')),
              ]),
            )
          : _finished
              ? GameResult(
                  emoji: '🎭',
                  title: ratingTitle(_score, legend: 1200, buff: 700, rookie: 300),
                  score: _score,
                  lines: [
                    'Correct answers: $_correct/$rounds',
                    'Best: ${GameStats.instance.bestActor}',
                  ],
                  onAgain: _start,
                )
              : (_loading || _q == null)
                  ? const Center(child: CircularProgressIndicator())
                  : _quiz(cs),
    );
  }

  Widget _quiz(ColorScheme cs) {
    final q = _q!;
    final answered = _picked != null;
    final ok = answered && _picked == q.correct;
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 4, 24, 28),
      children: [
        Row(children: [
          Text('Round ${_i + 1}/$rounds',
              style: const TextStyle(fontWeight: FontWeight.w700)),
          const Spacer(),
          if (_combo >= 2)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Text('🔥 x$_combo combo',
                  style: const TextStyle(fontWeight: FontWeight.w800)),
            ),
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
        const SizedBox(height: 16),
        Center(
          child: Container(
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                  colors: [_gold, Color(0xFFB5179E)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight),
              boxShadow: [
                BoxShadow(color: _gold.withValues(alpha: 0.35), blurRadius: 26)
              ],
            ),
            child: ClipOval(
              child: SizedBox(
                  width: 200, height: 200, child: NetImage(q.photo)),
            ),
          ),
        ),
        const SizedBox(height: 14),
        Center(
          child: answered
              ? Text('It is ${q.actor}',
                  textAlign: TextAlign.center,
                  style: AppTheme.serif(24, cs.onSurface))
              : Text('Which movie is this actor in?',
                  textAlign: TextAlign.center,
                  style: AppTheme.serif(22, cs.onSurface)),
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
        if (answered) ...[
          const SizedBox(height: 4),
          Text(ok ? 'Correct! +$_lastPts' : 'Not quite',
              style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: ok ? gameGreen : gameRed)),
          const SizedBox(height: 14),
          PrimaryButton(
              label: _i + 1 >= rounds ? 'See results' : 'Next', onTap: _next),
        ],
      ],
    );
  }
}