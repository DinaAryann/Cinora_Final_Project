import 'package:flutter/material.dart' hide Text;
import 'package:cinora/widgets/cinora_text.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/booking_models.dart';
import '../models/movie.dart';
import '../services/cinema_data.dart';
import '../theme.dart';
import '../widgets/movie_widgets.dart';
import 'seat_selection_screen.dart';
import '../services/app_settings.dart';
import '../widgets/snack_art.dart';
import '../widgets/backdrops.dart';
import '../widgets/presale_section.dart';
import '../widgets/cinema_actions.dart';
import 'cinema_map_screen.dart';

class CinemasScreen extends StatefulWidget {
  /// When set, only this movie's showtimes are shown (used by "Book Tickets").
  final Movie? onlyMovie;
  const CinemasScreen({super.key, this.onlyMovie});

  @override
  State<CinemasScreen> createState() => _CinemasScreenState();
}

class _CinemasScreenState extends State<CinemasScreen> {
    Cinema _cinema = AppSettings.instance.defaultCinema;
  int _day = 0;
  late Future<List<Movie>> _movies = _loadMovies();
  late final List<DateTime> _days = List.generate(7, (i) {
    final n = DateTime.now();
    var start = DateTime(n.year, n.month, n.day);
    final rel = widget.onlyMovie?.release;
    if (rel != null) {
      final r = DateTime(rel.year, rel.month, rel.day);
      if (r.isAfter(start)) start = r;
    }
    return start.add(Duration(days: i));
  });

  Future<List<Movie>> _loadMovies() => widget.onlyMovie != null
      ? Future.value([widget.onlyMovie!])
      : CinemaData.lineup(_cinema);

  Future<void> _open(Uri u) async {
    try {
      await launchUrl(u, mode: LaunchMode.externalApplication);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Could not open that')));
    }
  }

