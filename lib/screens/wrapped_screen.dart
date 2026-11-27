import 'package:flutter/material.dart' hide Text;
import 'package:cinora/widgets/cinora_text.dart';
import 'package:flutter/services.dart';
import '../models/booking_models.dart';
import '../models/movie.dart';
import '../services/db_service.dart';
import '../services/user_data.dart';
import '../services/user_session.dart';
import '../theme.dart';
import '../widgets/movie_widgets.dart';

const kGenreNames = {
  28: 'Action', 12: 'Adventure', 16: 'Animation', 35: 'Comedy', 80: 'Crime',
  99: 'Documentary', 18: 'Drama', 10751: 'Family', 14: 'Fantasy',
  36: 'History', 27: 'Horror', 10402: 'Music', 9648: 'Mystery',
  10749: 'Romance', 878: 'Sci-Fi', 10770: 'TV Movie', 53: 'Thriller',
  10752: 'War', 37: 'Western',
};

const _personas = {
  28: 'Adrenaline Chaser', 12: 'Explorer', 16: 'Big Kid', 35: 'Laugh Collector',
  80: 'Detective', 99: 'Truth Seeker', 18: 'Deep Feeler',
  10751: 'Cozy Crew Captain', 14: 'Dreamer', 36: 'Time Traveler',
  27: 'Fearless Survivor', 10402: 'Rhythm Soul', 9648: 'Puzzle Solver',
  10749: 'Hopeless Romantic', 878: 'Space Dreamer',
  53: 'Edge-of-Seat Addict', 10752: 'Brave Heart', 37: 'Lone Rider',
};

class WrappedData {
  final int year;
  final int bookings;
  final int tickets;
  final double spent;
  final double snackSpend;
  final int snackItems;
  final int points;
  final String? topGenre;
  final int topGenrePct;
  final String? favCinema;
  final int favCinemaCount;
  final String timeStyle;
  final int reviewCount;
  final double avgStars;
  final Movie? best;
  final String persona;

  WrappedData({
    required this.year,
    required this.bookings,
    required this.tickets,
    required this.spent,
    required this.snackSpend,
    required this.snackItems,
    required this.points,
    required this.topGenre,
    required this.topGenrePct,
    required this.favCinema,
    required this.favCinemaCount,
    required this.timeStyle,
    required this.reviewCount,
    required this.avgStars,
    required this.best,
    required this.persona,
  });

  bool get isEmpty => bookings == 0 && reviewCount == 0;

  static Future<WrappedData> load() async {
    final now = DateTime.now();
    final all = await DbService.instance.bookings();
    final bk = all.where((b) => b.createdAt.year == now.year).toList();

    final tickets = bk.fold<int>(0, (a, b) => a + b.seats.length);
    final spent = bk.fold<double>(0, (a, b) => a + b.total);
    final snackSpend = bk.fold<double>(0, (a, b) => a + b.snacksTotal);
    final snackItems = bk.fold<int>(
        0, (a, b) => a + b.snacks.fold<int>(0, (x, s) => x + s.qty));
    final points = bk.fold<int>(0, (a, b) => a + b.pointsEarned);

    // genres: booked movies count most, then reviews, then watchlist
    final score = <int, int>{};
    void add(Iterable<int> ids, int w) {
      for (final g in ids) {
        score[g] = (score[g] ?? 0) + w;
      }
    }

    for (final b in bk) {
      add(b.genreIds, 3);
    }
    final reviews = UserData.instance.reviews.values.toList();
    for (final r in reviews) {
      add(r.movie.genreIds, 2);
    }
    for (final m in UserData.instance.watchlist) {
      add(m.genreIds, 1);
    }
    int? topId;
    var topScore = 0;
    score.forEach((id, s) {
      if (s > topScore) {
        topScore = s;
        topId = id;
      }
    });
    final totalScore = score.values.fold<int>(0, (a, b) => a + b);
    final pct = totalScore == 0 ? 0 : (topScore * 100 / totalScore).round();

    // favourite cinema
    final byCinema = <String, int>{};
    for (final b in bk) {
      byCinema[b.cinemaName] = (byCinema[b.cinemaName] ?? 0) + 1;
    }
    String? fav;
    var favCount = 0;
    byCinema.forEach((k, v) {
      if (v > favCount) {
        favCount = v;
        fav = k;
      }
    });

    // time of day
    var night = 0, matinee = 0, prime = 0;
    for (final b in bk) {
      final h = b.start.hour;
      if (h >= 21) {
        night++;
      } else if (h < 17) {
        matinee++;
      } else {
        prime++;
      }
    }
    final mx = [night, matinee, prime].reduce((a, b) => a > b ? a : b);
    final style = mx == 0
        ? 'Prime-Time'
        : night == mx
            ? 'Midnight'
            : matinee == mx
                ? 'Matinee'
                : 'Prime-Time';

    final avg = reviews.isEmpty
        ? 0.0
        : reviews.fold<int>(0, (a, r) => a + r.stars) / reviews.length;
    final best = reviews.isEmpty
        ? null
        : reviews.reduce((a, b) => b.stars > a.stars ? b : a).movie;

    final noun = topId == null ? 'Movie Lover' : (_personas[topId] ?? 'Movie Lover');

    return WrappedData(
      year: now.year,
      bookings: bk.length,
      tickets: tickets,
      spent: spent,
      snackSpend: snackSpend,
      snackItems: snackItems,
      points: points,
      topGenre: topId == null ? null : kGenreNames[topId],
      topGenrePct: pct,
      favCinema: fav,
      favCinemaCount: favCount,
      timeStyle: style,
      reviewCount: reviews.length,
      avgStars: avg,
      best: best,
      persona: 'The $style $noun',
    );
  }
}

