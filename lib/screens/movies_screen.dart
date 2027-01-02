import 'package:flutter/material.dart' hide Text;
import 'package:cinora/widgets/cinora_text.dart';
import '../models/movie.dart';
import '../services/tmdb_service.dart';
import '../services/user_data.dart';
import '../theme.dart';
import '../widgets/movie_widgets.dart';
import 'discover_screen.dart';
import 'movie_grid_screen.dart';
import 'surprise_screen.dart';
import 'swipe_screen.dart';
import '../services/app_settings.dart';
import 'weather_screen.dart';
import 'games_hub_screen.dart';
import '../widgets/mood_art.dart';
import '../widgets/backdrops.dart';
import '../widgets/fan_favorites.dart';
import '../widgets/streaming_section.dart';

class _Mood {
  final String name;
  final String emoji;
  final List<int> genres;
  final bool all;
  const _Mood(this.name, this.emoji, this.genres, {this.all = false});
}

const _moods = [
  _Mood('Happy', '😄', [35, 10751, 16]),
  _Mood('Heartbroken', '💔', [18, 10749], all: true),
  _Mood('Hyped', '🔥', [28, 12]),
  _Mood('Cozy', '☕', [10751, 16, 10749, 35]),
  _Mood('Scared', '😱', [27, 53]),
  _Mood('Mind-blown', '🤯', [878, 9648, 53]),
];

class MoviesScreen extends StatefulWidget {
  const MoviesScreen({super.key});

  @override
  State<MoviesScreen> createState() => _MoviesScreenState();
}

class _MoviesScreenState extends State<MoviesScreen> {
  late final Future<List<Movie>> _trending = TmdbService.trending();
  late final Future<List<Movie>> _upcoming = TmdbService.upcoming();
  late final Future<List<Movie>> _kurdish = TmdbService.byLanguage('ku');
  final Map<int, Future<List<Movie>>> _recs = {};

  void _go(Widget w) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => w));

  Widget _loadingBox() => const SizedBox(
      height: 120, child: Center(child: CircularProgressIndicator()));

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
       return BackdropScaffold(
      style: BackdropStyle.movies,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 14),
              child: Row(children: [
                Text('Movies', style: AppTheme.serif(32, cs.onSurface)),
                const Spacer(),
                OutlinedButton.icon(
                  onPressed: () => _go(const DiscoverScreen()),
                  icon: const Icon(Icons.tune, size: 18),
                  label: const Text('Filters'),
                  style: OutlinedButton.styleFrom(
                    shape: const StadiumBorder(),
                    foregroundColor: cs.onSurface,
                    side: BorderSide(color: cs.onSurface.withValues(alpha: 0.25)),
                  ),
                ),
              ]),
            ),
            
              // SURPRISE ME FEATURE BANNER
Padding(
  padding: const EdgeInsets.symmetric(horizontal: 24),
  child: _SurpriseBanner(
    onTap: () => _go(const SurpriseScreen()),
  ),
),
const SizedBox(height: 14),

