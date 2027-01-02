import 'dart:async';
import 'package:flutter/material.dart' hide Text;
import 'package:cinora/widgets/cinora_text.dart';
import '../models/movie.dart';
import '../services/tmdb_service.dart';
import '../theme.dart';
import '../widgets/movie_widgets.dart';
import 'movie_grid_screen.dart';
import '../widgets/theme_toggle.dart';
import 'notifications_screen.dart';
import '../services/app_settings.dart';
import '../widgets/backdrops.dart';
import '../widgets/search_results_view.dart';
import '../widgets/genre_cards.dart';


class _HomeData {
  final List<Movie> nowPlaying;
  final List<Genre> genres;
  final List<Movie> popular;
  final List<Movie> topRated;
  final List<Movie> trending;

  _HomeData(
    this.nowPlaying,
    this.genres,
    this.popular,
    this.topRated,
    this.trending,
  );
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late Future<_HomeData> _future;
  final _ctrl = TextEditingController();
  Timer? _debounce;
  String _query = '';
  bool _searchOpen = false;
  Future<List<Movie>>? _results;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _ctrl.dispose();
    super.dispose();
  }

 Future<_HomeData> _load() async {
  final a = TmdbService.nowPlaying();
  final b = TmdbService.genres();
  final c = TmdbService.popular();
  final d = TmdbService.topRated();
  final e = TmdbService.trending();

  return _HomeData(
    await a,
    await b,
    await c,
    await d,
    await e,
  );
}

  void _onChanged(String v) {
    final q = v.trim();
    _debounce?.cancel();
    setState(() {
      _query = q;
      if (q.isEmpty) _results = null;
    });
    if (q.isEmpty) return;
    // wait a moment after typing stops, so we don't spam the server
    _debounce = Timer(const Duration(milliseconds: 350), () {
      if (!mounted) return;
      setState(() => _results = TmdbService.search(q));
    });
  }

  void _clear() {
    _ctrl.clear();
    _onChanged('');
  }

  void _open(String title, Future<List<Movie>> f) => Navigator.push(
      context,
      MaterialPageRoute(
          builder: (_) => MovieGridScreen(title: title, future: f)));

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final searching = _query.isNotEmpty;

    return BackdropScaffold(
      style: BackdropStyle.home,
      body: Stack(
        children: [
          // Dark mode: photo background. Light mode: the painted scene from BackdropScaffold.
          if (Theme.of(context).brightness == Brightness.dark)
            Positioned.fill(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset(
                    'assets/images/home_dark_bg.png',
                    fit: BoxFit.cover,
                    alignment: Alignment.topCenter,
                    filterQuality: FilterQuality.high,
                  ),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withValues(alpha: 0.15),
                          Colors.black.withValues(alpha: 0.35),
                          Colors.black.withValues(alpha: 0.70),
                        ],
                        stops: const [0, 0.5, 1],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          SafeArea(
            child: ListView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.only(bottom: 24),
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 12, 24, 0),
                  child: ListenableBuilder(
                    listenable: AppSettings.instance,
                    builder: (_, __) => Row(
                      children: [
  if (!_searchOpen) ...[
    const Icon(Icons.place_outlined, size: 20),
    const SizedBox(width: 4),
    Text(
      AppSettings.instance.city,
      style: const TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w600,
      ),
    ),
    const Spacer(),

    IconButton(
      onPressed: () {
        setState(() => _searchOpen = true);
      },
      icon: const Icon(Icons.search_rounded),
      tooltip: 'Search movies',
    ),
  ] else ...[
    Expanded(
      child: TextField(
        controller: _ctrl,
        autofocus: true,
        onChanged: _onChanged,
        decoration: InputDecoration(
          hintText: 'Search any movie...',
          prefixIcon: const Icon(Icons.search),
          suffixIcon: IconButton(
            icon: const Icon(Icons.close),
            onPressed: () {
              _clear();
              setState(() => _searchOpen = false);
            },
          ),
          filled: true,
          contentPadding: const EdgeInsets.symmetric(vertical: 8),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(25),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    ),
  ],

  const SizedBox(width: 8),
  const ThemeToggleButton(),
  const SizedBox(width: 8),
  const NotificationBell(),
],
                    ),
                  ),
                ),
                if (_query.isNotEmpty)
  _searchResults()
else
  _sections(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _spinner() => const Padding(
      padding: EdgeInsets.only(top: 80),
      child: Center(child: CircularProgressIndicator()));
  Widget _searchResults() => SearchResultsView(query: _query);

  Widget _sections() {
    return FutureBuilder<_HomeData>(
      future: _future,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) return _spinner();
        if (snap.hasError) {
          return Padding(
            padding: const EdgeInsets.only(top: 80),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                      'Could not load movies.\nCheck internet and your TMDB key.',
                      textAlign: TextAlign.center),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: () => setState(() => _future = _load()),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
          );
        }
        final d = snap.data!;

// Select the featured movie from trending movies
final featuredMovies = d.trending
    .where((m) => m.backdropPath != null)
    .toList();

final featuredMovie = featuredMovies.isNotEmpty
    ? featuredMovies.first
    : d.trending.isNotEmpty
        ? d.trending.first
        : null;

return Column(
  crossAxisAlignment: CrossAxisAlignment.start,
  children: [
    // NEW: Featured movie banner
    if (featuredMovie != null)
      _TrendingMovieCard(
        movie: featuredMovie,
        onTap: () => openMovie(context, featuredMovie),
      ),

    // EXISTING: Now Showing
    SectionHeader('Now Showing',
                onSeeAll: () => _open('Now Showing', TmdbService.nowPlaying())),
            SizedBox(
              height: 190,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 24),
                itemCount: d.nowPlaying.length,
                separatorBuilder: (_, __) => const SizedBox(width: 14),
                itemBuilder: (_, i) => NowShowingCard(d.nowPlaying[i]),
              ),
            ),
          GenreCards(
  genres: d.genres,
  onOpen: (name, id) {
    _open(name, TmdbService.byGenre(id));
  },
),
            SectionHeader('Popular',
                onSeeAll: () => _open('Popular', TmdbService.popular())),
            PosterRow(d.popular),
            SectionHeader('Top Rated',
                onSeeAll: () => _open('Top Rated', TmdbService.topRated())),
            PosterRow(d.topRated),
          ],
        );
      },
    );
  }
}
class _TrendingMovieCard extends StatelessWidget {
  final Movie movie;
  final VoidCallback onTap;

