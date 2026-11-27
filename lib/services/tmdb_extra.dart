import '../models/movie.dart';
import '../models/person.dart';
import 'tmdb_service.dart';

class WatchProvider {
  final String name;
  final String? logoPath;
  WatchProvider(this.name, this.logoPath);
  String? get logo =>
      logoPath == null ? null : 'https://image.tmdb.org/t/p/w92$logoPath';
}

class WatchInfo {
  final String region;
  final String? link;
  final List<WatchProvider> stream;
  final List<WatchProvider> rent;
  final List<WatchProvider> buy;
  WatchInfo(this.region, this.link, this.stream, this.rent, this.buy);
  bool get isEmpty => stream.isEmpty && rent.isEmpty && buy.isEmpty;
}

class StreamResult {
  final List<Movie> movies;
  final String region;
  final bool fellBack;
  StreamResult(this.movies, this.region, this.fellBack);
}

class TmdbExtra {
  /// Your country first, then a fallback when TMDB has no data for it.
  static const region = 'IQ';
  static const fallbackRegion = 'US';

  // ---------------- people ----------------

  static Future<List<PersonBrief>> searchPeople(String q) async {
    final d = await TmdbService.raw('/search/person', {'query': q});
    final list = (d['results'] as List).map((e) {
      final kf = ((e['known_for'] ?? []) as List)
          .map((k) => (k['title'] ?? k['name'] ?? '') as String)
          .where((s) => s.isNotEmpty)
          .take(3)
          .toList();
      return PersonBrief(
        id: e['id'] as int,
        name: (e['name'] ?? '') as String,
        profilePath: e['profile_path'] as String?,
        department: (e['known_for_department'] ?? '') as String,
        knownFor: kf,
      );
    }).toList();
    return list.take(12).toList();
  }

  static Future<Person> person(int id) async {
    final d = await TmdbService.raw(
        '/person/$id', {'append_to_response': 'movie_credits'});
    final credits = (d['movie_credits'] ?? {}) as Map;

    List<Movie> build(List raw) {
      final seen = <int>{};
      final items = <MapEntry<double, Movie>>[];
      for (final e in raw) {
        if (e['poster_path'] == null) continue;
        if (!seen.add(e['id'] as int)) continue;
        items.add(MapEntry((e['popularity'] ?? 0).toDouble(),
            Movie.fromJson(e as Map<String, dynamic>)));
      }
      items.sort((a, b) => b.key.compareTo(a.key));
      return items.map((e) => e.value).toList();
    }

    final cast = (credits['cast'] ?? []) as List;
    final crew = ((credits['crew'] ?? []) as List)
        .where((e) => e['job'] == 'Director')
        .toList();

    return Person(
      id: d['id'] as int,
      name: (d['name'] ?? '') as String,
      profilePath: d['profile_path'] as String?,
      department: (d['known_for_department'] ?? '') as String,
      biography: (d['biography'] ?? '') as String,
      birthday: DateTime.tryParse((d['birthday'] ?? '') as String),
      deathday: DateTime.tryParse((d['deathday'] ?? '') as String),
      place: (d['place_of_birth'] ?? '') as String,
      acting: build(cast),
      directing: build(crew),
    );
  }

  // ---------------- streaming ----------------

  static Future<Map<int, String>>? _logoFuture;

  /// provider id -> logo url
  static Future<Map<int, String>> logos() {
    return _logoFuture ??= TmdbService.raw(
        '/watch/providers/movie', {'watch_region': fallbackRegion}).then((d) {
      final m = <int, String>{};
      for (final p in (d['results'] as List)) {
        final lp = p['logo_path'];
        if (lp != null) {
          m[p['provider_id'] as int] = 'https://image.tmdb.org/t/p/w92$lp';
        }
      }
      return m;
    }).catchError((e) {
      _logoFuture = null;
      return <int, String>{};
    });
  }

  static Future<StreamResult> streaming(int providerId) async {
    Future<List<Movie>> run(String r) async {
      final d = await TmdbService.raw('/discover/movie', {
        'with_watch_providers': '$providerId',
        'watch_region': r,
        'with_watch_monetization_types': 'flatrate',
        'sort_by': 'popularity.desc',
      });
      return (d['results'] as List)
          .map((e) => Movie.fromJson(e))
          .where((m) => m.posterPath != null)
          .toList();
    }

    var list = await run(region);
    if (list.isNotEmpty) return StreamResult(list, region, false);
    list = await run(fallbackRegion);
    return StreamResult(list, fallbackRegion, true);
  }

  static Future<WatchInfo?> watch(int movieId) async {
    final d = await TmdbService.raw('/movie/$movieId/watch/providers');
    final res = (d['results'] ?? {}) as Map;

    List<WatchProvider> pick(Map r, String k) => ((r[k] ?? []) as List)
        .map((p) => WatchProvider(p['provider_name'] ?? '', p['logo_path']))
        .toList();

    for (final reg in [region, fallbackRegion]) {
      final r = res[reg];
      if (r == null) continue;
      final info = WatchInfo(reg, (r as Map)['link'] as String?,
          pick(r, 'flatrate'), pick(r, 'rent'), pick(r, 'buy'));
      if (!info.isEmpty) return info;
    }
    return null;
  }
}