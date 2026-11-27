import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import '../models/booking_models.dart';
import 'cinema_data.dart';
import 'user_session.dart';

class SeatTakenException implements Exception {}

class NotEnoughPointsException implements Exception {}

class PointsInfo {
  final int balance;
  final int lifetime;
  const PointsInfo(this.balance, this.lifetime);

  String get tier => lifetime >= 800
      ? 'Gold'
      : lifetime >= 300
          ? 'Silver'
          : 'Bronze';
  int? get nextTierAt => lifetime >= 800 ? null : (lifetime >= 300 ? 800 : 300);
  String? get nextTier =>
      lifetime >= 800 ? null : (lifetime >= 300 ? 'Gold' : 'Silver');
  double get progress {
    final n = nextTierAt;
    if (n == null) return 1;
    final start = lifetime >= 300 ? 300 : 0;
    return ((lifetime - start) / (n - start)).clamp(0.0, 1.0).toDouble();
  }
}

class PointsEntry {
  final int delta;
  final String reason;
  final String? movieTitle;
  final DateTime date;
  PointsEntry(this.delta, this.reason, this.movieTitle, this.date);
}

class DbService extends ChangeNotifier {
  DbService._();
  static final DbService instance = DbService._();

  Database? _db;
  Future<Database> get db async => _db ??= await _open();

  String _user() =>
      UserSession.email.isEmpty ? 'guest' : UserSession.email.toLowerCase();

  Future<Database> _open() async {
    final path = p.join(await getDatabasesPath(), 'cinora.db');
    return openDatabase(
      path,
      version: 2,
      onConfigure: (d) async {
        await d.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (d, v) async {
        await _createV1(d);
        await _upgradeToV2(d);
      },
      onUpgrade: (d, oldV, newV) async {
        if (oldV < 2) await _upgradeToV2(d);
      },
    );
  }

  Future<void> _createV1(Database d) async {
    await d.execute('''
      CREATE TABLE bookings (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        code TEXT NOT NULL UNIQUE,
        user_email TEXT NOT NULL,
        cinema_id TEXT NOT NULL,
        cinema_name TEXT NOT NULL,
        hall_name TEXT NOT NULL,
        movie_id INTEGER NOT NULL,
        movie_title TEXT NOT NULL,
        poster_path TEXT,
        showtime_id TEXT NOT NULL,
        show_start TEXT NOT NULL,
        tickets_total REAL NOT NULL,
        snacks_total REAL NOT NULL,
        fee REAL NOT NULL,
        total REAL NOT NULL,
        contact_name TEXT NOT NULL,
        contact_phone TEXT NOT NULL,
        pay_method TEXT NOT NULL,
        card_last4 TEXT,
        status TEXT NOT NULL,
        created_at TEXT NOT NULL
      )''');
    await d.execute('''
      CREATE TABLE booking_seats (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        booking_id INTEGER NOT NULL
          REFERENCES bookings(id) ON DELETE CASCADE,
        showtime_id TEXT NOT NULL,
        seat TEXT NOT NULL,
        holder_name TEXT NOT NULL,
        UNIQUE (showtime_id, seat)
      )''');
    await d.execute('''
      CREATE TABLE booking_snacks (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        booking_id INTEGER NOT NULL
          REFERENCES bookings(id) ON DELETE CASCADE,
        item_id TEXT NOT NULL,
        name TEXT NOT NULL,
        unit_price REAL NOT NULL,
        qty INTEGER NOT NULL
      )''');
    await d.execute('CREATE INDEX idx_bookings_user ON bookings(user_email)');
  }

  Future<void> _upgradeToV2(Database d) async {
    await d.execute(
        'ALTER TABLE bookings ADD COLUMN discount REAL NOT NULL DEFAULT 0');
    await d.execute(
        'ALTER TABLE bookings ADD COLUMN points_earned INTEGER NOT NULL DEFAULT 0');
    await d.execute(
        'ALTER TABLE bookings ADD COLUMN points_used INTEGER NOT NULL DEFAULT 0');
    await d.execute(
        "ALTER TABLE bookings ADD COLUMN genre_ids TEXT NOT NULL DEFAULT ''");
    await d.execute('''
      CREATE TABLE points_ledger (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        booking_id INTEGER NOT NULL
          REFERENCES bookings(id) ON DELETE CASCADE,
        user_email TEXT NOT NULL,
        delta INTEGER NOT NULL,
        reason TEXT NOT NULL,
        created_at TEXT NOT NULL
      )''');
    await d.execute('CREATE INDEX idx_points_user ON points_ledger(user_email)');
    // give points to bookings that were made before points existed
    await d.execute(
        'UPDATE bookings SET points_earned = CAST(total AS INTEGER) + 10');
    await d.execute('''
      INSERT INTO points_ledger (booking_id, user_email, delta, reason, created_at)
      SELECT id, user_email, CAST(total AS INTEGER) + 10, 'Booking', created_at
      FROM bookings''');
  }

  String _code() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final r = Random.secure();
    return 'CIN-${List.generate(6, (_) => chars[r.nextInt(chars.length)]).join()}';
  }

