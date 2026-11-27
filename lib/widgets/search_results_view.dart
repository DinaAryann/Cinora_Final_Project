import 'dart:async';
import 'package:flutter/material.dart' hide Text;
import 'package:cinora/widgets/cinora_text.dart';
import '../models/movie.dart';
import '../models/person.dart';
import '../screens/person_screen.dart';
import '../services/tmdb_extra.dart';
import '../services/tmdb_service.dart';
import 'movie_widgets.dart';

class _Both {
  final List<Movie> movies;
  final List<PersonBrief> people;
  _Both(this.movies, this.people);
}

class SearchResultsView extends StatefulWidget {
  final String query;
  const SearchResultsView({super.key, required this.query});

  @override
  State<SearchResultsView> createState() => _SearchResultsViewState();
}

class _SearchResultsViewState extends State<SearchResultsView> {
  Timer? _t;
  Future<_Both>? _f;
  String _active = '';

  @override
  void initState() {
    super.initState();
    _schedule();
  }

  @override
  void didUpdateWidget(covariant SearchResultsView old) {
    super.didUpdateWidget(old);
    if (old.query != widget.query) _schedule();
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  void _schedule() {
    _t?.cancel();
    final q = widget.query.trim();
    if (q.isEmpty) return;
    _t = Timer(const Duration(milliseconds: 350), () {
      if (!mounted) return;
      setState(() {
        _active = q;
        _f = _load(q);
      });
    });
  }

  Future<_Both> _load(String q) async {
    final m = TmdbService.search(q);
    final p = TmdbExtra.searchPeople(q).catchError((_) => <PersonBrief>[]);
    return _Both(await m, await p);
  }

  Widget _spinner() => const Padding(
      padding: EdgeInsets.only(top: 80),
      child: Center(child: CircularProgressIndicator()));

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final f = _f;
    if (f == null) return _spinner();
    return FutureBuilder<_Both>(
      future: f,
      builder: (context, snap) {
        if (snap.hasError) {
          return const Padding(
              padding: EdgeInsets.all(40),
              child: Center(
                  child: Text('Could not search. Check your internet.')));
        }
        if (!snap.hasData) return _spinner();
        final r = snap.data!;
        if (r.movies.isEmpty && r.people.isEmpty) {
          return Padding(
              padding: const EdgeInsets.all(40),
              child: Center(child: Text('No movies found for "$_active"')));
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (r.people.isNotEmpty) ...[
              const SectionHeader('People'),
              SizedBox(
                height: 140,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  itemCount: r.people.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 14),
                  itemBuilder: (_, i) {
                    final p = r.people[i];
                    return GestureDetector(
                      onTap: () {
                        FocusScope.of(context).unfocus();
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => PersonScreen(
                                id: p.id, name: p.name, photo: p.photo),
                          ),
                        );
                      },
                      child: SizedBox(
                        width: 88,
                        child: Column(children: [
                          ClipOval(
                            child: SizedBox(
                                width: 76, height: 76, child: NetImage(p.photo)),
                          ),
                          const SizedBox(height: 8),
                          Text(p.name,
                              maxLines: 2,
                              textAlign: TextAlign.center,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 12, fontWeight: FontWeight.w600)),
                          Text(p.department,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                  fontSize: 10,
                                  color: cs.onSurface.withValues(alpha: 0.55))),
                        ]),
                      ),
                    );
                  },
                ),
              ),
            ],
            if (r.movies.isNotEmpty) ...[
              const SectionHeader('Movies'),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(children: [
                  for (final m in r.movies) _MovieTile(m),
                ]),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _MovieTile extends StatelessWidget {
  final Movie movie;
  const _MovieTile(this.movie);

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