class WrappedBanner extends StatelessWidget {
  const WrappedBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.push(
          context, MaterialPageRoute(builder: (_) => const WrappedScreen())),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          gradient: const LinearGradient(
            colors: [Color(0xFF5C1018), Color(0xFF6A1B9A)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Row(children: [
          const Text('✨', style: TextStyle(fontSize: 32)),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Your ${DateTime.now().year} Wrapped',
                    style: AppTheme.serif(20, Colors.white)),
                const Text('See your year in cinema',
                    style: TextStyle(color: Colors.white70, fontSize: 12)),
              ],
            ),
          ),
          const Icon(Icons.arrow_forward_ios, color: Colors.white70, size: 16),
        ]),
      ),
    );
  }
}

class WrappedScreen extends StatefulWidget {
  const WrappedScreen({super.key});

  @override
  State<WrappedScreen> createState() => _WrappedScreenState();
}

class _WrappedScreenState extends State<WrappedScreen> {
  late final Future<WrappedData> _future = WrappedData.load();
  final _pc = PageController();
  int _page = 0;

  @override
  void dispose() {
    _pc.dispose();
    super.dispose();
  }

  void _go(int delta, int count) {
    final next = (_page + delta).clamp(0, count - 1);
    _pc.animateToPage(next,
        duration: const Duration(milliseconds: 350), curve: Curves.easeOut);
  }

