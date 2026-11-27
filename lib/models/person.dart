import 'movie.dart';

class PersonBrief {
  final int id;
  final String name;
  final String? profilePath;
  final String department;
  final List<String> knownFor;
  PersonBrief({
    required this.id,
    required this.name,
    required this.profilePath,
    required this.department,
    required this.knownFor,
  });

  String? get photo => profilePath == null
      ? null
      : 'https://image.tmdb.org/t/p/w185$profilePath';
}

class Person {
  final int id;
  final String name;
  final String? profilePath;
  final String department;
  final String biography;
  final DateTime? birthday;
  final DateTime? deathday;
  final String place;
  final List<Movie> acting;
  final List<Movie> directing;

  Person({
    required this.id,
    required this.name,
    required this.profilePath,
    required this.department,
    required this.biography,
    required this.birthday,
    required this.deathday,
    required this.place,
    required this.acting,
    required this.directing,
  });

  String? get photo => profilePath == null
      ? null
      : 'https://image.tmdb.org/t/p/w500$profilePath';

  int? get age {
    final b = birthday;
    if (b == null) return null;
    final end = deathday ?? DateTime.now();
    var a = end.year - b.year;
    if (end.month < b.month || (end.month == b.month && end.day < b.day)) {
      a--;
    }
    return a;
  }
}