  Future<Set<String>> bookedSeats(String showtimeId) async {
    final d = await db;
    final rows = await d.query('booking_seats',
        columns: ['seat'],
        where: 'showtime_id = ?',
        whereArgs: [showtimeId]);
    return rows.map((r) => r['seat'] as String).toSet();
  }

  /// Saves booking + seats + snacks + points in ONE transaction.
  /// Card numbers and CVV are never stored, only the last 4 digits.
  Future<Booking> createBooking({
    required BookingDraft draft,
    required String payMethod,
    required String last4,
  }) async {
    final d = await db;
    final st = draft.showtime;
    final now = DateTime.now();
    try {
      final id = await d.transaction((txn) async {
        if (draft.pointsUsed > 0) {
          final bal = Sqflite.firstIntValue(await txn.rawQuery(
                  'SELECT COALESCE(SUM(delta),0) FROM points_ledger WHERE user_email = ?',
                  [_user()])) ??
              0;
          if (bal < draft.pointsUsed) throw NotEnoughPointsException();
        }
        final earned = draft.pointsEarned;
        final bid = await txn.insert('bookings', {
          'code': _code(),
          'user_email': _user(),
          'cinema_id': st.cinema.id,
          'cinema_name': st.cinema.name,
          'hall_name': st.hall.name,
          'movie_id': st.movie.id,
          'movie_title': st.movie.title,
          'poster_path': st.movie.posterPath,
          'showtime_id': st.id,
          'show_start': st.start.toIso8601String(),
          'tickets_total': draft.ticketsTotal,
          'snacks_total': draft.snacksTotal,
          'fee': draft.fee,
          'discount': draft.discount,
          'total': draft.total,
          'points_earned': earned,
          'points_used': draft.pointsUsed,
          'genre_ids': st.movie.genreIds.join(','),
          'contact_name': draft.contactName,
          'contact_phone': draft.contactPhone,
          'pay_method': payMethod,
          'card_last4': last4,
          'status': payMethod == 'Pay at cinema' ? 'reserved' : 'paid',
          'created_at': now.toIso8601String(),
        });
        for (final seat in draft.seats) {
          await txn.insert('booking_seats', {
            'booking_id': bid,
            'showtime_id': st.id,
            'seat': seat,
            'holder_name': draft.holders[seat] ?? draft.contactName,
          });
        }
        for (final e in draft.cart.entries) {
          if (e.value <= 0) continue;
          final s = CinemaData.snackById(e.key);
          await txn.insert('booking_snacks', {
            'booking_id': bid,
            'item_id': s.id,
            'name': s.name,
            'unit_price': s.price,
            'qty': e.value,
          });
        }
        await txn.insert('points_ledger', {
          'booking_id': bid,
          'user_email': _user(),
          'delta': earned,
          'reason': 'Booking',
          'created_at': now.toIso8601String(),
        });
        if (draft.pointsUsed > 0) {
          await txn.insert('points_ledger', {
            'booking_id': bid,
            'user_email': _user(),
            'delta': -draft.pointsUsed,
            'reason': 'Redeemed',
            'created_at': now.toIso8601String(),
          });
        }
        return bid;
      });
      final b = await _byId(d, id);
      notifyListeners();
      return b;
    } on DatabaseException catch (e) {
      if (e.isUniqueConstraintError()) throw SeatTakenException();
      rethrow;
    }
  }

  Future<Booking> _byId(DatabaseExecutor d, int id) async {
    final rows = await d.query('bookings', where: 'id = ?', whereArgs: [id]);
    return _load(d, rows.first);
  }