  String _shareText(WrappedData d) =>
      'My ${d.year} Cinora Wrapped 🎬\n'
      '${d.persona}\n'
      '🎟️ ${d.tickets} tickets • 💸 ${money(d.spent)} • '
      '⭐ ${d.reviewCount} reviews\n'
      '${d.topGenre != null ? 'Top genre: ${d.topGenre}\n' : ''}'
      'Movies. More than movies. #Cinora';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: FutureBuilder<WrappedData>(
        future: _future,
        builder: (context, snap) {
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final d = snap.data!;
          if (d.isEmpty) return _empty();
          final slides = _slides(d);
          final top = MediaQuery.of(context).padding.top;
          return Stack(
            fit: StackFit.expand,
            children: [
              PageView.builder(
                controller: _pc,
                itemCount: slides.length,
                onPageChanged: (i) => setState(() => _page = i),
                itemBuilder: (_, i) => slides[i],
              ),
              // tap zones: left third = back, rest = next
              Positioned.fill(
                child: Row(children: [
                  Expanded(
                    flex: 1,
                    child: GestureDetector(
                        behavior: HitTestBehavior.translucent,
                        onTap: () => _go(-1, slides.length)),
                  ),
                  Expanded(
                    flex: 2,
                    child: GestureDetector(
                        behavior: HitTestBehavior.translucent,
                        onTap: () => _go(1, slides.length)),
                  ),
                ]),
              ),
              Positioned(
                top: top + 10,
                left: 16,
                right: 60,
                child: Row(children: [
                  for (int i = 0; i < slides.length; i++)
                    Expanded(
                      child: Container(
                        height: 3,
                        margin: const EdgeInsets.symmetric(horizontal: 2),
                        decoration: BoxDecoration(
                          color: i <= _page ? Colors.white : Colors.white30,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                ]),
              ),
              Positioned(
                top: top - 2,
                right: 6,
                child: IconButton(
                  icon: const Icon(Icons.close, color: Colors.white),
                  onPressed: () => Navigator.pop(context),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _empty() => Scaffold(
        backgroundColor: const Color(0xFF1A0508),
        appBar: AppBar(
            backgroundColor: Colors.transparent,
            foregroundColor: Colors.white),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('🎬', style: TextStyle(fontSize: 64)),
                SizedBox(height: 12),
                Text('Nothing to wrap yet',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.w700)),
                SizedBox(height: 8),
                Text(
                    'Book a movie or write a review, then come back to see your year in cinema.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white70, height: 1.4)),
              ],
            ),
          ),
        ),
      );

  List<Widget> _slides(WrappedData d) {
    final name = UserSession.name.split(' ').first;
    return [
      // 1 intro
      _Frame(const [Color(0xFF7A1320), Color(0xFF1A0508)], [
        _FadeUp(0, _cap('${d.year} • CINORA WRAPPED')),
        const SizedBox(height: 16),
        _FadeUp(1, _big('Hey $name,\nyour year in\ncinema', size: 46)),
        const SizedBox(height: 20),
        _FadeUp(2, _body('Tap to see what you watched, loved and spent.')),
      ]),
      // 2 tickets
      _Frame(const [Color(0xFF3B0A45), Color(0xFFB5179E)], [
        _FadeUp(0, _cap('YOU BOOKED')),
        _FadeUp(1, _CountUp(d.tickets.toDouble(), size: 130)),
        _FadeUp(2, _big(d.tickets == 1 ? 'ticket' : 'tickets', size: 34)),
        const SizedBox(height: 14),
        _FadeUp(
            3,
            _body(
                'across ${d.bookings} booking${d.bookings == 1 ? '' : 's'}. That is about ${d.bookings * 2} hours on the big screen. 🍿')),
      ]),
      // 3 genre
      _Frame(const [Color(0xFF023E5A), Color(0xFF0A9396)], [
        _FadeUp(0, _cap('YOUR TOP GENRE')),
        const SizedBox(height: 10),
        if (d.topGenre != null) ...[
          _FadeUp(1, _big(d.topGenre!, size: 62)),
          const SizedBox(height: 12),
          _FadeUp(2, _body('${d.topGenrePct}% of your movie picks. Nobody does it like you.')),
        ] else ...[
          _FadeUp(1, _big('Still\ndiscovering', size: 50)),
          const SizedBox(height: 12),
          _FadeUp(2, _body('Book, review or save a few movies and we will reveal your taste.')),
        ],
      ]),
      // 4 money
      _Frame(const [Color(0xFF6A3E00), Color(0xFFE09F3E)], [
        _FadeUp(0, _cap('YOU SPENT')),
        _FadeUp(1, _CountUp(d.spent, prefix: '\$', decimals: 2, size: 84)),
        const SizedBox(height: 14),
        _FadeUp(
            2,
            _body(d.snackItems > 0
                ? '${money(d.snackSpend)} of it on snacks (${d.snackItems} item${d.snackItems == 1 ? '' : 's'}). 🍿'
                : 'All on the movies. Pure focus. 🎟️')),
        const SizedBox(height: 10),
        _FadeUp(3, _body('And you earned ${d.points} Popcorn Points along the way.')),
      ]),
      // 5 style + cinema
      _Frame(const [Color(0xFF0B132B), Color(0xFF3A506B)], [
        _FadeUp(0, _cap('YOUR MOVIE STYLE')),
        const SizedBox(height: 10),
        _FadeUp(1, _big('${d.timeStyle}\nwatcher', size: 56)),
        const SizedBox(height: 12),
        _FadeUp(
            2,
            _body(d.timeStyle == 'Midnight'
                ? 'Most of your shows start after 9 PM. Night owl energy. 🦉'
                : d.timeStyle == 'Matinee'
                    ? 'You love an afternoon show. Early bird energy. ☀️'
                    : 'Evening shows are your thing. The classic night out. 🌆')),
        if (d.favCinema != null) ...[
          const SizedBox(height: 26),
          _FadeUp(3, _cap('FAVORITE CINEMA')),
          const SizedBox(height: 6),
          _FadeUp(4, _big(d.favCinema!, size: 28)),
          _FadeUp(5, _body('${d.favCinemaCount} visit${d.favCinemaCount == 1 ? '' : 's'}')),
        ],
      ]),
      // 6 reviews
      _Frame(const [Color(0xFF7A1320), Color(0xFFF77F00)], [
        _FadeUp(0, _cap('YOUR CRITIC SIDE')),
        if (d.reviewCount > 0) ...[
          _FadeUp(1, _CountUp(d.reviewCount.toDouble(), size: 110)),
          _FadeUp(2, _big(d.reviewCount == 1 ? 'review written' : 'reviews written', size: 28)),
          const SizedBox(height: 10),
          _FadeUp(
              3,
              Row(children: [
                for (int i = 0; i < 5; i++)
                  Icon(i < d.avgStars.round() ? Icons.star : Icons.star_border,
                      color: Colors.white, size: 26),
                const SizedBox(width: 10),
                Text('${d.avgStars.toStringAsFixed(1)} average',
                    style: const TextStyle(color: Colors.white)),
              ])),
          if (d.best != null) ...[
            const SizedBox(height: 22),
            _FadeUp(
                4,
                Row(children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: SizedBox(
                        width: 64, height: 96, child: NetImage(d.best!.poster)),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _cap('YOUR TOP PICK'),
                        const SizedBox(height: 4),
                        Text(d.best!.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppTheme.serif(22, Colors.white)),
                      ],
                    ),
                  ),
                ])),
          ],
        ] else ...[
          const SizedBox(height: 10),
          _FadeUp(1, _big('No reviews\nyet', size: 52)),
          const SizedBox(height: 12),
          _FadeUp(2, _body('Open any movie and tell us what you think. Your next Wrapped will thank you.')),
        ],
      ]),
      // 7 persona
      _Frame(const [Color(0xFF5C1018), Color(0xFF0A0708)], [
        _FadeUp(0, _cap('THIS YEAR YOU ARE')),
        const SizedBox(height: 10),
        _FadeUp(1, _big(d.persona, size: 42)),
        const SizedBox(height: 22),
        _FadeUp(
            2,
            Wrap(spacing: 8, runSpacing: 8, children: [
              _pill('🎟️ ${d.tickets} tickets'),
              _pill('💸 ${money(d.spent)}'),
              _pill('⭐ ${d.reviewCount} reviews'),
              if (d.topGenre != null) _pill('🎭 ${d.topGenre}'),
            ])),
        const SizedBox(height: 28),
        _FadeUp(
            3,
            Row(children: [
              Expanded(
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: Colors.black,
                      minimumSize: const Size.fromHeight(50),
                      shape: const StadiumBorder()),
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: _shareText(d)));
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                        content: Text('Copied! Paste it anywhere to share.')));
                  },
                  icon: const Icon(Icons.ios_share, size: 18),
                  label: const Text('Share'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: Colors.white54),
                      minimumSize: const Size.fromHeight(50),
                      shape: const StadiumBorder()),
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Done'),
                ),
              ),
            ])),
      ]),
    ];
  }

  Widget _pill(String t) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
            color: Colors.white12, borderRadius: BorderRadius.circular(20)),
        child: Text(t, style: const TextStyle(color: Colors.white)),
      );
}

