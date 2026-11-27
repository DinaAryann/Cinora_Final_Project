import 'package:flutter/material.dart' hide Text;
import 'package:cinora/widgets/cinora_text.dart';
import '../models/movie.dart';
import '../services/tmdb_service.dart';
import '../services/user_data.dart';
import '../theme.dart';
import '../widgets/booking_widgets.dart';
import '../widgets/movie_widgets.dart';

class SwipeScreen extends StatefulWidget {
  const SwipeScreen({super.key});

  @override
  State<SwipeScreen> createState() => _SwipeScreenState();
}

class _SwipeScreenState extends State<SwipeScreen>
    with SingleTickerProviderStateMixin {
  static const _green = Color(0xFF2ECC71);
  static const _red = Color(0xFFE23B52);

  List<Movie> _deck = [];
  bool _loading = true;
  bool _error = false;
  int _i = 0;
  int _liked = 0;
  double _dx = 0;
  double _from = 0;
  double _to = 0;
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 260));

  @override
  void initState() {
    super.initState();
    _c.addListener(() {
      setState(() =>
          _dx = _from + (_to - _from) * Curves.easeOut.transform(_c.value));
    });
    _loadDeck();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Future<void> _loadDeck() async {
    setState(() {
      _loading = true;
      _error = false;
    });
    try {
      final pool = await TmdbService.pool();
      final ud = UserData.instance;
      final deck = pool
          .where((m) => !ud.inWatchlist(m.id) && !ud.reviews.containsKey(m.id))
          .toList();
      if (!mounted) return;
      setState(() {
        _deck = deck;
        _i = 0;
        _dx = 0;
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

  void _fling(bool like) {
    if (_c.isAnimating || _i >= _deck.length) return;
    _from = _dx;
    _to = like ? 600 : -600;
    _c.forward(from: 0).whenComplete(() {
      if (!mounted) return;
      final m = _deck[_i];
      if (like && !UserData.instance.inWatchlist(m.id)) {
        UserData.instance.toggleWatchlist(m);
        _liked++;
      }
      setState(() {
        _i++;
        _dx = 0;
      });
    });
  }

  void _snapBack() {
    _from = _dx;
    _to = 0;
    _c.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: flowAppBar(context, 'Swipe to Decide'),
      body: _body(cs),
    );
  }

  Widget _body(ColorScheme cs) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error) {
      return Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text('Could not load movies. Check your internet.'),
          const SizedBox(height: 12),
          ElevatedButton(onPressed: _loadDeck, child: const Text('Retry')),
        ]),
      );
    }
    if (_i >= _deck.length) return _done(cs);

    return Column(
      children: [
        Text('${_deck.length - _i} left • $_liked added to watchlist',
            style: TextStyle(
                fontSize: 13, color: cs.onSurface.withValues(alpha: 0.65))),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 12),
            child: Stack(
              children: [
                for (var k = 2; k >= 1; k--)
                  if (_i + k < _deck.length)
                    Positioned.fill(
                      child: Transform.translate(
                        offset: Offset(0, 14.0 * k),
                        child: Transform.scale(
                          scale: 1 - 0.05 * k,
                          child: _SwipeCard(_deck[_i + k], 0),
                        ),
                      ),
                    ),
                Positioned.fill(
                  child: GestureDetector(
                    onTap: () => openMovie(context, _deck[_i]),
                    onPanUpdate: (d) {
                      if (_c.isAnimating) return;
                      setState(() => _dx += d.delta.dx);
                    },
                    onPanEnd: (_) {
                      if (_c.isAnimating) return;
                      if (_dx > 110) {
                        _fling(true);
                      } else if (_dx < -110) {
                        _fling(false);
                      } else {
                        _snapBack();
                      }
                    },
                    child: Transform.translate(
                      offset: Offset(_dx, 0),
                      child: Transform.rotate(
                        angle: _dx / 900,
                        child: _SwipeCard(_deck[_i], _dx),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(bottom: 24),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _round(Icons.close, _red, () => _fling(false), 62),
              const SizedBox(width: 22),
              _round(Icons.info_outline, cs.onSurface,
                  () => openMovie(context, _deck[_i]), 50),
              const SizedBox(width: 22),
              _round(Icons.favorite, _green, () => _fling(true), 62),
            ],
          ),
        ),
      ],
    );
  }

  Widget _done(ColorScheme cs) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('🎬', style: TextStyle(fontSize: 64)),
            const SizedBox(height: 12),
            Text("That's the whole deck!",
                style: AppTheme.serif(26, cs.onSurface)),
            const SizedBox(height: 6),
            Text('You added $_liked movie${_liked == 1 ? '' : 's'} to your watchlist.',
                textAlign: TextAlign.center),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: _loadDeck,
              icon: const Icon(Icons.shuffle),
              label: const Text('Shuffle a new deck'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _round(IconData i, Color c, VoidCallback onTap, double size) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Theme.of(context).colorScheme.surface,
          border: Border.all(color: c.withValues(alpha: 0.6), width: 2),
        ),
        child: Icon(i, color: c, size: size * 0.46),
      ),
    );
  }
}

class _SwipeCard extends StatelessWidget {
  final Movie movie;
  final double dx;
  const _SwipeCard(this.movie, this.dx);

  Widget _stamp(String text, Color color, double opacity) => Opacity(
        opacity: opacity,
        child: Transform.rotate(
          angle: -0.2,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              border: Border.all(color: color, width: 3),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(text,
                style: TextStyle(
                    color: color,
                    fontSize: 24,
                    letterSpacing: 2,
                    fontWeight: FontWeight.w900)),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(28),
      child: Stack(
        fit: StackFit.expand,
        children: [
          NetImage(movie.posterLarge),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Colors.transparent, Colors.black.withValues(alpha: 0.88)],
                stops: const [0.5, 1],
              ),
            ),
          ),
          Positioned(
            left: 20,
            right: 20,
            bottom: 20,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(movie.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.serif(30, Colors.white)),
                const SizedBox(height: 4),
                Row(children: [
                  const Icon(Icons.star, color: Color(0xFFF5A623), size: 16),
                  const SizedBox(width: 4),
                  Text(movie.rating.toStringAsFixed(1),
                      style: const TextStyle(color: Colors.white)),
                  if (movie.releaseDate != null &&
                      movie.releaseDate!.length >= 4) ...[
                    const SizedBox(width: 12),
                    Text(movie.releaseDate!.substring(0, 4),
                        style: const TextStyle(color: Colors.white70)),
                  ],
                ]),
                const SizedBox(height: 8),
                Text(movie.overview,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: Colors.white70, fontSize: 13, height: 1.4)),
              ],
            ),
          ),
          if (dx > 15)
            Positioned(
              top: 28,
              left: 24,
              child: _stamp('WATCHLIST', const Color(0xFF2ECC71),
                  (dx / 100).clamp(0.0, 1.0).toDouble()),
            ),
          if (dx < -15)
            Positioned(
              top: 28,
              right: 24,
              child: _stamp('SKIP', const Color(0xFFE23B52),
                  (-dx / 100).clamp(0.0, 1.0).toDouble()),
            ),
        ],
      ),
    );
  }
}