  const _TrendingMovieCard({
    required this.movie,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          height: 260,
          width: double.infinity,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: const Color(0xFF9D3452).withValues(alpha: 0.5),
            ),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: Stack(
              fit: StackFit.expand,
              children: [

                // Movie backdrop
                NetImage(movie.backdrop ?? movie.poster),

                // Dark cinematic gradient
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                      colors: [
                        Colors.black.withValues(alpha: 0.95),
                        Colors.black.withValues(alpha: 0.70),
                        Colors.black.withValues(alpha: 0.05),
                      ],
                      stops: const [0.0, 0.55, 1.0],
                    ),
                  ),
                ),

                // Movie information
                Positioned(
                  left: 20,
                  right: 90,
                  top: 22,
                  bottom: 20,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [

                      const Text(
                        'NOW TRENDING',
                        style: TextStyle(
                          color: Color(0xFFFF3D75),
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 2,
                        ),
                      ),

                      const SizedBox(height: 12),

                      Text(
                        movie.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.serif(27, Colors.white),
                      ),

                      const SizedBox(height: 8),

                      Text(
                        movie.overview.isNotEmpty
                            ? movie.overview
                            : 'Discover this trending movie.',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                          height: 1.4,
                        ),
                      ),

                      const SizedBox(height: 18),

                      // Watch Now button
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 11,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE91E63),
                          borderRadius: BorderRadius.circular(30),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.play_arrow_rounded,
                              color: Colors.white,
                              size: 21,
                            ),
                            SizedBox(width: 6),
                            Text(
                              'Watch Now',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
class _SearchTile extends StatelessWidget {
  final Movie movie;
  const _SearchTile(this.movie);

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        FocusScope.of(context).unfocus();
        openMovie(context, movie);
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(
                  width: 56, height: 84, child: NetImage(movie.poster)),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(movie.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  Row(children: [
                    const Icon(Icons.star, color: Color(0xFFF5A623), size: 15),
                    const SizedBox(width: 4),
                    Text(movie.rating.toStringAsFixed(1),
                        style: const TextStyle(fontSize: 13)),
                  ]),
                  const SizedBox(height: 4),
                  Text(movie.overview,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: 12,
                          color: cs.onSurface.withValues(alpha: 0.6))),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}