  void _pick(Showtime s) {
    Navigator.push(
      context,
      MaterialPageRoute(
        settings: const RouteSettings(name: 'seats'),
        builder: (_) => SeatSelectionScreen(s),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final only = widget.onlyMovie != null;
        return BackdropScaffold(
      style: BackdropStyle.cinemas,
      appBar: only
          ? AppBar(
              backgroundColor: Colors.transparent,
              scrolledUnderElevation: 0,
              centerTitle: true,
              title: Text('Book Tickets',
                  style: AppTheme.serif(22, cs.onSurface)),
            )
          : null,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            if (!only)
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 14),
                                child: Row(children: [
                  Text('Cinemas', style: AppTheme.serif(32, cs.onSurface)),
                  const Spacer(),
                  GestureDetector(
                    onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => CinemaMapScreen(initial: _cinema))),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 9),
                      decoration: BoxDecoration(
                        color: cs.surface,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                            color: cs.onSurface.withValues(alpha: 0.12)),
                      ),
                      child: Row(children: const [
                        Icon(Icons.map_outlined, size: 18),
                        SizedBox(width: 6),
                        Text('Map',
                            style: TextStyle(fontWeight: FontWeight.w700)),
                      ]),
                    ),
                  ),
                ]),
              ),
            _chips(cs),
            const SizedBox(height: 16),
            _card(cs),
            const SectionHeader('Showtimes'),
            _dayStrip(cs),
            const SizedBox(height: 16),
            _movieList(),
                        if (!only) const PresaleSection(),
                        
           
          
          ],
        ),
      ),
    );
  }

  Widget _chips(ColorScheme cs) {
    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 24),
        itemCount: CinemaData.cinemas.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (_, i) {
          final c = CinemaData.cinemas[i];
          final sel = c.id == _cinema.id;
          return GestureDetector(
            onTap: () => setState(() {
              _cinema = c;
              _movies = _loadMovies();
            }),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: sel ? cs.primary : cs.surface,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: cs.onSurface.withValues(alpha: 0.1)),
              ),
              child: Text(c.name,
                  style: TextStyle(
                      color: sel ? Colors.white : cs.onSurface,
                      fontWeight: FontWeight.w600)),
            ),
          );
        },
      ),
    );
  }

  Widget _card(ColorScheme cs) {
    final c = _cinema;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: SizedBox(
              height: 180,
              child: Stack(
                fit: StackFit.expand,
                children: [
                                    Image.asset(c.image,
                      errorBuilder: (_, __, ___) => Container(
                          decoration: const BoxDecoration(
                              gradient: LinearGradient(colors: [
                            Color(0xFF5C1018),
                            Color(0xFF14070A)
                          ]))),
                      fit: BoxFit.cover, alignment: Alignment.center),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          Colors.black.withValues(alpha: 0.8)
                        ],
                        stops: const [0.3, 1],
                      ),
                    ),
                  ),
                  Positioned(
                    left: 18,
                    right: 18,
                    bottom: 14,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(c.name, style: AppTheme.serif(24, Colors.white)),
                        const SizedBox(height: 4),
                        Row(children: [
                          const Icon(Icons.star,
                              color: Color(0xFFF5A623), size: 16),
                          const SizedBox(width: 4),
                          Text('${c.rating} (${c.reviews} reviews)',
                              style: const TextStyle(color: Colors.white)),
                          const SizedBox(width: 12),
                          const Icon(Icons.place_outlined,
                              color: Colors.white, size: 16),
                          const SizedBox(width: 2),
                          Text('${c.distanceKm} km',
                              style: const TextStyle(color: Colors.white)),
                        ]),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
                CinemaActionBar(c),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final h in c.halls)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: cs.surface,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text('${h.name} • ${h.type}',
                      style: const TextStyle(fontSize: 12)),
                ),
            ],
          ),
        ],
      ),
    );
  }

  ButtonStyle _outlined(ColorScheme cs) => OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(46),
        shape: const StadiumBorder(),
        foregroundColor: cs.onSurface,
        side: BorderSide(color: cs.onSurface.withValues(alpha: 0.25)),
      );

  Widget _dayStrip(ColorScheme cs) {
    return SizedBox(
      height: 74,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 24),
        itemCount: _days.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (_, i) {
          final d = _days[i];
          final sel = i == _day;
          return GestureDetector(
            onTap: () => setState(() => _day = i),
            child: Container(
              width: 66,
              decoration: BoxDecoration(
                color: sel ? cs.primary : cs.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: cs.onSurface.withValues(alpha: 0.1)),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(i == 0 ? 'Today' : fmtWeekday(d),
                      style: TextStyle(
                          fontSize: 12,
                          color: sel
                              ? Colors.white
                              : cs.onSurface.withValues(alpha: 0.7))),
                  const SizedBox(height: 4),
                  Text(fmtShort(d),
                      style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: sel ? Colors.white : cs.onSurface)),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _movieList() {
    return FutureBuilder<List<Movie>>(
      future: _movies,
      builder: (context, snap) {
        if (snap.hasError) {
          return Padding(
            padding: const EdgeInsets.all(32),
            child: Center(
              child: Column(children: [
                const Text('Could not load movies.\nCheck your internet.',
                    textAlign: TextAlign.center),
                const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: () => setState(() => _movies = _loadMovies()),
                  child: const Text('Retry'),
                ),
              ]),
            ),
          );
        }
        if (!snap.hasData) {
          return const Padding(
              padding: EdgeInsets.all(48),
              child: Center(child: CircularProgressIndicator()));
        }
        final now = DateTime.now();
        final day = _days[_day];
        final cards = <Widget>[];
        for (final m in snap.data!) {
          final shows = CinemaData.forDay(_cinema, m, day)
                            .where((s) => s.start.isAfter(now.add(const Duration(minutes: 15))))
              .toList();
          if (shows.isEmpty) continue;
          cards.add(_MovieShowCard(m, shows, _pick));
        }
        if (cards.isEmpty) {
          return const Padding(
            padding: EdgeInsets.all(40),
            child: Center(child: Text('No more showtimes for this day')),
          );
        }
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(children: cards),
        );
      },
    );
  }

  Widget _menu(ColorScheme cs) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 124,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 24),
            itemCount: CinemaData.snacks.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (_, i) {
              final s = CinemaData.snacks[i];
              return Container(
                width: 112,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: cs.surface,
                  borderRadius: BorderRadius.circular(18),
                  border:
                      Border.all(color: cs.onSurface.withValues(alpha: 0.08)),
                ),
                child: Column(
                  children: [
                                        SizedBox(height: 40, width: 40, child: SnackArt(s)),
                    const SizedBox(height: 4),
                    Text(s.name,
                        maxLines: 2,
                        textAlign: TextAlign.center,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12)),
                    const Spacer(),
                    Text(money(s.price),
                        style: const TextStyle(
                            fontSize: 13, fontWeight: FontWeight.w700)),
                  ],
                ),
              );
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 10, 24, 0),
          child: Text('Pre-order snacks while you book your tickets.',
              style: TextStyle(
                  fontSize: 13, color: cs.onSurface.withValues(alpha: 0.6))),
        ),
      ],
    );
  }
}

class _MovieShowCard extends StatelessWidget {
  final Movie movie;
  final List<Showtime> shows;
  final void Function(Showtime) onPick;
  const _MovieShowCard(this.movie, this.shows, this.onPick);

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: cs.onSurface.withValues(alpha: 0.08)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            onTap: () => openMovie(context, movie),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: SizedBox(
                  width: 86, height: 128, child: NetImage(movie.poster)),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GestureDetector(
                  onTap: () => openMovie(context, movie),
                  child: Text(movie.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 17, fontWeight: FontWeight.w700)),
                ),
                const SizedBox(height: 4),
                Row(children: [
                  const Icon(Icons.star, color: Color(0xFFF5A623), size: 15),
                  const SizedBox(width: 4),
                  Text(movie.rating.toStringAsFixed(1),
                      style: const TextStyle(fontSize: 13)),
                ]),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final s in shows)
                      GestureDetector(
                        onTap: () => onPick(s),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: cs.primary, width: 1.3),
                          ),
                          child: Column(
                            children: [
                              Text(fmtTime(s.start),
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700)),
                              const SizedBox(height: 2),
                              Text('${s.hall.name} • ${money(s.hall.price)}',
                                  style: TextStyle(
                                      fontSize: 10,
                                      color: cs.onSurface
                                          .withValues(alpha: 0.65))),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}