import 'dart:math';
import '../models/booking_models.dart';
import '../models/movie.dart';
import 'server.dart';

/// Cinemas, menu and showtimes now come from the Cinora server.
/// Everything the screens already call (cinemas, snacks, lineup, forDay ...) works the same.
class CinemaData {
  // Shown only until the first successful load (or when offline).
  static const _fallbackCinemas = [
    Cinema(
      id: 'roxy',
      name: 'Cinora IMAX',
      address: 'Sulaymaniyah, Kurdistan Region',
      phone: '+964 000 000 0000',
      email: 'imax@cinora.example',
      hours: '10:00 AM – 1:00 AM',
      image: 'assets/images/splash_bg.jpg',
      rating: 4.7,
      reviews: '12K',
      distanceKm: 3.2,
      lat: 35.5602,
      lng: 45.4312,
      halls: [Hall('Hall 1', 'Standard', 8, 9, 7.0)],
    ),
    Cinema(
      id: 'cinora',
      name: 'Cinora Grand – Slemani',
      address: 'Sulaymaniyah, Kurdistan Region',
      phone: '+964 000 000 0001',
      email: 'grand@cinora.example',
      hours: '11:00 AM – 12:30 AM',
      image: 'assets/images/cinemas_dark_bg.png',
      rating: 4.5,
      reviews: '8K',
      distanceKm: 5.8,
      lat: 35.5489,
      lng: 45.4478,
      halls: [Hall('Hall A', 'Standard', 8, 10, 6.5)],
    ),
  ];

  static const _fallbackSnacks = [
    SnackItem('pop_s', 'Small Popcorn', 'Popcorn', 3.00, '🍿'),
    SnackItem('pop_m', 'Medium Popcorn', 'Popcorn', 4.00, '🍿'),
    SnackItem('pop_l', 'Large Popcorn', 'Popcorn', 5.00, '🍿'),
    SnackItem('soda', 'Soda', 'Drinks', 2.50, '🥤'),
  ];

  static const _emoji = {
    'pop_s': '🍿', 'pop_m': '🍿', 'pop_l': '🍿', 'pop_c': '🍯',
    'soda': '🥤', 'tea': '🧋', 'water': '💧', 'juice': '🧃',
    'combo1': '🍿', 'combo2': '🍿', 'combo3': '🍿',
  };

  static const _images = {
    'roxy': 'assets/images/splash_bg.jpg',
    'cinora': 'assets/images/cinemas_dark_bg.png',
  };

  static List<Cinema> _cinemas = List<Cinema>.of(_fallbackCinemas);
  static List<SnackItem> _snacks = List<SnackItem>.of(_fallbackSnacks);
  static List<Showtime> _shows = [];
  static DateTime? _loadedAt;
  static Future<void>? _loading;

  static List<Cinema> get cinemas => _cinemas;
  static List<SnackItem> get snacks => _snacks;

  static SnackItem snackById(String id) => snacks.firstWhere((s) => s.id == id);

  // Stable hash (kept for older code)
  static int hash(String s) {
    var h = 7;
    for (final c in s.codeUnits) {
      h = (h * 31 + c) & 0x7fffffff;
    }
    return h;
  }

  static String seatName(int row, int col) => '${String.fromCharCode(65 + row)}$col';

  // ---------------- loading from the server ----------------
  static List<Map<String, dynamic>> _rows(dynamic r) =>
      List<Map<String, dynamic>>.from(r as List);

  /// Loads cinemas, halls, menu and the next 5 weeks of showtimes. Never throws.
  static Future<void> load() {
    return _loading ??= _doLoad().whenComplete(() => _loading = null);
  }

  static Future<void> ensureFresh() async {
    final t = _loadedAt;
    if (t == null || DateTime.now().difference(t).inSeconds > 45) await load();
  }

