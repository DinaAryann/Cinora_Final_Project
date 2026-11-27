import 'dart:math';
import 'package:sqflite/sqflite.dart';
import '../models/booking_models.dart';
import '../models/movie.dart';
import 'admin_data.dart';
import 'auth_service.dart';
import 'cinema_data.dart';
import 'db_service.dart';
import 'user_session.dart';

class DayStat {
  final DateTime day;
  final double revenue;
  final int tickets;
  const DayStat(this.day, this.revenue, this.tickets);
}

class MovieStat {
  final String title;
  final String? poster;
  final int tickets;
  final double revenue;
  const MovieStat(this.title, this.poster, this.tickets, this.revenue);
}

class CinemaStat {
  final String name;
  final double revenue;
  final int tickets;
  const CinemaStat(this.name, this.revenue, this.tickets);
}

class ShowRow {
  final Showtime show;
  final int booked; // real online bookings (seats)
  final int sold; // online + simulated walk-in seats
  final int capacity;
  final bool cancelled;
  const ShowRow({
    required this.show,
    required this.booked,
    required this.sold,
    required this.capacity,
    required this.cancelled,
  });
  double get occupancy => capacity == 0 ? 0 : sold / capacity;
}

class Dashboard {
  final double revenueToday;
  final double revenueYesterday;
  final double snacksToday;
  final double revenueTotal;
  final int ticketsToday;
  final int bookingsToday;
  final int preOrdersToday;
  final int ticketsTotal;
  final int bookingsTotal;
  final int customers;
  final double occupancy;
  final List<DayStat> last7;
  final List<MovieStat> topMovies;
  final List<CinemaStat> byCinema;
  final List<ShowRow> shows;
  const Dashboard({
    required this.revenueToday,
    required this.revenueYesterday,
    required this.snacksToday,
    required this.revenueTotal,
    required this.ticketsToday,
    required this.bookingsToday,
    required this.preOrdersToday,
    required this.ticketsTotal,
    required this.bookingsTotal,
    required this.customers,
    required this.occupancy,
    required this.last7,
    required this.topMovies,
    required this.byCinema,
    required this.shows,
  });
}

enum CheckStatus { ok, already, notFound, wrongCinema, tooEarly, expired }

class CheckResult {
  final CheckStatus status;
  final Booking? booking;
  const CheckResult(this.status, [this.booking]);

  bool get canForce =>
      status == CheckStatus.tooEarly || status == CheckStatus.expired;

  String get message => switch (status) {
        CheckStatus.ok => 'Checked in.',
        CheckStatus.already => 'This ticket was already checked in.',
        CheckStatus.notFound => 'No ticket found with this code.',
        CheckStatus.wrongCinema => 'This ticket is for another cinema.',
        CheckStatus.tooEarly => 'Too early. Entry opens 2 hours before the show.',
        CheckStatus.expired =>
          'Entry is closed. The show started more than 30 minutes ago.',
      };
}

