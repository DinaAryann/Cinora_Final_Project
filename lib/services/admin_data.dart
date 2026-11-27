import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as pth;
import 'package:sqflite/sqflite.dart';
import '../models/booking_models.dart';
import '../models/movie.dart';
import 'user_session.dart';

class ExtraShowtime {
  final String id;
  final String cinemaId;
  final String hallName;
  final int movieId;
  final String movieTitle;
  final String? posterPath;
  final double rating;
  final String overview;
  final List<int> genreIds;
  final String? releaseDate;
  final DateTime start;
  final double price;

  const ExtraShowtime({
    required this.id,
    required this.cinemaId,
    required this.hallName,
    required this.movieId,
    required this.movieTitle,
    required this.posterPath,
    required this.rating,
    required this.overview,
    required this.genreIds,
    required this.releaseDate,
    required this.start,
    required this.price,
  });

  Map<String, Object?> toMap() => {
        'id': id,
        'cinema_id': cinemaId,
        'hall_name': hallName,
        'movie_id': movieId,
        'movie_title': movieTitle,
        'poster_path': posterPath,
        'rating': rating,
        'overview': overview,
        'genre_ids': genreIds.join(','),
        'release_date': releaseDate,
        'start': start.toIso8601String(),
        'price': price,
      };

  factory ExtraShowtime.fromMap(Map<String, Object?> r) => ExtraShowtime(
        id: r['id'] as String,
        cinemaId: r['cinema_id'] as String,
        hallName: r['hall_name'] as String,
        movieId: r['movie_id'] as int,
        movieTitle: r['movie_title'] as String,
        posterPath: r['poster_path'] as String?,
        rating: (r['rating'] as num).toDouble(),
        overview: r['overview'] as String,
        genreIds: (r['genre_ids'] as String)
            .split(',')
            .where((e) => e.isNotEmpty)
            .map(int.parse)
            .toList(),
        releaseDate: r['release_date'] as String?,
        start: DateTime.parse(r['start'] as String),
        price: (r['price'] as num).toDouble(),
      );

  Movie toMovie() => Movie(
        id: movieId,
        title: movieTitle,
        posterPath: posterPath,
        rating: rating,
        overview: overview,
        genreIds: genreIds,
        releaseDate: releaseDate,
      );
}

class Notice {
  final int id;
  final String? email; // null = sent to everyone
  final String title;
  final String body;
  final DateTime at;
  const Notice(this.id, this.email, this.title, this.body, this.at);
  bool get broadcast => email == null;
}

class AuditEntry {
  final DateTime at;
  final String actor;
  final String role;
  final String action;
  final String detail;
  const AuditEntry(this.at, this.actor, this.role, this.action, this.detail);
}

class AdminData extends ChangeNotifier {
  AdminData._();
  static final AdminData instance = AdminData._();

  Database? _db;
  final Set<String> _cancelled = {};
  final Map<String, double> _prices = {};
  final Set<String> _checkedIn = {};
  final List<ExtraShowtime> extras = [];

  Future<Database> get _database async {
    if (_db != null) return _db!;
    final path = pth.join(await getDatabasesPath(), 'cinora_admin.db');
    _db = await openDatabase(
      path,
      version: 1,
      onCreate: (d, v) async {
        await d.execute('''CREATE TABLE overrides (
          showtime_id TEXT PRIMARY KEY,
          cancelled INTEGER NOT NULL DEFAULT 0,
          price REAL)''');
        await d.execute('''CREATE TABLE extras (
          id TEXT PRIMARY KEY,
          cinema_id TEXT NOT NULL,
          hall_name TEXT NOT NULL,
          movie_id INTEGER NOT NULL,
          movie_title TEXT NOT NULL,
          poster_path TEXT,
          rating REAL NOT NULL,
          overview TEXT NOT NULL,
          genre_ids TEXT NOT NULL,
          release_date TEXT,
          start TEXT NOT NULL,
          price REAL NOT NULL)''');
        await d.execute('''CREATE TABLE checkins (
          code TEXT PRIMARY KEY,
          at TEXT NOT NULL,
          by TEXT NOT NULL)''');
        await d.execute('''CREATE TABLE notices (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          email TEXT,
          title TEXT NOT NULL,
          body TEXT NOT NULL,
          at TEXT NOT NULL)''');
        await d.execute('''CREATE TABLE audit (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          at TEXT NOT NULL,
          actor TEXT NOT NULL,
          role TEXT NOT NULL,
          action TEXT NOT NULL,
          detail TEXT NOT NULL)''');
      },
    );
    return _db!;
  }

