import 'package:flutter/material.dart' hide Text;
import 'package:cinora/widgets/cinora_text.dart';
import '../models/movie.dart';
import '../services/game_stats.dart';
import '../services/tmdb_service.dart';
import '../services/user_data.dart';
import '../theme.dart';
import '../widgets/auth_widgets.dart';
import '../widgets/booking_widgets.dart';
import '../widgets/movie_widgets.dart';

const _gold = Color(0xFFFFC542);

class DuelScreen extends StatefulWidget {
  const DuelScreen({super.key});

  @override
  State<DuelScreen> createState() => _DuelScreenState();
}

class _DuelScreenState extends State<DuelScreen> {
  List<Movie> _all = [];
  List<Movie> _current = [];
  final List<Movie> _winners = [];
  final Map<int, int> _wins = {};
  int _pair = 0;
  int? _picked;
  bool _loading = true;
  bool _error = false;
  bool _done = false;
  List<Movie> _ranking = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = false;
      _done = false;
    });
    try {
      final pool = await TmdbService.pool();
      final list = pool.where((m) => m.posterPath != null).take(16).toList();
      if (list.length < 16) throw Exception('few');
      if (!mounted) return;
      await Future.wait([
        for (final m in list)
          precacheImage(NetworkImage(m.poster!), context).catchError((_) {})
      ]).timeout(const Duration(seconds: 10), onTimeout: () => <void>[]);
      if (!mounted) return;
      setState(() {
        _all = list;
        _current = List.of(list);
        _winners.clear();
        _wins.clear();
        _pair = 0;
        _picked = null;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = true;
      });
    }
  }

  Future<void> _pick(int side) async {
    if (_picked != null) return;
    setState(() => _picked = side);
    final w = _current[_pair * 2 + side];
    final l = _current[_pair * 2 + (1 - side)];
    _wins[w.id] = (_wins[w.id] ?? 0) + 1;
    _wins[l.id] = _wins[l.id] ?? 0;
    _winners.add(w);
    await Future.delayed(const Duration(milliseconds: 600));
    if (!mounted) return;
    if ((_pair + 1) * 2 >= _current.length) {
      if (_winners.length == 1) {
        _finish();
        return;
      }
      setState(() {
        _current = List.of(_winners);
        _winners.clear();
        _pair = 0;
        _picked = null;
      });
    } else {
      setState(() {
        _pair++;
        _picked = null;
      });
    }
  }

  Future<void> _finish() async {
    final r = [..._all]..sort((a, b) {
        final c = (_wins[b.id] ?? 0).compareTo(_wins[a.id] ?? 0);
        return c != 0 ? c : b.rating.compareTo(a.rating);
      });
    await GameStats.instance.recordDuel();
    if (!mounted) return;
    setState(() {
      _ranking = r;
      _done = true;
    });
  }

  Future<void> _addAll() async {
    var n = 0;
    for (final m in _ranking.take(10)) {
      if (!UserData.instance.inWatchlist(m.id)) {
        await UserData.instance.toggleWatchlist(m);
        n++;
      }
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Added $n movie${n == 1 ? '' : 's'} to your watchlist')));
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: flowAppBar(context, 'This or That'),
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
              : _done
                  ? _result(cs)
                  : _duel(cs),
    );
  }

  Widget _duel(ColorScheme cs) {
    final a = _current[_pair * 2];
    final b = _current[_pair * 2 + 1];
    final n = _current.length;
    final label = n == 16
        ? 'Round of 16'
        : n == 8
            ? 'Quarter-finals'
            : n == 4
                ? 'Semi-finals'
                : 'Final';
    return Column(
      children: [
        Text(label, style: AppTheme.serif(24, cs.onSurface)),
        Text('Duel ${_pair + 1} of ${n ~/ 2}',
            style: TextStyle(color: cs.onSurface.withValues(alpha: 0.65))),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Row(children: [
                  Expanded(child: _card(a, 0, cs)),
                  const SizedBox(width: 12),
                  Expanded(child: _card(b, 1, cs)),
                ]),
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    color: cs.primary,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 3),
                  ),
                  alignment: Alignment.center,
                  child: const Text('VS',
                      style: TextStyle(
                          color: Colors.white, fontWeight: FontWeight.w900)),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _card(Movie m, int side, ColorScheme cs) {
    final chosen = _picked == side;
    final other = _picked != null && !chosen;
    return GestureDetector(
      onTap: () => _pick(side),
      child: AnimatedScale(
        scale: chosen ? 1.05 : (other ? 0.92 : 1),
        duration: const Duration(milliseconds: 250),
        child: AnimatedOpacity(
          opacity: other ? 0.35 : 1,
          duration: const Duration(milliseconds: 250),
          child: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: cs.surface,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                  color: chosen ? _gold : cs.onSurface.withValues(alpha: 0.08),
                  width: chosen ? 3 : 1),
              boxShadow: chosen
                  ? [BoxShadow(color: _gold.withValues(alpha: 0.5), blurRadius: 18)]
                  : null,
            ),
            child: Column(
              children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: SizedBox.expand(child: NetImage(m.poster)),
                  ),
                ),
                const SizedBox(height: 8),
                Text(m.title,
                    maxLines: 2,
                    textAlign: TextAlign.center,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w700)),
                const SizedBox(height: 2),
                Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  const Icon(Icons.star, color: Color(0xFFF5A623), size: 14),
                  const SizedBox(width: 3),
                  Text(m.rating.toStringAsFixed(1),
                      style: const TextStyle(fontSize: 12)),
                ]),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _result(ColorScheme cs) {
    final top = _ranking.take(10).toList();
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
      children: [
        Center(child: Text('👑', style: const TextStyle(fontSize: 54))),
        Center(
          child: Text('Your Personal Top 10',
              style: AppTheme.serif(26, cs.onSurface)),
        ),
        const SizedBox(height: 16),
        for (int i = 0; i < top.length; i++)
          GestureDetector(
            onTap: () => openMovie(context, top[i]),
            child: Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: cs.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                    color: i == 0 ? _gold : cs.onSurface.withValues(alpha: 0.08),
                    width: i == 0 ? 2 : 1),
              ),
              child: Row(children: [
                SizedBox(
                  width: 34,
                  child: Text('${i + 1}',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          color: i == 0 ? _gold : AppTheme.link(context))),
                ),
                const SizedBox(width: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: SizedBox(
                      width: 46, height: 69, child: NetImage(top[i].poster)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(top[i].title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                ),
                const Icon(Icons.star, color: Color(0xFFF5A623), size: 16),
                const SizedBox(width: 3),
                Text(top[i].rating.toStringAsFixed(1)),
              ]),
            ),
          ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: _addAll,
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(50),
            shape: const StadiumBorder(),
            foregroundColor: cs.onSurface,
            side: BorderSide(color: cs.onSurface.withValues(alpha: 0.25)),
          ),
          icon: const Icon(Icons.bookmark_add_outlined),
          label: const Text('Add all to my watchlist'),
        ),
        const SizedBox(height: 12),
        PrimaryButton(label: 'Play again', onTap: _load),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Back to games'),
        ),
      ],
    );
  }
}