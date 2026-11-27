import 'dart:async';
import 'package:flutter/material.dart' hide Text;
import 'package:cinora/widgets/cinora_text.dart';
import '../models/movie.dart';
import '../services/tmdb_service.dart';
import '../theme.dart';
import '../widgets/movie_widgets.dart';

class DiscoverScreen extends StatefulWidget {
  const DiscoverScreen({super.key});

  @override
  State<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends State<DiscoverScreen> {
  static const _sorts = {
    'Popular': 'popularity.desc',
    'Top rated': 'vote_average.desc',
    'Newest': 'primary_release_date.desc',
  };

  List<Genre> _genres = [];
  int? _genre;
  int? _year;
  double _minRating = 0;
  String _sort = 'popularity.desc';

  final List<Movie> _results = [];
  bool _loading = true;
  bool _error = false;
  bool _more = true;
  int _page = 1;
  int _req = 0;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _loadGenres();
    _load(reset: true);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  Future<void> _loadGenres() async {
    try {
      final g = await TmdbService.genres();
      if (mounted) setState(() => _genres = g);
    } catch (_) {}
  }

  void _set(VoidCallback fn) {
    setState(fn);
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () => _load(reset: true));
  }

  void _reset() {
    setState(() {
      _genre = null;
      _year = null;
      _minRating = 0;
      _sort = 'popularity.desc';
    });
    _load(reset: true);
  }

  Future<void> _load({bool reset = false}) async {
    final req = ++_req;
    if (reset) _page = 1;
    setState(() {
      _loading = true;
      _error = false;
      if (reset) _results.clear();
    });
    try {
      final r = await TmdbService.discover(
        genre: _genre,
        year: _year,
        minRating: _minRating,
        sort: _sort,
        page: _page,
      );
      if (!mounted || req != _req) return;
      setState(() {
        _results.addAll(r);
        _more = r.isNotEmpty && _page < 20;
        _loading = false;
      });
    } catch (_) {
      if (!mounted || req != _req) return;
      setState(() {
        _loading = false;
        _error = true;
      });
    }
  }

  Widget _label(String t) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
        child: Text(t, style: const TextStyle(fontWeight: FontWeight.w700)),
      );

  Widget _chipRow(List<Widget> chips) => SizedBox(
        height: 42,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 24),
          itemCount: chips.length,
          separatorBuilder: (_, __) => const SizedBox(width: 8),
          itemBuilder: (_, i) => chips[i],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final thisYear = DateTime.now().year;
    final years = List.generate(7, (i) => thisYear - i);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        scrolledUnderElevation: 0,
        title: Text('Discover', style: AppTheme.serif(26, cs.onSurface)),
        actions: [
          TextButton(onPressed: _reset, child: const Text('Reset')),
          const SizedBox(width: 8),
        ],
      ),
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _label('Genre'),
                _chipRow([
                  _Pill('All', _genre == null, () => _set(() => _genre = null)),
                  for (final g in _genres)
                    _Pill(g.name, _genre == g.id, () => _set(() => _genre = g.id)),
                ]),
                _label('Sort by'),
                _chipRow([
                  for (final s in _sorts.entries)
                    _Pill(s.key, _sort == s.value,
                        () => _set(() => _sort = s.value)),
                ]),
                _label('Year'),
                _chipRow([
                  _Pill('Any', _year == null, () => _set(() => _year = null)),
                  for (final y in years)
                    _Pill('$y', _year == y, () => _set(() => _year = y)),
                ]),
                _label(
                    'Minimum rating: ${_minRating == 0 ? 'Any' : '${_minRating.toStringAsFixed(0)}+'}'),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Slider(
                    value: _minRating,
                    min: 0,
                    max: 9,
                    divisions: 9,
                    onChanged: (v) => _set(() => _minRating = v),
                  ),
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: SliverGrid(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                mainAxisSpacing: 14,
                crossAxisSpacing: 12,
                childAspectRatio: 0.55,
              ),
              delegate: SliverChildBuilderDelegate(
                (_, i) => PosterCard(_results[i]),
                childCount: _results.length,
              ),
            ),
          ),
          SliverToBoxAdapter(child: _footer()),
        ],
      ),
    );
  }

  Widget _footer() {
    if (_loading) {
      return const Padding(
          padding: EdgeInsets.all(32),
          child: Center(child: CircularProgressIndicator()));
    }
    if (_error) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: Center(
          child: Column(children: [
            const Text('Could not load movies.'),
            TextButton(
                onPressed: () => _load(reset: _results.isEmpty),
                child: const Text('Retry')),
          ]),
        ),
      );
    }
    if (_results.isEmpty) {
      return const Padding(
          padding: EdgeInsets.all(40),
          child: Center(child: Text('No movies match these filters')));
    }
    if (_more) {
      return Padding(
        padding: const EdgeInsets.all(16),
        child: Center(
          child: TextButton(
            onPressed: () {
              _page++;
              _load();
            },
            child: const Text('Load more'),
          ),
        ),
      );
    }
    return const SizedBox(height: 24);
  }
}

class _Pill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _Pill(this.label, this.selected, this.onTap);

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? cs.primary : cs.surface,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: cs.onSurface.withValues(alpha: 0.1)),
        ),
        child: Text(label,
            style: TextStyle(
                color: selected ? Colors.white : cs.onSurface,
                fontWeight: FontWeight.w600)),
      ),
    );
  }
}