import 'package:flutter/material.dart' hide Text;
import 'package:cinora/widgets/cinora_text.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/movie.dart';
import '../services/tmdb_service.dart';
import '../services/user_data.dart';
import '../theme.dart';
import '../widgets/auth_widgets.dart';
import '../widgets/movie_widgets.dart';
import 'cinemas_screen.dart';
import '../models/booking_models.dart';
import '../services/availability.dart';
import '../widgets/booking_gate.dart';
import '../widgets/auto_dir.dart';
import 'trailer_screen.dart';
import 'person_screen.dart';
import '../widgets/where_to_watch.dart';
class MovieDetailScreen extends StatefulWidget {
  final Movie movie;
  const MovieDetailScreen(this.movie, {super.key});

  @override
  State<MovieDetailScreen> createState() => _MovieDetailScreenState();
}

class _MovieDetailScreenState extends State<MovieDetailScreen> {
  late final Future<MovieDetail> _future =
  
      TmdbService.details(widget.movie.id);
  int _tab = 0;
    late final Future<MovieAvailability> _avail =
      _future.then((d) => Availability.of(d.movie));

  void _msg(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));
  Future<void> _trailer(String? key) async {
    if (key == null) return _msg('No trailer available');
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            TrailerScreen(videoId: key, title: widget.movie.title),
      ),
    );
  }

  void _writeReview() {
    final m = widget.movie;
    final existing = UserData.instance.reviews[m.id];
    int stars = existing?.stars ?? 0;
    final ctrl = TextEditingController(text: existing?.text ?? '');
    final cs = Theme.of(context).colorScheme;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: cs.surface,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => Padding(
          padding: EdgeInsets.fromLTRB(
              24, 24, 24, MediaQuery.of(ctx).viewInsets.bottom + 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Review ${m.title}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.serif(22, cs.onSurface)),
              const SizedBox(height: 8),
              Row(
                children: List.generate(
                  5,
                  (i) => IconButton(
                    padding: EdgeInsets.zero,
                    onPressed: () => setS(() => stars = i + 1),
                    icon: Icon(i < stars ? Icons.star : Icons.star_border,
                        color: const Color(0xFFF5A623), size: 36),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: ctrl,
                maxLines: 4,
                decoration: InputDecoration(
                  hintText: 'Write your thoughts...'.tr,
                  filled: true,
                  fillColor: cs.onSurface.withValues(alpha: 0.06),
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(18),
                      borderSide: BorderSide.none),
                ),
              ),
              const SizedBox(height: 16),
              PrimaryButton(
                label: 'Save Review',
                onTap: () {
                  if (stars == 0) return _msg('Tap the stars to rate it');
                  UserData.instance
                      .saveReview(UserReview(m, stars, ctrl.text.trim()));
                  Navigator.pop(ctx);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final bg = Theme.of(context).scaffoldBackgroundColor;
    final m = widget.movie;

    return Scaffold(
      body: FutureBuilder<MovieDetail>(
        future: _future,
        builder: (context, snap) {
          final d = snap.data;
          return ListView(
            padding: EdgeInsets.zero,
            children: [
              _hero(m, d, bg, cs),
              if (snap.hasError)
                const Padding(
                    padding: EdgeInsets.all(24),
                    child: Text('Could not load details. Check your internet.'))
              else if (d == null)
                const Padding(
                    padding: EdgeInsets.all(40),
                    child: Center(child: CircularProgressIndicator()))
              else
                _content(d, cs),
              const SizedBox(height: 32),
            ],
          );
        },
      ),
    );
  }

  Widget _circleBtn(IconData i, VoidCallback onTap) => GestureDetector(
        onTap: onTap,
        child: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.45),
              shape: BoxShape.circle),
          child: Icon(i, color: Colors.white, size: 22),
        ),
      );

  Widget _hero(Movie m, MovieDetail? d, Color bg, ColorScheme cs) {
    final top = MediaQuery.of(context).padding.top;
    return SizedBox(
      height: 420,
      child: Stack(
        fit: StackFit.expand,
        children: [
          NetImage(m.posterLarge),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.black.withValues(alpha: 0.45),
                  Colors.transparent,
                  bg.withValues(alpha: 0.6),
                  bg,
                ],
                stops: const [0, 0.3, 0.75, 1],
              ),
            ),
          ),
          if (d?.trailerKey != null)
            Center(
              child: GestureDetector(
                onTap: () => _trailer(d!.trailerKey),
                child: Container(
                  width: 66,
                  height: 66,
                  decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.9),
                      shape: BoxShape.circle),
                  child: const Icon(Icons.play_arrow_rounded,
                      size: 40, color: Colors.black),
                ),
              ),
            ),
          Positioned(
              top: top + 8,
              left: 16,
              child: _circleBtn(Icons.arrow_back, () => Navigator.pop(context))),
          Positioned(
            top: top + 8,
            right: 16,
            child: ListenableBuilder(
              listenable: UserData.instance,
              builder: (_, __) {
                final saved = UserData.instance.inWatchlist(m.id);
                return _circleBtn(
                    saved ? Icons.bookmark : Icons.bookmark_border,
                    () => UserData.instance.toggleWatchlist(m));
              },
            ),
          ),
          Positioned(
            left: 24,
            right: 24,
            bottom: 4,
            child: Text(m.title,
                style: AppTheme.serif(34, cs.onSurface).copyWith(height: 1.1)),
          ),
        ],
      ),
    );
  }

  ButtonStyle _outlined() {
    final cs = Theme.of(context).colorScheme;
    return OutlinedButton.styleFrom(
      minimumSize: const Size.fromHeight(50),
      shape: const StadiumBorder(),
      foregroundColor: cs.onSurface,
      side: BorderSide(color: cs.onSurface.withValues(alpha: 0.25)),
    );
  }

  Widget _pad(Widget w) =>
      Padding(padding: const EdgeInsets.symmetric(horizontal: 24), child: w);

  Widget _content(MovieDetail d, ColorScheme cs) {
    final m = widget.movie;
    final runtime =
        d.runtime > 0 ? '${d.runtime ~/ 60}h ${d.runtime % 60}m' : null;
    final year =
        d.releaseDate.length >= 4 ? d.releaseDate.substring(0, 4) : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _pad(Row(children: [
          const Icon(Icons.star, color: Color(0xFFF5A623), size: 20),
          const SizedBox(width: 4),
          Text('${m.rating.toStringAsFixed(1)}/10',
              style: const TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(width: 12),
          Text([runtime, year].whereType<String>().join('  •  '),
              style: TextStyle(color: cs.onSurface.withValues(alpha: 0.7))),
        ])),
        const SizedBox(height: 14),
        _pad(Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final g in d.genres)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: cs.onSurface.withValues(alpha: 0.2)),
                ),
                child: Text(g, style: const TextStyle(fontSize: 13)),
              ),
          ],
        )),
        const SizedBox(height: 20),
                       _pad(FutureBuilder<MovieAvailability>(
          future: _avail,
          builder: (context, snap) {
            final a = snap.data;
            if (a == null) return const SizedBox(height: 56);
            final ok = a.status == ShowStatus.nowShowing;
            final soon = a.status == ShowStatus.comingSoon;
            final Color tone = ok
                ? const Color(0xFF2ECC71)
                : soon
                    ? const Color(0xFFF5A623)
                    : cs.onSurface.withValues(alpha: 0.5);
            final String chip = ok
                ? 'NOW SHOWING'
                : soon
                    ? 'COMING SOON · ${fmtDay(a.release!)}'
                    : a.status == ShowStatus.comingLater
                        ? 'COMING ${fmtDay(a.release!)}'
                        : 'NOT IN CINEMAS';
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                  decoration: BoxDecoration(
                    color: tone.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(chip,
                      style: TextStyle(
                          color: tone,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.6)),
                ),
                const SizedBox(height: 12),
                if (a.bookable) ...[
                  PrimaryButton(
                    label: ok ? 'Book Tickets' : 'Pre-order Tickets',
                    onTap: () => openBooking(context, d.movie),
                  ),
                  if (soon)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                          'Showtimes start on ${fmtDay(a.release!)}',
                          style: TextStyle(
                              fontSize: 12,
                              color: cs.onSurface.withValues(alpha: 0.6))),
                    ),
                ] else
                  Container(
                    width: double.infinity,
                    height: 56,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(28),
                      border: Border.all(
                          color: cs.onSurface.withValues(alpha: 0.2)),
                    ),
                    child: Text(
                        a.status == ShowStatus.comingLater
                            ? 'Tickets open on ${fmtDay(a.salesOpen!)}'
                            : 'Not in cinemas right now',
                        style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: cs.onSurface.withValues(alpha: 0.6))),
                  ),
              ],
            );
          },
        )),
        const SizedBox(height: 12),
        _pad(Row(children: [
          Expanded(
            child: OutlinedButton.icon(
              style: _outlined(),
              onPressed: () => _trailer(d.trailerKey),
              icon: const Icon(Icons.play_circle_outline),
              label: const Text('Trailer'),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: ListenableBuilder(
              listenable: UserData.instance,
              builder: (_, __) {
                final saved = UserData.instance.inWatchlist(m.id);
                return OutlinedButton.icon(
                  style: _outlined(),
                  onPressed: () => UserData.instance.toggleWatchlist(m),
                  icon: Icon(saved ? Icons.check : Icons.add),
                  label: Text(saved ? 'In Watchlist' : 'Watchlist'),
                );
              },
            ),
          ),
        ])),
        const SizedBox(height: 24),
        _pad(_tabs(cs)),
        const SizedBox(height: 16),
        _tabBody(d, cs),
      ],
    );
  }

  Widget _tabs(ColorScheme cs) {
    const labels = ['About', 'Cast', 'Reviews', 'Similar'];
    return Row(
      children: [
        for (int i = 0; i < labels.length; i++)
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => setState(() => _tab = i),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Text(
                      labels[i],
                      style: TextStyle(
                        fontWeight:
                            _tab == i ? FontWeight.w700 : FontWeight.w400,
                        color: _tab == i
                            ? cs.onSurface
                            : cs.onSurface.withValues(alpha: 0.6),
                      ),
                    ),
                  ),
                  Container(
                    height: 2,
                    color: _tab == i
                        ? cs.primary
                        : cs.onSurface.withValues(alpha: 0.1),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _tabBody(MovieDetail d, ColorScheme cs) {
    switch (_tab) {
      case 0:
        return _about(d, cs);
      case 1:
        return _cast(d, cs);
      case 2:
        return _reviews(d, cs);
      default:
        return _similar(d);
    }
  }
  Widget _about(MovieDetail d, ColorScheme cs) {
    final empty = widget.movie.overview.isEmpty;
    final overview =
        empty ? 'No description available.' : widget.movie.overview;
    final overviewText = Text(overview,
        textAlign: TextAlign.start,
        style: const TextStyle(height: 1.5, fontSize: 15));
    return _pad(Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (d.tagline.isNotEmpty) ...[
          AutoDir(
            sample: d.tagline,
            child: SizedBox(
              width: double.infinity,
              child: Text(d.tagline,
                  textAlign: TextAlign.start,
                  style: TextStyle(
                      fontStyle: FontStyle.italic,
                      color: cs.onSurface.withValues(alpha: 0.7))),
            ),
          ),
          const SizedBox(height: 10),
        ],
        empty
            ? overviewText
            : AutoDir(
                sample: overview,
                child: SizedBox(width: double.infinity, child: overviewText)),
        if (d.releaseDate.isNotEmpty) ...[
          const SizedBox(height: 14),
          Text('Release date: ${d.releaseDate}',
              style: TextStyle(color: cs.onSurface.withValues(alpha: 0.7))),
        ],
        const SizedBox(height: 22),
        WhereToWatch(widget.movie.id),
      ],
    ));
  }

  Widget _cast(MovieDetail d, ColorScheme cs) {
    if (d.cast.isEmpty) return _pad(const Text('No cast information.'));
    return SizedBox(
      height: 168,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 24),
        itemCount: d.cast.length,
        separatorBuilder: (_, __) => const SizedBox(width: 14),
        itemBuilder: (_, i) {
          final c = d.cast[i];
          return GestureDetector(
            onTap: c.id == 0
                ? null
                : () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => PersonScreen(
                            id: c.id, name: c.name, photo: c.photo),
                      ),
                    ),
            child: SizedBox(
              width: 84,
              child: Column(
                children: [
                  ClipOval(
                    child: SizedBox(
                        width: 72, height: 72, child: NetImage(c.photo)),
                  ),
                  const SizedBox(height: 8),
                  Text(c.name,
                      maxLines: 2,
                      textAlign: TextAlign.center,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 12, fontWeight: FontWeight.w600)),
                  Text(c.character,
                      maxLines: 1,
                      textAlign: TextAlign.center,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: 11,
                          color: cs.onSurface.withValues(alpha: 0.6))),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

    Widget _reviews(MovieDetail d, ColorScheme cs) {
    final m = widget.movie;
    return _pad(Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ListenableBuilder(
          listenable: UserData.instance,
          builder: (_, __) {
            final mine = UserData.instance.reviews[m.id];
            return Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: cs.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: cs.onSurface.withValues(alpha: 0.08)),
              ),
              child: mine == null
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Seen it? Share what you think.'),
                        const SizedBox(height: 10),
                        FilledButton.icon(
                          onPressed: _writeReview,
                          icon: const Icon(Icons.edit_outlined, size: 18),
                          label: const Text('Write a review'),
                        ),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Your review',
                            style: AppTheme.serif(18, cs.onSurface)),
                        const SizedBox(height: 6),
                        Row(
                          children: List.generate(
                            5,
                            (i) => Icon(
                                i < mine.stars ? Icons.star : Icons.star_border,
                                color: const Color(0xFFF5A623),
                                size: 22),
                          ),
                        ),
                        if (mine.text.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          AutoDir(
                            sample: mine.text,
                            child: SizedBox(
                              width: double.infinity,
                              child: Text(mine.text,
                                  textAlign: TextAlign.start,
                                  style: const TextStyle(height: 1.4)),
                            ),
                          ),
                        ],
                        Row(
                          children: [
                            TextButton(
                                onPressed: _writeReview,
                                child: const Text('Edit')),
                            TextButton(
                                onPressed: () =>
                                    UserData.instance.deleteReview(m.id),
                                child: const Text('Delete')),
                          ],
                        ),
                      ],
                    ),
            );
          },
        ),
        const SizedBox(height: 22),
        Text('What others say', style: AppTheme.serif(20, cs.onSurface)),
        const SizedBox(height: 10),
        if (d.reviews.isEmpty)
          const Text('No reviews yet.')
        else
          for (final r in d.reviews.take(8))
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: cs.surface,
                borderRadius: BorderRadius.circular(18),
              ),
              child: AutoDir(
                sample: r.content,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Expanded(
                          child: Text(r.author,
                              style: const TextStyle(
                                  fontWeight: FontWeight.w600))),
                      if (r.rating != null) ...[
                        const Icon(Icons.star,
                            color: Color(0xFFF5A623), size: 16),
                        const SizedBox(width: 3),
                        Text(r.rating!.toStringAsFixed(1)),
                      ],
                    ]),
                    const SizedBox(height: 6),
                    SizedBox(
                      width: double.infinity,
                      child: Text(r.content,
                          maxLines: 6,
                          textAlign: TextAlign.start,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(height: 1.4, fontSize: 14)),
                    ),
                  ],
                ),
              ),
            ),
      ],
    ));
  }

  Widget _similar(MovieDetail d) {
    if (d.similar.isEmpty) return _pad(const Text('No similar movies found.'));
    return PosterRow(d.similar);
  }
}