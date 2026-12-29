import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sbf;
import '../models/booking_models.dart';
import 'cinema_data.dart';
import 'server.dart';

class SeatTakenException implements Exception {}

class NotEnoughPointsException implements Exception {}

/// The server refused the booking (show closed, account suspended ...).
class BookingRejectedException implements Exception {
  final String message;
  BookingRejectedException(this.message);
  @override
  String toString() => message;
}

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

/// Bookings and points, stored on the Cinora server.
class DbService extends ChangeNotifier {
  DbService._();
  static final DbService instance = DbService._();

  static const _select = '*, showtimes(starts_at, movies(id,title,poster_path,genre_ids), '
      'halls(name), cinemas(name)), booking_seats(seat,holder_name), '
      'booking_snacks(name,unit_price,qty)';

  String? get _uid => sb.auth.currentUser?.id;

  Future<Set<String>> bookedSeats(String showtimeId) async {
    final r = await sb.rpc('taken_seats', params: {'p_showtime': showtimeId});
    return {for (final s in (r as List)) '$s'};
  }

  /// The server checks seats, prices and points, then saves everything in one step.
  Future<Booking> createBooking({
    required BookingDraft draft,
    required String payMethod,
    required String last4,
  }) async {
    final st = draft.showtime;
    try {
      final seats = draft.seats;
      final id = await sb.rpc('book_tickets', params: {
        'p_showtime': st.id,
        'p_seats': seats,
        'p_holders': [for (final s in seats) draft.holders[s] ?? draft.contactName],
        'p_contact_name': draft.contactName,
        'p_contact_phone': draft.contactPhone,
        'p_snacks': [
          for (final e in draft.cart.entries)
            if (e.value > 0) {'id': e.key, 'qty': e.value}
        ],
        'p_pay_method': payMethod,
        'p_last4': last4,
        'p_use_points': draft.pointsUsed,
      });
      final b = await _byId('$id');
      notifyListeners();
      return b;
    } on sbf.PostgrestException catch (e) {
      if (e.message == 'seat_taken' || e.code == '23505') throw SeatTakenException();
      throw BookingRejectedException(friendlyError(e));
    }
  }

  Future<Booking> _byId(String id) async {
    final r = await sb.from('bookings').select(_select).eq('id', id).single();
    return _toBooking(Map<String, dynamic>.from(r));
  }

  int _seatCmp(Map<String, dynamic> a, Map<String, dynamic> b) {
    final x = '${a['seat']}', y = '${b['seat']}';
    final r = x.codeUnitAt(0).compareTo(y.codeUnitAt(0));
    if (r != 0) return r;
    return (int.tryParse(x.substring(1)) ?? 0).compareTo(int.tryParse(y.substring(1)) ?? 0);
  }

  Booking _toBooking(Map<String, dynamic> r) {
    final st = (r['showtimes'] as Map?) ?? {};
    final mv = (st['movies'] as Map?) ?? {};
    final hl = (st['halls'] as Map?) ?? {};
    final cn = (st['cinemas'] as Map?) ?? {};
    final seats = [
      for (final s in ((r['booking_seats'] as List?) ?? [])) Map<String, dynamic>.from(s as Map)
    ]..sort(_seatCmp);
    final snacks = (r['booking_snacks'] as List?) ?? [];
    return Booking(
      id: '${r['id']}',
      code: '${r['code']}',
      cinemaName: '${cn['name'] ?? ''}',
      hallName: '${hl['name'] ?? ''}',
      movieId: ((mv['id'] as num?) ?? 0).toInt(),
      movieTitle: '${mv['title'] ?? ''}',
      posterPath: mv['poster_path'] as String?,
      start: DateTime.parse('${st['starts_at'] ?? r['created_at']}').toLocal(),
      seats: [for (final s in seats) '${s['seat']}'],
      holders: [for (final s in seats) '${s['holder_name']}'],
      snacks: [
        for (final s in snacks)
          SnackLine('${s['name']}', (s['unit_price'] as num).toDouble(), (s['qty'] as num).toInt())
      ],
      ticketsTotal: (r['tickets_total'] as num).toDouble(),
      snacksTotal: (r['snacks_total'] as num).toDouble(),
      fee: (r['fee'] as num).toDouble(),
      discount: (r['discount'] as num).toDouble(),
      total: (r['total'] as num).toDouble(),
      pointsEarned: (r['points_earned'] as num).toInt(),
      pointsUsed: (r['points_used'] as num).toInt(),
      genreIds: ((mv['genre_ids'] as List?) ?? []).map((e) => (e as num).toInt()).toList(),
      payMethod: '${r['pay_method']}',
      last4: '${r['card_last4'] ?? ''}',
      contactName: '${r['contact_name']}',
      contactPhone: '${r['contact_phone']}',
      createdAt: DateTime.parse('${r['created_at']}').toLocal(),
    );
  }

  Future<List<Booking>> bookings() async {
    final uid = _uid;
    if (uid == null) return [];
    final rows = await sb
        .from('bookings')
        .select(_select)
        .eq('user_id', uid)
        .neq('status', 'cancelled')
        .order('created_at', ascending: false);
    final list = [
      for (final r in (rows as List)) _toBooking(Map<String, dynamic>.from(r as Map))
    ]..sort((a, b) => b.start.compareTo(a.start));
    return list;
  }

  Future<int> countTickets() async {
    final uid = _uid;
    if (uid == null) return 0;
    final rows =
        await sb.from('bookings').select('id').eq('user_id', uid).neq('status', 'cancelled');
    return (rows as List).length;
  }

  /// Cancelling releases the seats and refunds points on the server.
  /// Past or checked-in tickets simply stay as they are.
  Future<void> cancel(String bookingId) async {
    try {
      await sb.rpc('cancel_booking', params: {'p_booking': bookingId});
    } on sbf.PostgrestException catch (e) {
      const quiet = ['too_late', 'already_checked_in', 'not_found'];
      if (!quiet.contains(e.message)) rethrow;
    }
    notifyListeners();
  }

  Future<PointsInfo> pointsInfo() async {
    final uid = _uid;
    if (uid == null) return const PointsInfo(0, 0);
    final rows = await sb.from('points_ledger').select('delta,reason').eq('user_id', uid);
    var bal = 0, life = 0;
    for (final r in (rows as List)) {
      final d = (r['delta'] as num).toInt();
      bal += d;
      final why = '${r['reason']}';
      if (why == 'Booking' || why == 'Booking cancelled') life += d;
    }
    return PointsInfo(bal, life < 0 ? 0 : life);
  }

  Future<List<PointsEntry>> pointsHistory() async {
    final uid = _uid;
    if (uid == null) return [];
    final rows = await sb
        .from('points_ledger')
        .select('delta,reason,created_at,bookings(showtimes(movies(title)))')
        .eq('user_id', uid)
        .order('id', ascending: false);
    return [
      for (final r in (rows as List))
        PointsEntry(
          (r['delta'] as num).toInt(),
          '${r['reason']}',
          (((r['bookings'] as Map?)?['showtimes'] as Map?)?['movies'] as Map?)?['title'] as String?,
          DateTime.parse('${r['created_at']}').toLocal(),
        )
    ];
  }
}