  Future<Booking> _load(DatabaseExecutor d, Map<String, Object?> r) async {
    final id = r['id'] as int;
    final seats = await d.query('booking_seats',
        where: 'booking_id = ?', whereArgs: [id], orderBy: 'id');
    final snacks = await d.query('booking_snacks',
        where: 'booking_id = ?', whereArgs: [id], orderBy: 'id');
    return Booking(
      id: id,
      code: r['code'] as String,
      cinemaName: r['cinema_name'] as String,
      hallName: r['hall_name'] as String,
      movieId: r['movie_id'] as int,
      movieTitle: r['movie_title'] as String,
      posterPath: r['poster_path'] as String?,
      start: DateTime.parse(r['show_start'] as String),
      seats: [for (final s in seats) s['seat'] as String],
      holders: [for (final s in seats) s['holder_name'] as String],
      snacks: [
        for (final s in snacks)
          SnackLine(s['name'] as String, (s['unit_price'] as num).toDouble(),
              s['qty'] as int)
      ],
      ticketsTotal: (r['tickets_total'] as num).toDouble(),
      snacksTotal: (r['snacks_total'] as num).toDouble(),
      fee: (r['fee'] as num).toDouble(),
      discount: (r['discount'] as num).toDouble(),
      total: (r['total'] as num).toDouble(),
      pointsEarned: r['points_earned'] as int,
      pointsUsed: r['points_used'] as int,
      genreIds: ((r['genre_ids'] as String?) ?? '')
          .split(',')
          .where((e) => e.isNotEmpty)
          .map(int.parse)
          .toList(),
      payMethod: r['pay_method'] as String,
      last4: (r['card_last4'] as String?) ?? '',
      contactName: r['contact_name'] as String,
      contactPhone: r['contact_phone'] as String,
      createdAt: DateTime.parse(r['created_at'] as String),
    );
  }

  Future<List<Booking>> bookings() async {
    final d = await db;
    final rows = await d.query('bookings',
        where: 'user_email = ?',
        whereArgs: [_user()],
        orderBy: 'show_start DESC');
    return [for (final r in rows) await _load(d, r)];
  }

  Future<int> countTickets() async {
    final d = await db;
    return Sqflite.firstIntValue(await d.rawQuery(
            'SELECT COUNT(*) FROM bookings WHERE user_email = ?',
            [_user()])) ??
        0;
  }

  /// Cancelling deletes the booking's ledger rows too, so earned points
  /// are taken back and redeemed points come back automatically.
  Future<void> cancel(int bookingId) async {
    final d = await db;
    await d.delete('bookings', where: 'id = ?', whereArgs: [bookingId]);
    notifyListeners();
  }

  Future<PointsInfo> pointsInfo() async {
    final d = await db;
    final bal = Sqflite.firstIntValue(await d.rawQuery(
            'SELECT COALESCE(SUM(delta),0) FROM points_ledger WHERE user_email = ?',
            [_user()])) ??
        0;
    final life = Sqflite.firstIntValue(await d.rawQuery(
            'SELECT COALESCE(SUM(delta),0) FROM points_ledger WHERE user_email = ? AND delta > 0',
            [_user()])) ??
        0;
    return PointsInfo(bal, life);
  }

  Future<List<PointsEntry>> pointsHistory() async {
    final d = await db;
    final rows = await d.rawQuery('''
      SELECT l.delta, l.reason, l.created_at, b.movie_title
      FROM points_ledger l JOIN bookings b ON b.id = l.booking_id
      WHERE l.user_email = ? ORDER BY l.id DESC''', [_user()]);
    return [
      for (final r in rows)
        PointsEntry(r['delta'] as int, r['reason'] as String,
            r['movie_title'] as String?, DateTime.parse(r['created_at'] as String))
    ];
  }
  
  /// Admin: every booking (optionally for one cinema), newest first.
  Future<List<Booking>> allBookings({String? cinemaId}) async {
    final d = await db;
    final rows = cinemaId == null
        ? await d.query('bookings', orderBy: 'created_at DESC')
        : await d.query('bookings',
            where: 'cinema_id = ?',
            whereArgs: [cinemaId],
            orderBy: 'created_at DESC');
    return [for (final r in rows) await _load(d, r)];
  }

  /// Admin: find one booking by its ticket code.
  Future<Booking?> bookingByCode(String code) async {
    final d = await db;
    final rows = await d.query('bookings',
        where: 'code = ?', whereArgs: [code.trim().toUpperCase()]);
    return rows.isEmpty ? null : _load(d, rows.first);
  }
}