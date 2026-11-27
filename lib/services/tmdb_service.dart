import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/movie.dart';

class TmdbService {
  static const _key = '9566348bf0a62cbd5a4a18c82a7abbc0';
  static const _base = 'https://api.themoviedb.org/3';

  static Future<Map<String, dynamic>> _get(String path,
      [Map<String, String> params = const {}]) async {
    final uri = Uri.parse('$_base$path').replace(queryParameters: {
      'api_key': _key,
      'language': 'en-US',
      ...params,
    });

    final res = await http.get(uri);
    if (res.statusCode != 200) {
      throw Exception('TMDB error ${res.statusCode}');
    }
    return json.decode(res.body) as Map<String, dynamic>;
  }

  static List<Movie> _movies(Map<String, dynamic> d) => (d['results'] as List)
      .map((e) => Movie.fromJson(e))
      .where((m) => m.posterPath != null)
      .toList();

  static Future<List<Movie>> nowPlaying() async =>
      _movies(await _get('/movie/now_playing'));

  static Future<List<Movie>> popular() async =>
      _movies(await _get('/movie/popular'));

  static Future<List<Movie>> topRated() async =>
      _movies(await _get('/movie/top_rated'));

  static Future<List<Movie>> trending() async =>
      _movies(await _get('/trending/movie/week'));

  static Future<List<Movie>> byGenre(int genreId) async => _movies(await _get(
      '/discover/movie',
      {'with_genres': '$genreId', 'sort_by': 'popularity.desc'}));

  /// Several genres: any of them (default) or all of them.
  static Future<List<Movie>> byGenres(List<int> ids, {bool all = false}) async =>
      _movies(await _get('/discover/movie', {
        'with_genres': ids.join(all ? ',' : '|'),
        'sort_by': 'popularity.desc',
        'vote_count.gte': '300',
      }));

  static Future<List<Movie>> byLanguage(String lang) async =>
      _movies(await _get('/discover/movie', {
        'with_original_language': lang,
        'sort_by': 'popularity.desc',
      }));

  static Future<List<Movie>> search(String q) async =>
      _movies(await _get('/search/movie', {'query': q}));

  static Future<List<Genre>> genres() async {
    final d = await _get('/genre/movie/list');
    return (d['genres'] as List)
        .map((g) => Genre(g['id'], g['name']))
        .toList();
  }

  static Future<MovieDetail> details(int id) async {
    final d = await _get('/movie/$id',
        {'append_to_response': 'credits,videos,similar,reviews'});
    return MovieDetail.fromJson(d);
  }

  static Future<List<Movie>> recommendations(int id) async =>
      _movies(await _get('/movie/$id/recommendations'));

  /// Movies that have not been released yet, soonest first.
  static Future<List<Movie>> upcoming() async {
    final a = _get('/movie/upcoming');
    final b = _get('/movie/upcoming', {'page': '2'});
    final n = DateTime.now();
    final today = DateTime(n.year, n.month, n.day);
    final seen = <int>{};
    final all = [..._movies(await a), ..._movies(await b)]
        .where((m) => seen.add(m.id))
        .where((m) {
      final r = m.release;
      return r != null && !r.isBefore(today);
    }).toList()
      ..sort((x, y) => x.release!.compareTo(y.release!));
    return all;
  }

  /// Live filtering for the Discover screen.
  static Future<List<Movie>> discover({
    int? genre,
    int? year,
    double minRating = 0,
    String sort = 'popularity.desc',
    int page = 1,
  }) async {
    final n = DateTime.now();
    final today =
        '${n.year}-${n.month.toString().padLeft(2, '0')}-${n.day.toString().padLeft(2, '0')}';
    final params = <String, String>{
      'sort_by': sort,
      'page': '$page',
      'include_adult': 'false',
      'vote_count.gte': sort.startsWith('vote_average') ? '300' : '50',
    };
    if (genre != null) params['with_genres'] = '$genre';
    if (year != null) params['primary_release_year'] = '$year';
    if (minRating > 0) params['vote_average.gte'] = '$minRating';
    if (sort.startsWith('primary_release_date')) {
      params['primary_release_date.lte'] = today;
    }
    return _movies(await _get('/discover/movie', params));
  }

  /// A shuffled mix for Swipe and Surprise.
  static Future<List<Movie>> pool() async {
    final r = await Future.wait([popular(), topRated(), nowPlaying(), trending()]);
    final seen = <int>{};
    final all = [for (final l in r) ...l].where((m) => seen.add(m.id)).toList()
      ..shuffle();
    return all;
  }

  /// Games: up to 6 cast members with photos for a movie.
  static Future<List<Map<String, dynamic>>> castWithPhotos(int movieId) async {
    final d = await _get('/movie/$movieId/credits');
    return (d['cast'] as List)
        .where((c) => c['profile_path'] != null)
        .take(6)
        .map<Map<String, dynamic>>((c) => {
              'id': c['id'],
              'name': c['name'],
              'photo': 'https://image.tmdb.org/t/p/w500${c['profile_path']}',
            })
        .toList();
  }

  /// Games: ids of all movies an actor has been in.
  static Future<Set<int>> personMovieIds(int personId) async {
    final d = await _get('/person/$personId/movie_credits');
    return {for (final c in (d['cast'] as List)) c['id'] as int};
  }
  
  /// Most loved by fans: very high rating AND lots of votes.
  static Future<List<Movie>> fanFavorites() async =>
      _movies(await _get('/discover/movie', {
        'sort_by': 'vote_average.desc',
        'vote_count.gte': '8000',
        'include_adult': 'false',
      }));
      
  /// Lets other services reuse the same key and base URL.
  static Future<Map<String, dynamic>> raw(String path,
          [Map<String, String> params = const {}]) =>
      _get(path, params);
}