  static Future<void> _doLoad() async {
    try {
      final cRows = _rows(await sb.from('cinemas').select().eq('active', true).order('name'));
      final hRows = _rows(await sb.from('halls').select().eq('active', true).order('name'));
      final sRows = _rows(await sb.from('snacks').select().eq('available', true).order('sort'));

      final hallsByCinema = <String, List<Hall>>{};
      final hallRowById = <String, Map<String, dynamic>>{};
      for (final h in hRows) {
        hallRowById['${h['id']}'] = h;
        hallsByCinema.putIfAbsent('${h['cinema_id']}', () => []).add(Hall(
            '${h['name']}',
            '${h['type']}',
            (h['seat_rows'] as num).toInt(),
            (h['seat_cols'] as num).toInt(),
            (h['price'] as num).toDouble()));
      }

      final cinemas = <Cinema>[
        for (final c in cRows)
          Cinema(
            id: '${c['id']}',
            name: '${c['name']}',
            address: '${c['address']}',
            phone: '${c['phone']}',
            email: '${c['email']}',
            hours: '${c['hours']}',
            image: _images['${c['id']}'] ?? 'assets/images/splash_bg.jpg',
            rating: (c['rating'] as num?)?.toDouble() ?? 0,
            reviews: '${c['reviews']}',
            distanceKm: (c['distance_km'] as num?)?.toDouble() ?? 0,
            lat: (c['lat'] as num?)?.toDouble() ?? 35.5558,
            lng: (c['lng'] as num?)?.toDouble() ?? 45.4351,
            halls: hallsByCinema['${c['id']}'] ?? const [],
          ),
      ];
      final byId = {for (final c in cinemas) c.id: c};

      final snacks = <SnackItem>[
        for (final s in sRows)
          SnackItem(
            '${s['id']}',
            '${s['name']}',
            '${s['category']}',
            (s['price'] as num).toDouble(),
            _emoji['${s['id']}'] ?? '🍿',
            '${s['description']}'.isEmpty ? null : '${s['description']}',
          ),
      ];

      final from = DateTime.now().toUtc().subtract(const Duration(hours: 1));
      final to = from.add(const Duration(days: 35));
      final showRows = <Map<String, dynamic>>[];
      for (var off = 0;; off += 1000) {
        final r = _rows(await sb
            .from('showtimes')
            .select(
                'id,cinema_id,hall_id,movie_id,starts_at,price,movies(id,title,poster_path,rating,overview,genre_ids,release_date)')
            .eq('status', 'scheduled')
            .gte('starts_at', from.toIso8601String())
            .lt('starts_at', to.toIso8601String())
            .order('starts_at')
            .range(off, off + 999));
        showRows.addAll(r);
        if (r.length < 1000) break;
      }

      final movies = <int, Movie>{};
      final shows = <Showtime>[];
      for (final r in showRows) {
        final c = byId['${r['cinema_id']}'];
        final h = hallRowById['${r['hall_id']}'];
        final mv = r['movies'];
        if (c == null || h == null || mv is! Map) continue;
        final mid = (mv['id'] as num).toInt();
        final movie = movies.putIfAbsent(
          mid,
          () => Movie(
            id: mid,
            title: '${mv['title']}',
            posterPath: mv['poster_path'] as String?,
            backdropPath: null,
            rating: (mv['rating'] as num?)?.toDouble() ?? 0,
            overview: '${mv['overview'] ?? ''}',
            genreIds: ((mv['genre_ids'] as List?) ?? [])
                .map((e) => (e as num).toInt())
                .toList(),
            releaseDate: mv['release_date'] as String?,
          ),
        );
        shows.add(Showtime(
          id: '${r['id']}',
          cinema: c,
          hall: Hall('${h['name']}', '${h['type']}', (h['seat_rows'] as num).toInt(),
              (h['seat_cols'] as num).toInt(), (r['price'] as num).toDouble()),
          movie: movie,
          start: DateTime.parse('${r['starts_at']}').toLocal(),
        ));
      }

      if (cinemas.isNotEmpty) _cinemas = cinemas;
      if (snacks.isNotEmpty) _snacks = snacks;
      _shows = shows;
      _loadedAt = DateTime.now();
    } catch (_) {
      // offline or server problem: keep what we have
    }
  }

  // ---------------- what the screens ask for ----------------
  /// Movies this cinema has showtimes for, soonest first.
  static Future<List<Movie>> lineup(Cinema c) async {
    await ensureFresh();
    final seen = <int>{};
    final out = <Movie>[];
    for (final s in _shows) {
      if (s.cinema.id == c.id && seen.add(s.movie.id)) out.add(s.movie);
    }
    return out;
  }

  /// Showtimes of one movie at one cinema on one day.
  static List<Showtime> forDay(Cinema c, Movie m, DateTime day, {bool admin = false}) {
    final out = _shows
        .where((s) =>
            s.cinema.id == c.id &&
            s.movie.id == m.id &&
            s.start.year == day.year &&
            s.start.month == day.month &&
            s.start.day == day.day)
        .toList()
      ..sort((a, b) => a.start.compareTo(b.start));
    return out;
  }

  /// Seats taken now come from the server (see DbService.bookedSeats).
  static Set<String> randomOccupied(Showtime s) => <String>{};
}

class BookingDraft {
  final Showtime showtime;
  final List<String> seats;
  String contactName = '';
  String contactPhone = '';
  final Map<String, String> holders = {};
  final Map<String, int> cart = {};
  int pointsUsed = 0;
  double discount = 0;

  BookingDraft(this.showtime, this.seats);

  static const double feePerTicket = 0.50;
  static const int pointsPerDollar = 20;

  double get ticketsTotal => seats.length * showtime.hall.price;
  double get snacksTotal => cart.entries.fold(
      0.0, (sum, e) => sum + e.value * CinemaData.snackById(e.key).price);
  double get fee => seats.length * feePerTicket;
  double get total => ticketsTotal + snacksTotal + fee - discount;
  int get snackCount => cart.values.fold(0, (a, b) => a + b);
  int get pointsEarned => total.floor() + 10;

  /// Uses as many points as needed to cover the snacks (20 pts = $1).
  void applyPoints(int balance) {
    final byBalance = balance / pointsPerDollar;
    final d = byBalance < snacksTotal ? byBalance : snacksTotal;
    discount = (d * 100).floor() / 100;
    pointsUsed = discount <= 0
        ? 0
        : min(balance, ((discount * pointsPerDollar) - 1e-9).ceil());
  }

  void clearPoints() {
    discount = 0;
    pointsUsed = 0;
  }
}
