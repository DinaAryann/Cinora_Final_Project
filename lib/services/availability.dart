import '../models/movie.dart';
import 'tmdb_service.dart';

enum ShowStatus { nowShowing, comingSoon, comingLater, notInCinemas }

class MovieAvailability {
  final ShowStatus status;
  final DateTime? release;
  final DateTime? salesOpen;
  const MovieAvailability(this.status, {this.release, this.salesOpen});

  bool get bookable =>
      status == ShowStatus.nowShowing || status == ShowStatus.comingSoon;
}

class Availability {
  /// Tickets open this many days before the release date.
  static const preSaleDays = 30;

  static Future<Set<int>>? _ids;

  static Future<Set<int>> _nowPlayingIds() {
    return _ids ??= TmdbService.nowPlaying()
        .then((l) => {for (final m in l) m.id})
        .catchError((e) {
      _ids = null;
      throw e;
    });
  }

  static Future<MovieAvailability> of(Movie m) async {
    final n = DateTime.now();
    final today = DateTime(n.year, n.month, n.day);
    final rel = m.release;
    DateTime? relDay;
    if (rel != null) relDay = DateTime(rel.year, rel.month, rel.day);

    if (relDay != null && relDay.isAfter(today)) {
      final opens = relDay.subtract(const Duration(days: preSaleDays));
      return today.isBefore(opens)
          ? MovieAvailability(ShowStatus.comingLater,
              release: relDay, salesOpen: opens)
          : MovieAvailability(ShowStatus.comingSoon,
              release: relDay, salesOpen: opens);
    }

    try {
      final ids = await _nowPlayingIds();
      if (ids.contains(m.id)) {
        return MovieAvailability(ShowStatus.nowShowing, release: relDay);
      }
    } catch (_) {}

    if (relDay != null && today.difference(relDay).inDays <= 21) {
      return MovieAvailability(ShowStatus.nowShowing, release: relDay);
    }
    return MovieAvailability(ShowStatus.notInCinemas, release: relDay);
  }
}