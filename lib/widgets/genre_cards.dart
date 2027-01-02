import 'dart:math';
import 'package:flutter/material.dart' hide Text;
import 'package:cinora/widgets/cinora_text.dart';
import '../models/movie.dart';
import '../services/tmdb_service.dart';
import 'movie_widgets.dart';

class _Feat {
  final int id;
  final String name;
  final String sub;
  const _Feat(this.id, this.name, this.sub);
}

const _featured = [
  _Feat(28, 'ACTION', 'High octane & thrillers'),
  _Feat(18, 'DRAMA', 'Character-driven & emotional'),
  _Feat(878, 'SCI-FI', 'Speculative & futuristic'),
  _Feat(80, 'CRIME', 'Noir, heist & mysteries'),
  _Feat(35, 'COMEDY', 'Witty & lighthearted'),
  _Feat(16, 'ANIMATION', 'Artistry & imagination'),
];

/// Remembers the random cover of each genre until the app is closed.
final Map<int, String> _covers = {};

/// "Genres" section: six cards with a random movie of that genre as the cover.
class GenreCards extends StatefulWidget {
  final List<Genre> genres;
  final void Function(String name, int id) onOpen;
  const GenreCards({super.key, required this.genres, required this.onOpen});

  @override
  State<GenreCards> createState() => _GenreCardsState();
}

class _GenreCardsState extends State<GenreCards> {
  final _rnd = Random();

  @override
  void initState() {
    super.initState();
    for (final f in _featured) {
      if (!_covers.containsKey(f.id)) _loadCover(f.id);
    }
  }

  Future<void> _loadCover(int genreId) async {
    try {
      final list = await TmdbService.byGenre(genreId);
      final ok = list
          .where((m) => (m.backdropPath ?? m.posterPath) != null)
          .toList();
      if (ok.isEmpty) return;
      final m = ok[_rnd.nextInt(ok.length)];
      final path = m.backdropPath != null
          ? 'https://image.tmdb.org/t/p/w780${m.backdropPath}'
          : 'https://image.tmdb.org/t/p/w500${m.posterPath}';
      _covers[genreId] = path;
      if (mounted) setState(() {});
    } catch (_) {
      // no internet: the card keeps its maroon placeholder
    }
  }

  void _all(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    showModalBottomSheet(
      context: context,
      backgroundColor: cs.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => SafeArea(
        child: ConstrainedBox(
          constraints:
              BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.7),
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 0, 8, 10),
                child: Text('All genres (${widget.genres.length})',
                    style: const TextStyle(
                        fontSize: 20, fontWeight: FontWeight.w700)),
              ),
              for (final g in widget.genres)
                ListTile(
                  title: Text(g.name),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    Navigator.pop(ctx);
                    widget.onOpen(g.name, g.id);
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  String _nameFor(_Feat f) {
    for (final g in widget.genres) {
      if (g.id == f.id) return g.name;
    }
    return f.name[0] + f.name.substring(1).toLowerCase();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader('Genres', onSeeAll: () => _all(context)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.18,
            children: [
              for (final f in _featured)
                _GenreCard(f, _covers[f.id],
                    () => widget.onOpen(_nameFor(f), f.id)),
            ],
          ),
        ),
      ],
    );
  }
}

class _GenreCard extends StatefulWidget {
  final _Feat f;
  final String? cover;
  final VoidCallback onTap;
  const _GenreCard(this.f, this.cover, this.onTap);

  @override
  State<_GenreCard> createState() => _GenreCardState();
}

class _GenreCardState extends State<_GenreCard> {
  bool _down = false;

  Widget _placeholder() => Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF5A0F1B), Color(0xFF1C070B)],
          ),
        ),
        child: const Center(
            child: Icon(Icons.movie_outlined, color: Colors.white24, size: 34)),
      );

  @override
  Widget build(BuildContext context) {
    final f = widget.f;
    return GestureDetector(
      onTapDown: (_) => setState(() => _down = true),
      onTapCancel: () => setState(() => _down = false),
      onTapUp: (_) => setState(() => _down = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _down ? 0.96 : 1,
        duration: const Duration(milliseconds: 120),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
            color: const Color(0xFF17090C),
            boxShadow: [
              BoxShadow(
                  color: Colors.black.withValues(alpha: 0.35),
                  blurRadius: 12,
                  offset: const Offset(0, 6)),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              Expanded(
                flex: 11,
                child: SizedBox(
                  width: double.infinity,
                  child: widget.cover == null
                      ? _placeholder()
                      : Image.network(
                          widget.cover!,
                          fit: BoxFit.cover,
                          alignment: Alignment.topCenter,
                          frameBuilder: (ctx, child, frame, sync) =>
                              AnimatedOpacity(
                            opacity: frame == null && !sync ? 0 : 1,
                            duration: const Duration(milliseconds: 400),
                            child: child,
                          ),
                          errorBuilder: (_, __, ___) => _placeholder(),
                        ),
                ),
              ),
              Expanded(
                flex: 9,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(14, 8, 10, 8),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.white.withValues(alpha: 0.10),
                        Colors.white.withValues(alpha: 0.04),
                      ],
                    ),
                    border: Border(
                        top: BorderSide(
                            color: Colors.white.withValues(alpha: 0.12))),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(f.name,
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.6)),
                      const SizedBox(height: 3),
                      Text(f.sub,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.7),
                              fontSize: 11.5,
                              height: 1.25)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