class AdminOps {
  static bool _same(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  // ---------------- dashboard ----------------

  static Future<Dashboard> dashboard(Cinema? cinema) async {
    final all = await DbService.instance.allBookings(cinemaId: cinema?.id);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final days = <DateTime>[
      for (var i = 6; i >= 0; i--) today.subtract(Duration(days: i))
    ];

    double revToday = 0, revYest = 0, snacksToday = 0, revTotal = 0;
    var ticketsToday = 0, bookingsToday = 0, preOrders = 0, ticketsTotal = 0;
    final dayRev = List<double>.filled(7, 0);
    final dayTix = List<int>.filled(7, 0);
    final movieTix = <String, int>{};
    final movieRev = <String, double>{};
    final moviePoster = <String, String?>{};
    final cinRev = <String, double>{};
    final cinTix = <String, int>{};

    for (final b in all) {
      revTotal += b.total;
      ticketsTotal += b.seats.length;
      cinRev[b.cinemaName] = (cinRev[b.cinemaName] ?? 0) + b.total;
      cinTix[b.cinemaName] = (cinTix[b.cinemaName] ?? 0) + b.seats.length;
      final c = b.createdAt;
      if (_same(c, today)) {
        revToday += b.total;
        snacksToday += b.snacksTotal;
        ticketsToday += b.seats.length;
        bookingsToday++;
      }
      if (_same(c, yesterday)) revYest += b.total;
      for (var i = 0; i < 7; i++) {
        if (_same(c, days[i])) {
          dayRev[i] += b.total;
          dayTix[i] += b.seats.length;
        }
      }
      if (!c.isBefore(days.first)) {
        movieTix[b.movieTitle] = (movieTix[b.movieTitle] ?? 0) + b.seats.length;
        movieRev[b.movieTitle] = (movieRev[b.movieTitle] ?? 0) + b.total;
        moviePoster[b.movieTitle] = b.poster;
      }
      if (_same(b.start, today) && b.snacksTotal > 0) preOrders++;
    }

    final top = movieTix.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final byCinema = cinRev.entries
        .map((e) => CinemaStat(e.key, e.value, cinTix[e.key] ?? 0))
        .toList()
      ..sort((a, b) => b.revenue.compareTo(a.revenue));

    var shows = <ShowRow>[];
    if (cinema != null) shows = await showsFor(cinema, today);
    final live = shows.where((s) => !s.cancelled).toList();
    final occ = live.isEmpty
        ? 0.0
        : live.fold<double>(0, (a, s) => a + s.occupancy) / live.length;

    var customers = 0;
    if (cinema == null) {
      customers = (await AuthService.instance.allUsers())
          .where((u) => u.role == 'customer')
          .length;
    }

    return Dashboard(
      revenueToday: revToday,
      revenueYesterday: revYest,
      snacksToday: snacksToday,
      revenueTotal: revTotal,
      ticketsToday: ticketsToday,
      bookingsToday: bookingsToday,
      preOrdersToday: preOrders,
      ticketsTotal: ticketsTotal,
      bookingsTotal: all.length,
      customers: customers,
      occupancy: occ,
      last7: [
        for (var i = 0; i < 7; i++) DayStat(days[i], dayRev[i], dayTix[i])
      ],
      topMovies: [
        for (final e in top.take(5))
          MovieStat(e.key, moviePoster[e.key], e.value, movieRev[e.key] ?? 0)
      ],
      byCinema: byCinema,
      shows: shows,
    );
  }

  // ---------------- showtimes ----------------

  /// Every showtime of a cinema on a day, including cancelled ones.
  static Future<List<ShowRow>> showsFor(Cinema c, DateTime day) async {
    List<Movie> movies;
    try {
      movies = await CinemaData.lineup(c);
    } catch (_) {
      movies = AdminData.instance.extraMovies(c);
    }
    final rows = <ShowRow>[];
    for (final m in movies) {
      for (final s in CinemaData.forDay(c, m, day, admin: true)) {
        final booked = await DbService.instance.bookedSeats(s.id);
        final all = {...CinemaData.randomOccupied(s), ...booked};
        rows.add(ShowRow(
          show: s,
          booked: booked.length,
          sold: all.length,
          capacity: s.hall.rows * s.hall.cols,
          cancelled: AdminData.instance.isCancelled(s.id),
        ));
      }
    }
    rows.sort((a, b) => a.show.start.compareTo(b.show.start));
    return rows;
  }

  static Future<int> bookingsOnShow(String showtimeId) async {
    final d = await DbService.instance.db;
    final r = await d.rawQuery(
        'SELECT COUNT(*) FROM bookings WHERE showtime_id = ?', [showtimeId]);
    return Sqflite.firstIntValue(r) ?? 0;
  }

  /// Cancels the show, refunds every booking and tells the customers.
  static Future<int> cancelShowtime(Showtime s) async {
    final d = await DbService.instance.db;
    final rows =
        await d.query('bookings', where: 'showtime_id = ?', whereArgs: [s.id]);
    for (final r in rows) {
      final email = r['user_email'] as String;
      await DbService.instance.cancel(r['id'] as int);
      if (email != 'demo@cinora.app') {
        await AdminData.instance.notify(
          email: email,
          title: 'Show cancelled',
          body:
              '${s.movie.title} on ${fmtDay(s.start)} at ${fmtTime(s.start)} was cancelled by the cinema. Your booking ${r['code']} was refunded in full.',
        );
      }
    }
    await AdminData.instance.setCancelled(s.id, true);
    await AdminData.instance.log('Cancelled showtime',
        '${s.movie.title} • ${s.cinema.name} • ${fmtDay(s.start)} ${fmtTime(s.start)} (${rows.length} bookings refunded)');
    return rows.length;
  }

  // ---------------- bookings ----------------

  static Future<void> cancelBooking(Booking b) async {
    final d = await DbService.instance.db;
    final rows = await d.query('bookings',
        columns: ['user_email'], where: 'id = ?', whereArgs: [b.id]);
    final email = rows.isEmpty ? '' : rows.first['user_email'] as String;
    await DbService.instance.cancel(b.id);
    if (email.isNotEmpty && email != 'demo@cinora.app') {
      await AdminData.instance.notify(
        email: email,
        title: 'Booking cancelled',
        body:
            'Your booking ${b.code} for ${b.movieTitle} was cancelled by the cinema and refunded.',
      );
    }
    await AdminData.instance.log(
        'Cancelled booking', '${b.code} • ${b.movieTitle} • ${money(b.total)} refunded');
  }

  static Future<CheckResult> checkIn(String code, {bool force = false}) async {
    final c = code.trim().toUpperCase();
    final b = await DbService.instance.bookingByCode(c);
    if (b == null) return const CheckResult(CheckStatus.notFound);
    if (UserSession.isCinemaAdmin) {
      final mine = CinemaData.cinemas.firstWhere(
          (x) => x.id == UserSession.cinemaId,
          orElse: () => CinemaData.cinemas.first);
      if (b.cinemaName != mine.name) {
        return CheckResult(CheckStatus.wrongCinema, b);
      }
    }
    if (AdminData.instance.isCheckedIn(b.code)) {
      return CheckResult(CheckStatus.already, b);
    }
    if (!force) {
      final now = DateTime.now();
      if (now.isBefore(b.start.subtract(const Duration(hours: 2)))) {
        return CheckResult(CheckStatus.tooEarly, b);
      }
      if (now.isAfter(b.start.add(const Duration(minutes: 30)))) {
        return CheckResult(CheckStatus.expired, b);
      }
    }
    await AdminData.instance.checkIn(b.code, UserSession.email);
    await AdminData.instance.log('Checked in ticket',
        '${b.code} • ${b.movieTitle} • seats ${b.seats.join(', ')}${force ? ' (manager override)' : ''}');
    return CheckResult(CheckStatus.ok, b);
  }

  // ---------------- demo data ----------------

  static Future<int> seedDemo(Cinema c) async {
    final d = await DbService.instance.db;
    final rnd = Random();
    List<Movie> movies;
    try {
      movies = await CinemaData.lineup(c);
    } catch (_) {
      return 0;
    }
    if (movies.isEmpty) return 0;
    const names = [
      'Ahmed Karim', 'Shirin Ali', 'Dler Hassan', 'Lana Omar', 'Rebin Salih',
      'Hana Jalal', 'Karwan Aziz', 'Zhyar Mohammed', 'Sara Rashid', 'Hemn Abdullah',
    ];
    const pays = ['Visa', 'Mastercard', 'Pay at cinema'];
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final now = DateTime.now();
    var made = 0;

    for (var i = 0; i < 60 && made < 28; i++) {
      final day = DateTime(now.year, now.month, now.day)
          .add(Duration(days: rnd.nextInt(15) - 10));
      final m = movies[rnd.nextInt(movies.length)];
      final shows = CinemaData.forDay(c, m, day);
      if (shows.isEmpty) continue;
      final s = shows[rnd.nextInt(shows.length)];
      final taken = {
        ...CinemaData.randomOccupied(s),
        ...await DbService.instance.bookedSeats(s.id)
      };
      final free = <String>[];
      for (var r = 0; r < s.hall.rows; r++) {
        for (var col = 1; col <= s.hall.cols; col++) {
          final n = CinemaData.seatName(r, col);
          if (!taken.contains(n)) free.add(n);
        }
      }
      final n = 1 + rnd.nextInt(4);
      if (free.length < n) continue;
      free.shuffle(rnd);
      final seats = free.take(n).toList()..sort();

      final snacks = <MapEntry<SnackItem, int>>[];
      if (rnd.nextDouble() < 0.4) {
        final kinds = 1 + rnd.nextInt(2);
        final items = CinemaData.snacks;
        for (var k = 0; k < kinds; k++) {
          snacks.add(MapEntry(items[rnd.nextInt(items.length)], 1 + rnd.nextInt(2)));
        }
      }
      final tickets = n * s.hall.price;
      final snackTotal =
          snacks.fold<double>(0, (a, e) => a + e.key.price * e.value);
      final fee = n * 0.5;
      final total = tickets + snackTotal + fee;
      var created = s.start
          .subtract(Duration(days: 1 + rnd.nextInt(5), hours: rnd.nextInt(20)));
      if (created.isAfter(now)) {
        created = now.subtract(Duration(hours: rnd.nextInt(48)));
      }
      final pay = pays[rnd.nextInt(pays.length)];
      final who = names[rnd.nextInt(names.length)];
      final code =
          'DEMO-${List.generate(6, (_) => chars[rnd.nextInt(chars.length)]).join()}';

      await d.transaction((txn) async {
        final bid = await txn.insert('bookings', {
          'code': code,
          'user_email': 'demo@cinora.app',
          'cinema_id': c.id,
          'cinema_name': c.name,
          'hall_name': s.hall.name,
          'movie_id': m.id,
          'movie_title': m.title,
          'poster_path': m.posterPath,
          'showtime_id': s.id,
          'show_start': s.start.toIso8601String(),
          'tickets_total': tickets,
          'snacks_total': snackTotal,
          'fee': fee,
          'discount': 0.0,
          'total': total,
          'points_earned': total.floor() + 10,
          'points_used': 0,
          'genre_ids': m.genreIds.join(','),
          'contact_name': who,
          'contact_phone': '+964 750 ${100 + rnd.nextInt(899)} ${1000 + rnd.nextInt(8999)}',
          'pay_method': pay,
          'card_last4': pay == 'Pay at cinema' ? '' : '${1000 + rnd.nextInt(8999)}',
          'status': pay == 'Pay at cinema' ? 'reserved' : 'paid',
          'created_at': created.toIso8601String(),
        });
        for (final seat in seats) {
          await txn.insert('booking_seats', {
            'booking_id': bid,
            'showtime_id': s.id,
            'seat': seat,
            'holder_name': who,
          });
        }
        for (final e in snacks) {
          await txn.insert('booking_snacks', {
            'booking_id': bid,
            'item_id': e.key.id,
            'name': e.key.name,
            'unit_price': e.key.price,
            'qty': e.value,
          });
        }
      });
      made++;
    }
    await AdminData.instance
        .log('Generated demo data', '$made bookings for ${c.name}');
    return made;
  }

  static Future<int> clearDemo() async {
    final d = await DbService.instance.db;
    final n = await d.delete('bookings', where: "code LIKE 'DEMO-%'");
    await AdminData.instance.log('Cleared demo data', '$n bookings removed');
    return n;
  }
}