  Future<void> load() async {
    final d = await _database;
    _cancelled.clear();
    _prices.clear();
    _checkedIn.clear();
    extras.clear();
    for (final r in await d.query('overrides')) {
      final id = r['showtime_id'] as String;
      if ((r['cancelled'] as int) == 1) _cancelled.add(id);
      final p = r['price'];
      if (p != null) _prices[id] = (p as num).toDouble();
    }
    for (final r in await d.query('extras')) {
      extras.add(ExtraShowtime.fromMap(r));
    }
    for (final r in await d.query('checkins', columns: ['code'])) {
      _checkedIn.add(r['code'] as String);
    }
    notifyListeners();
  }

  // ---------- read (used by the customer side too) ----------

  bool isCancelled(String showtimeId) => _cancelled.contains(showtimeId);
  double? priceOverride(String showtimeId) => _prices[showtimeId];
  bool isCheckedIn(String code) => _checkedIn.contains(code);

  List<Movie> extraMovies(Cinema c) {
    final seen = <int>{};
    final out = <Movie>[];
    for (final e in extras) {
      if (e.cinemaId == c.id && seen.add(e.movieId)) out.add(e.toMovie());
    }
    return out;
  }

  List<Showtime> extraShowtimes(Cinema c, Movie m, DateTime day) {
    final out = <Showtime>[];
    for (final e in extras) {
      if (e.cinemaId != c.id || e.movieId != m.id) continue;
      final s = e.start;
      if (s.year != day.year || s.month != day.month || s.day != day.day) {
        continue;
      }
      final base = c.halls.firstWhere((h) => h.name == e.hallName,
          orElse: () => c.halls.first);
      out.add(Showtime(
        id: e.id,
        cinema: c,
        hall: Hall(base.name, base.type, base.rows, base.cols, e.price),
        movie: m,
        start: s,
      ));
    }
    return out;
  }

  // ---------- write ----------

  Future<void> _saveOverride(String id) async {
    final d = await _database;
    await d.insert(
      'overrides',
      {
        'showtime_id': id,
        'cancelled': _cancelled.contains(id) ? 1 : 0,
        'price': _prices[id],
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> setCancelled(String id, bool v) async {
    if (v) {
      _cancelled.add(id);
    } else {
      _cancelled.remove(id);
    }
    await _saveOverride(id);
    notifyListeners();
  }

  Future<void> setPrice(String id, double? p) async {
    if (p == null) {
      _prices.remove(id);
    } else {
      _prices[id] = p;
    }
    await _saveOverride(id);
    notifyListeners();
  }

  Future<void> addExtra(ExtraShowtime e) async {
    final d = await _database;
    await d.insert('extras', e.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace);
    extras.removeWhere((x) => x.id == e.id);
    extras.add(e);
    notifyListeners();
  }

  Future<void> checkIn(String code, String by) async {
    final d = await _database;
    await d.insert(
      'checkins',
      {'code': code, 'at': DateTime.now().toIso8601String(), 'by': by},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    _checkedIn.add(code);
    notifyListeners();
  }

  // ---------- notices to customers ----------

  Future<void> notify(
      {String? email, required String title, required String body}) async {
    final d = await _database;
    await d.insert('notices', {
      'email': email?.toLowerCase(),
      'title': title,
      'body': body,
      'at': DateTime.now().toIso8601String(),
    });
  }

  Future<List<Notice>> noticesFor(String email) async {
    final d = await _database;
    final rows = await d.query('notices',
        where: 'email IS NULL OR email = ?',
        whereArgs: [email.toLowerCase()],
        orderBy: 'at DESC',
        limit: 30);
    return [
      for (final r in rows)
        Notice(r['id'] as int, r['email'] as String?, r['title'] as String,
            r['body'] as String, DateTime.parse(r['at'] as String))
    ];
  }

  // ---------- audit log ----------

  Future<void> log(String action, String detail) async {
    final d = await _database;
    await d.insert('audit', {
      'at': DateTime.now().toIso8601String(),
      'actor': UserSession.email.isEmpty ? 'system' : UserSession.email,
      'role': UserSession.role,
      'action': action,
      'detail': detail,
    });
  }

  Future<List<AuditEntry>> auditLog({int limit = 100}) async {
    final d = await _database;
    final rows = await d.query('audit', orderBy: 'id DESC', limit: limit);
    return [
      for (final r in rows)
        AuditEntry(
          DateTime.parse(r['at'] as String),
          r['actor'] as String,
          r['role'] as String,
          r['action'] as String,
          r['detail'] as String,
        )
    ];
  }
}