// THREE FEATURE SHORTCUTS
Padding(
  padding: const EdgeInsets.symmetric(horizontal: 24),
  child: ListenableBuilder(
    listenable: AppSettings.instance,
    builder: (_, __) => Row(
      children: [
        Expanded(
          child: _FeatureShortcut(
            icon: Icons.style_rounded,
            title: 'Swipe to Decide',
            onTap: () => _go(const SwipeScreen()),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _FeatureShortcut(
            icon: Icons.sports_esports_rounded,
            title: 'Games',
            onTap: () => _go(const GamesHubScreen()),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _FeatureShortcut(
            icon: Icons.wb_cloudy_rounded,
            title: 'Weather Picks',
            onTap: () => _go(const WeatherScreen()),
          ),
        ),
      ],
    ),
  ),
),

const SizedBox(height: 24),
            const SectionHeader('Movie Mood'),
           
                        const MoodRow(),
            const SectionHeader('Top 10 This Week'),
            FutureBuilder<List<Movie>>(
              future: _trending,
              builder: (c, s) {
                if (s.hasError) return const SizedBox.shrink();
                if (!s.hasData) return _loadingBox();
                return _Top10Row(s.data!.take(10).toList());
              },
            ),
                        const FanFavoritesSection(),
                                    const StreamingSection(),

            _picked(cs),
            _comingSoon(),
            _kurdishRow(),
          ],
        ),
      ),
    );
  }

  Widget _picked(ColorScheme cs) {
    return ListenableBuilder(
      listenable: UserData.instance,
      builder: (context, _) {
        final ud = UserData.instance;
        final seeds = <Movie>[];
        final liked =
            ud.reviews.values.where((r) => r.stars >= 4).map((r) => r.movie);
        for (final m in [...liked, ...ud.watchlist]) {
          if (seeds.length >= 2) break;
          if (!seeds.any((s) => s.id == m.id)) seeds.add(m);
        }

        if (seeds.isEmpty) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionHeader('Picked For You'),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: cs.surface,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Row(children: [
                    Text('✨', style: TextStyle(fontSize: 28)),
                    SizedBox(width: 14),
                    Expanded(
                      child: Text(
                          'Rate or save a few movies and we will pick more like them for you.',
                          style: TextStyle(height: 1.4)),
                    ),
                  ]),
                ),
              ),
            ],
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final seed in seeds) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('BECAUSE YOU LIKED',
                        style: TextStyle(
                            fontSize: 11,
                            letterSpacing: 1.5,
                            fontWeight: FontWeight.w700,
                            color: cs.onSurface.withValues(alpha: 0.55))),
                    const SizedBox(height: 2),
                    Text(seed.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.serif(22, cs.onSurface)),
                  ],
                ),
              ),
              FutureBuilder<List<Movie>>(
                future: _recs.putIfAbsent(
                    seed.id, () => TmdbService.recommendations(seed.id)),
                builder: (c, s) {
                  if (s.hasError) return const SizedBox.shrink();
                  if (!s.hasData) return _loadingBox();
                  final list = s.data!
                      .where((m) =>
                          !ud.inWatchlist(m.id) && !ud.reviews.containsKey(m.id))
                      .toList();
                  if (list.isEmpty) return const SizedBox.shrink();
                  return PosterRow(list);
                },
              ),
            ],
          ],
        );
      },
    );
  }

  Widget _comingSoon() {
    return FutureBuilder<List<Movie>>(
      future: _upcoming,
      builder: (c, s) {
        if (s.hasError) return const SizedBox.shrink();
        if (!s.hasData) return _loadingBox();
        if (s.data!.isEmpty) return const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SectionHeader('Coming Soon'),
            SizedBox(
              height: 262,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 24),
                itemCount: s.data!.length > 12 ? 12 : s.data!.length,
                separatorBuilder: (_, __) => const SizedBox(width: 14),
                itemBuilder: (_, i) => _ComingCard(s.data![i]),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _kurdishRow() {
    return FutureBuilder<List<Movie>>(
      future: _kurdish,
      builder: (c, s) {
        if (s.hasError || !s.hasData || s.data!.isEmpty) {
          return const SizedBox.shrink();
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionHeader('Kurdish Cinema',
                onSeeAll: () => _go(MovieGridScreen(
                    title: 'Kurdish Cinema',
                    future: TmdbService.byLanguage('ku')))),
            PosterRow(s.data!),
          ],
        );
      },
    );
  }
}

class _SurpriseBanner extends StatelessWidget {
  final VoidCallback onTap;

  const _SurpriseBanner({
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 174,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(25),
          border: Border.all(
            color: const Color(0xFF9B6876).withValues(alpha: 0.28),
          ),
          color: const Color(0xFF350B16),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(25),
          child: Stack(
  fit: StackFit.expand,
  children: [
    Image.asset(
      'assets/images/surprise_cinema.png',
      fit: BoxFit.cover,
      width: double.infinity,
      height: double.infinity,
    ),

              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.centerRight,
                    end: Alignment.centerLeft,
                    colors: [
  const Color(0xFF080608).withValues(alpha: 0.25),
  const Color(0xFF100A0D).withValues(alpha: 0.72),
  const Color(0xFF100A0D).withValues(alpha: 0.88),
],
                  ),
                ),
              ),

              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'NOT SURE WHAT TO WATCH?',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 10,
                        letterSpacing: 2.2,
                        fontWeight: FontWeight.w600,
                      ),
                    ),

                    const Spacer(),

                    Row(
                      children: [
                        Container(
                          width: 58,
                          height: 58,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: const Color(0xFF241419)
    .withValues(alpha: 0.55),
                            border: Border.all(
                              color: const Color(0xFF9B6876)
    .withValues(alpha: 0.30),
                            ),
                          ),
                          child: const Icon(
                            Icons.shuffle_rounded,
                            color: Colors.white,
                            size: 29,
                          ),
                        ),

                        const SizedBox(width: 15),

                        Expanded(
                          child: Column(
                            crossAxisAlignment:
                                CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Surprise Me',
                                style: AppTheme.serif(
                                  27,
                                  Colors.white,
                                ),
                              ),
                              const SizedBox(height: 5),
                              const Text(
                                'Find your next movie',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),

                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: const Color(0xFF241419)
    .withValues(alpha: 0.55),
                            border: Border.all(
                              color: Colors.white24,
                            ),
                          ),
                          child: const Icon(
                            Icons.arrow_forward_ios_rounded,
                            color: Colors.white,
                            size: 17,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FeatureShortcut extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback onTap;

  const _FeatureShortcut({
    required this.icon,
    required this.title,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 66,
        padding: const EdgeInsets.symmetric(horizontal: 9),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          color: const Color(0xFF241419).withValues(alpha: 0.48),
          border: Border.all(
            color: const Color(0xFF9B6876).withValues(alpha: 0.22),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              color: Colors.white,
              size: 19,
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                title,
                maxLines: 2,
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: Colors.white70,
              size: 17,
            ),
          ],
        ),
      ),
    );
  }
}
class _Top10Row extends StatelessWidget {
  final List<Movie> movies;
  const _Top10Row(this.movies);

