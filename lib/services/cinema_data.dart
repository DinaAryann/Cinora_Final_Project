import 'dart:math';
import '../models/booking_models.dart';
import '../models/movie.dart';
import 'admin_data.dart';
import 'tmdb_service.dart';

class CinemaData {
  // Sample cinemas. Replace names, phone numbers and prices with real ones.
  static const _baseCinemas = [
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
      halls: [
        Hall('Hall 1', 'Standard', 8, 9, 7.0),
        Hall('Hall 2', 'Dolby', 8, 10, 8.0),
        Hall('VIP Hall', 'VIP', 5, 6, 12.0),
      ],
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
      halls: [
        Hall('Hall A', 'Standard', 8, 10, 6.5),
        Hall('Hall B', 'IMAX', 7, 9, 9.0),
        Hall('Gold Class', 'VIP', 5, 6, 13.0),
      ],
    ),
  ];

  static List<Cinema> get cinemas => _baseCinemas;

  static const snacks = [
    SnackItem('pop_s', 'Small Popcorn', 'Popcorn', 4.00, '🍿'),
    SnackItem('pop_m', 'Medium Popcorn', 'Popcorn', 5.00, '🍿'),
    SnackItem('pop_l', 'Large Popcorn', 'Popcorn', 6.50, '🍿'),
    SnackItem('pop_c', 'Caramel Popcorn', 'Popcorn', 6.00, '🍯'),
    SnackItem('soda', 'Soda', 'Drinks', 2.50, '🥤'),
    SnackItem('tea', 'Iced Tea', 'Drinks', 3.00, '🧋'),
    SnackItem('water', 'Water', 'Drinks', 1.50, '💧'),
    SnackItem('juice', 'Fresh Juice', 'Drinks', 3.50, '🧃'),
    SnackItem('combo1', 'Solo Combo', 'Combos', 6.50, '🍿', 'Medium popcorn + soda'),
    SnackItem('combo2', 'Date Combo', 'Combos', 10.50, '🍿', 'Large popcorn + 2 sodas'),
    SnackItem('combo3', 'Family Combo', 'Combos', 16.00, '🍿', '2 large popcorn + 4 drinks'),
  ];

  static SnackItem snackById(String id) =>
      snacks.firstWhere((s) => s.id == id);

  static const _baseSlots = [780, 960, 1140, 1320]; // 1PM 4PM 7PM 10PM

  // Stable hash (same result on every run)
  static int hash(String s) {
    var h = 7;
    for (final c in s.codeUnits) {
      h = (h * 31 + c) & 0x7fffffff;
    }
    return h;
  }

  static String seatName(int row, int col) =>
      '${String.fromCharCode(65 + row)}$col';

  static String _ymd(DateTime d) =>
      '${d.year}${d.month.toString().padLeft(2, '0')}${d.day.toString().padLeft(2, '0')}';

  static Future<List<Movie>>? _now;
  static Future<List<Movie>> _nowPlaying() {
    return _now ??= TmdbService.nowPlaying().catchError((e) {
      _now = null;
      throw e;
    });
  }

  /// Movies this cinema is showing this week (plus ones an admin added).
  static Future<List<Movie>> lineup(Cinema c) async {
    final all = await _nowPlaying();
    final base = <Movie>[];
    if (all.isNotEmpty) {
      final k = cinemas.indexWhere((x) => x.id == c.id);
      final start = (k * 5) % all.length;
      final rotated = [...all.sublist(start), ...all.sublist(0, start)];
      base.addAll(rotated.take(9));
    }
    final ids = base.map((m) => m.id).toSet();
    for (final m in AdminData.instance.extraMovies(c)) {
      if (ids.add(m.id)) base.add(m);
    }
    return base;
  }

  /// Showtimes of one movie at one cinema on one day.
  /// [admin] true also returns cancelled showtimes.
  static List<Showtime> forDay(Cinema c, Movie m, DateTime day,
      {bool admin = false}) {
    final d = DateTime(day.year, day.month, day.day);
    final rel = m.release;
    final released =
        rel == null || !d.isBefore(DateTime(rel.year, rel.month, rel.day));
    final out = <Showtime>[];
    if (released) {
      final r = Random(hash('${c.id}_${m.id}_${_ymd(d)}'));
      final slots = List<int>.of(_baseSlots)..shuffle(r);
      final count = 2 + r.nextInt(2);
      final picked = slots.take(count).toList()..sort();
      for (final mins in picked) {
        final id = '${c.id}_${m.id}_${_ymd(d)}_$mins';
        final hall = c.halls[hash(id) % c.halls.length];
        out.add(Showtime(
          id: id,
          cinema: c,
          hall: hall,
          movie: m,
          start: d.add(Duration(minutes: mins)),
        ));
      }
    }
    out.addAll(AdminData.instance.extraShowtimes(c, m, d));

    final result = <Showtime>[];
    for (final s in out) {
      if (!admin && AdminData.instance.isCancelled(s.id)) continue;
      final p = AdminData.instance.priceOverride(s.id);
      result.add(p == null
          ? s
          : Showtime(
              id: s.id,
              cinema: s.cinema,
              hall: Hall(s.hall.name, s.hall.type, s.hall.rows, s.hall.cols, p),
              movie: s.movie,
              start: s.start,
            ));
    }
    result.sort((a, b) => a.start.compareTo(b.start));
    return result;
  }

  /// Seats that are already taken for a showtime (random but stable).
  static Set<String> randomOccupied(Showtime s) {
    final r = Random(hash('occ_${s.id}'));
    final h = s.hall;
    final rate = h.type == 'VIP' ? 0.25 : 0.20 + r.nextDouble() * 0.25;
    final out = <String>{};
    for (var i = 0; i < h.rows; i++) {
      for (var j = 1; j <= h.cols; j++) {
        if (r.nextDouble() < rate) out.add(seatName(i, j));
      }
    }
    return out;
  }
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