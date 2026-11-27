class Movie {
  final int id;
  final String title;
  final String? posterPath;
  final String? backdropPath;
  final double rating;
  final String overview;
  final List<int> genreIds;
  final String? releaseDate;

  Movie({
    required this.id,
    required this.title,
    this.posterPath,
    this.backdropPath,
    required this.rating,
    required this.overview,
    required this.genreIds,
    this.releaseDate,
  });

  factory Movie.fromJson(Map<String, dynamic> j) => Movie(
        id: j['id'],
        title: j['title'] ?? '',
        posterPath: j['poster_path'],
        backdropPath: j['backdrop_path'],
        rating: (j['vote_average'] ?? 0).toDouble(),
        overview: j['overview'] ?? '',
        genreIds: ((j['genre_ids'] ?? []) as List).cast<int>(),
        releaseDate: (j['release_date'] is String &&
                (j['release_date'] as String).isNotEmpty)
            ? j['release_date']
            : null,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'poster_path': posterPath,
        'backdrop_path': backdropPath,
        'vote_average': rating,
        'overview': overview,
        'genre_ids': genreIds,
        'release_date': releaseDate,
      };

  DateTime? get release =>
      releaseDate == null ? null : DateTime.tryParse(releaseDate!);

  String? get poster => posterPath == null
      ? null
      : 'https://image.tmdb.org/t/p/w500$posterPath';
  String? get posterLarge => posterPath == null
      ? null
      : 'https://image.tmdb.org/t/p/w780$posterPath';
  String? get backdrop => backdropPath == null
      ? null
      : 'https://image.tmdb.org/t/p/w780$backdropPath';
}

class Genre {
  final int id;
  final String name;
  Genre(this.id, this.name);
}

class CastMember {
  final int id;
  final String name;
  final String character;
  final String? profilePath;
  CastMember(this.id, this.name, this.character, this.profilePath);

  String? get photo => profilePath == null
      ? null
      : 'https://image.tmdb.org/t/p/w185$profilePath';
}

class TmdbReview {
  final String author;
  final String content;
  final double? rating;
  TmdbReview(this.author, this.content, this.rating);
}

class MovieDetail {
  final Movie movie;
  final int runtime;
  final String tagline;
  final String releaseDate;
  final List<String> genres;
  final List<CastMember> cast;
  final String? trailerKey;
  final List<Movie> similar;
  final List<TmdbReview> reviews;

  MovieDetail({
    required this.movie,
    required this.runtime,
    required this.tagline,
    required this.releaseDate,
    required this.genres,
    required this.cast,
    required this.trailerKey,
    required this.similar,
    required this.reviews,
  });

  factory MovieDetail.fromJson(Map<String, dynamic> d) {
    final videos = (d['videos']?['results'] ?? []) as List;
    String? trailer;
    for (final v in videos) {
      if (v['site'] == 'YouTube') {
        trailer ??= v['key'];
        if (v['type'] == 'Trailer') {
          trailer = v['key'];
          break;
        }
      }
    }

    return MovieDetail(
      movie: Movie.fromJson(d),
      runtime: (d['runtime'] ?? 0) as int,
      tagline: d['tagline'] ?? '',
      releaseDate: d['release_date'] ?? '',
      genres: ((d['genres'] ?? []) as List)
          .map((g) => g['name'] as String)
          .toList(),
      cast: ((d['credits']?['cast'] ?? []) as List)
          .take(20)
          .map((c) =>
              CastMember(c['id'] ?? 0, c['name'] ?? '', c['character'] ?? '', c['profile_path']))
          .toList(),
      trailerKey: trailer,
      similar: ((d['similar']?['results'] ?? []) as List)
          .map((e) => Movie.fromJson(e))
          .where((m) => m.posterPath != null)
          .toList(),
      reviews: ((d['reviews']?['results'] ?? []) as List)
          .map((r) => TmdbReview(
                r['author'] ?? 'Anonymous',
                r['content'] ?? '',
                (r['author_details']?['rating'] as num?)?.toDouble(),
              ))
          .toList(),
    );
  }
}