  @override
  Widget build(BuildContext context) {
    final outline = AppTheme.link(context);
    return SizedBox(
      height: 210,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 24),
        itemCount: movies.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (ctx, i) {
          final m = movies[i];
          final n = i + 1;
          return GestureDetector(
            onTap: () => openMovie(ctx, m),
            child: SizedBox(
              width: n == 10 ? 215 : 175,
              child: Stack(
                children: [
                  Positioned(
                    left: 0,
                    bottom: 0,
                    child: Text(
                      '$n',
                      style: TextStyle(
                        fontSize: 150,
                        height: 0.9,
                        fontWeight: FontWeight.w900,
                        foreground: Paint()
                          ..style = PaintingStyle.stroke
                          ..strokeWidth = 3
                          ..color = outline,
                      ),
                    ),
                  ),
                  Positioned(
                    right: 0,
                    top: 0,
                    bottom: 0,
                    child: AspectRatio(
                      aspectRatio: 2 / 3,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: NetImage(m.poster),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _ComingCard extends StatelessWidget {
  final Movie movie;
  const _ComingCard(this.movie);

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final days = movie.release == null ? 0 : movie.release!.difference(today).inDays;
    final label = days <= 0
        ? 'Today'
        : days == 1
            ? 'Tomorrow'
            : days < 60
                ? 'In $days days'
                : 'In ${(days / 30).round()} months';
    final faded = Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6);

    return SizedBox(
      width: 140,
      child: GestureDetector(
        onTap: () => openMovie(context, movie),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 2 / 3,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: NetImage(movie.poster),
                  ),
                  Positioned(
                    left: 8,
                    top: 8,
                    child: Container(
                      padding:
                          const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                          color: const Color(0xFF8E1220),
                          borderRadius: BorderRadius.circular(12)),
                      child: Text(label,
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w700)),
                    ),
                  ),
                  Positioned(
                    right: 6,
                    top: 6,
                    child: ListenableBuilder(
                      listenable: UserData.instance,
                      builder: (_, __) {
                        final saved = UserData.instance.inWatchlist(movie.id);
                        return GestureDetector(
                          onTap: () => UserData.instance.toggleWatchlist(movie),
                          child: Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.55),
                                shape: BoxShape.circle),
                            child: Icon(
                                saved ? Icons.bookmark : Icons.bookmark_border,
                                color: Colors.white,
                                size: 18),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Text(movie.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style:
                    const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
            Text(movie.releaseDate ?? '',
                style: TextStyle(fontSize: 11, color: faded)),
          ],
        ),
      ),
    );
  }
}