Widget _cap(String t) => Text(t,
    style: const TextStyle(
        color: Colors.white70,
        fontSize: 13,
        letterSpacing: 2.5,
        fontWeight: FontWeight.w700));

Widget _big(String t, {double size = 44}) =>
    Text(t, style: AppTheme.serif(size, Colors.white).copyWith(height: 1.05));

Widget _body(String t) =>
    Text(t, style: const TextStyle(color: Colors.white, fontSize: 17, height: 1.4));

class _Frame extends StatelessWidget {
  final List<Color> colors;
  final List<Widget> children;
  const _Frame(this.colors, this.children);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
            begin: Alignment.topLeft, end: Alignment.bottomRight, colors: colors),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(28, 70, 28, 40),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: children,
          ),
        ),
      ),
    );
  }
}

class _FadeUp extends StatefulWidget {
  final int order;
  final Widget child;
  const _FadeUp(this.order, this.child);

  @override
  State<_FadeUp> createState() => _FadeUpState();
}

class _FadeUpState extends State<_FadeUp> {
  bool _on = false;

  @override
  void initState() {
    super.initState();
    Future.delayed(Duration(milliseconds: 150 + widget.order * 220), () {
      if (mounted) setState(() => _on = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      opacity: _on ? 1 : 0,
      duration: const Duration(milliseconds: 500),
      child: AnimatedSlide(
        offset: _on ? Offset.zero : const Offset(0, 0.15),
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}

class _CountUp extends StatelessWidget {
  final double value;
  final String prefix;
  final int decimals;
  final double size;
  const _CountUp(this.value,
      {this.prefix = '', this.decimals = 0, this.size = 90});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: value),
      duration: const Duration(milliseconds: 1400),
      curve: Curves.easeOutCubic,
      builder: (_, v, __) => Text('$prefix${v.toStringAsFixed(decimals)}',
          style: AppTheme.serif(size, Colors.white).copyWith(height: 1)),
    );
  }
}