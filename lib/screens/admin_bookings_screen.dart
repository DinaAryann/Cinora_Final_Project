import 'package:flutter/material.dart' hide Text;
import 'package:cinora/widgets/cinora_text.dart';
import '../models/booking_models.dart';
import '../services/admin_data.dart';
import '../services/admin_ops.dart';
import '../services/db_service.dart';
import '../theme.dart';
import '../widgets/admin_widgets.dart';
import '../widgets/backdrops.dart';
import '../widgets/movie_widgets.dart';

class AdminBookingsScreen extends StatefulWidget {
  final Cinema cinema;
  const AdminBookingsScreen({super.key, required this.cinema});

  @override
  State<AdminBookingsScreen> createState() => _AdminBookingsScreenState();
}

class _AdminBookingsScreenState extends State<AdminBookingsScreen> {
  static const _green = Color(0xFF2ECC71);
  static const _amber = Color(0xFFF5A623);
  static const filters = ['All', 'Today', 'Upcoming', 'Checked in', 'No-show'];

  late Future<List<Booking>> _f =
      DbService.instance.allBookings(cinemaId: widget.cinema.id);
  final _search = TextEditingController();
  int _filter = 0;

  @override
  void initState() {
    super.initState();
    AdminRefresh.instance.addListener(_reload);
  }

  @override
  void dispose() {
    AdminRefresh.instance.removeListener(_reload);
    _search.dispose();
    super.dispose();
  }

  void _reload() {
    if (!mounted) return;
    setState(() {
      _f = DbService.instance.allBookings(cinemaId: widget.cinema.id);
    });
  }

  void _snack(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  String _status(Booking b) {
    if (AdminData.instance.isCheckedIn(b.code)) return 'Checked in';
    return b.start.isAfter(DateTime.now()) ? 'Upcoming' : 'No-show';
  }

  Color _statusColor(String s, ColorScheme cs) => s == 'Checked in'
      ? _green
      : s == 'Upcoming'
          ? _amber
          : cs.onSurface.withValues(alpha: 0.5);

  bool _same(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  List<Booking> _apply(List<Booking> all) {
    final q = _search.text.trim().toLowerCase();
    final today = DateTime.now();
    return all.where((b) {
      if (q.isNotEmpty) {
        final hay =
            '${b.code} ${b.movieTitle} ${b.contactName} ${b.contactPhone}'
                .toLowerCase();
        if (!hay.contains(q)) return false;
      }
      switch (_filter) {
        case 1:
          return _same(b.start, today);
        case 2:
          return _status(b) == 'Upcoming';
        case 3:
          return _status(b) == 'Checked in';
        case 4:
          return _status(b) == 'No-show';
        default:
          return true;
      }
    }).toList()
      ..sort((a, b) => b.start.compareTo(a.start));
  }

  // ---------------- check-in ----------------

  Future<void> _runCheckIn(String code, {bool force = false}) async {
    final r = await AdminOps.checkIn(code, force: force);
    if (!mounted) return;
    if (r.status == CheckStatus.ok) {
      AdminRefresh.instance.bump();
      _snack('✔ ${r.booking!.movieTitle} • seats ${r.booking!.seats.join(', ')} checked in');
      return;
    }
    if (r.canForce) {
      final go = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Check in anyway?'),
          content: Text(
              '${r.message}\n\nAs a manager you can override this and let the guest in.'),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancel')),
            FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Force check-in')),
          ],
        ),
      );
      if (go == true) await _runCheckIn(code, force: true);
      return;
    }
    _snack(r.message);
  }

  Future<void> _checkInDialog() async {
    final c = TextEditingController();
    final code = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Check in a ticket'),
        content: TextField(
          controller: c,
          autofocus: true,
          textCapitalization: TextCapitalization.characters,
          decoration: const InputDecoration(
              hintText: 'Ticket code, e.g. CIN-8F3K2A',
              prefixIcon: Icon(Icons.qr_code_2)),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, c.text),
              child: const Text('Check in')),
        ],
      ),
    );
    if (code != null && code.trim().isNotEmpty) await _runCheckIn(code);
  }

  // ---------------- detail ----------------

  void _detail(Booking b) {
    final cs = Theme.of(context).colorScheme;
    final status = _status(b);
    final faded = TextStyle(
        fontSize: 13, color: cs.onSurface.withValues(alpha: 0.65));
    Widget row(String k, String v, {bool bold = false}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Row(children: [
            Expanded(child: Text(k, style: faded)),
            Text(v,
                style: TextStyle(
                    fontWeight: bold ? FontWeight.w800 : FontWeight.w600)),
          ]),
        );

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: cs.surface,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: SizedBox(width: 58, height: 86, child: NetImage(b.poster)),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(b.movieTitle,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTheme.serif(21, cs.onSurface)),
                      const SizedBox(height: 4),
                      Text('${fmtDay(b.start)} • ${fmtTime(b.start)}', style: faded),
                      Text('${b.cinemaName} • ${b.hallName}', style: faded),
                      const SizedBox(height: 6),
                      StatusPill(status, _statusColor(status, cs)),
                    ],
                  ),
                ),
              ]),
              const SizedBox(height: 16),
              row('Code', b.code, bold: true),
              row('Guest', b.contactName),
              row('Phone', b.contactPhone),
              row('Booked', '${fmtShort(b.createdAt)}, ${fmtTime(b.createdAt)}'),
              const Divider(height: 22),
              Text('SEATS', style: faded.copyWith(letterSpacing: 1.4)),
              const SizedBox(height: 4),
              for (int i = 0; i < b.seats.length; i++)
                row(b.holders[i], 'Seat ${b.seats[i]}'),
              if (b.snacks.isNotEmpty) ...[
                const Divider(height: 22),
                Text('SNACK PRE-ORDER', style: faded.copyWith(letterSpacing: 1.4)),
                const SizedBox(height: 4),
                for (final s in b.snacks) row('${s.name} × ${s.qty}', money(s.total)),
              ],
              const Divider(height: 22),
              row('Tickets', money(b.ticketsTotal)),
              if (b.snacksTotal > 0) row('Snacks', money(b.snacksTotal)),
              row('Booking fee', money(b.fee)),
              if (b.discount > 0) row('Points discount', '−${money(b.discount)}'),
              row('Total', money(b.total), bold: true),
              row('Payment',
                  b.payAtCinema ? 'Pay at cinema (unpaid)' : '${b.payMethod} •••• ${b.last4}'),
              const SizedBox(height: 16),
              Row(children: [
                if (status != 'Checked in')
                  Expanded(
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(50),
                          shape: const StadiumBorder()),
                      onPressed: () {
                        Navigator.pop(ctx);
                        _runCheckIn(b.code);
                      },
                      icon: const Icon(Icons.how_to_reg, size: 18),
                      label: const Text('Check in'),
                    ),
                  ),
                if (status == 'Upcoming') ...[
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(50),
                        shape: const StadiumBorder(),
                        foregroundColor: AppTheme.link(context),
                        side: BorderSide(color: AppTheme.link(context)),
                      ),
                      onPressed: () {
                        Navigator.pop(ctx);
                        _cancelBooking(b);
                      },
                      icon: const Icon(Icons.cancel_outlined, size: 18),
                      label: const Text('Cancel & refund'),
                    ),
                  ),
                ],
              ]),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _cancelBooking(Booking b) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cancel and refund?'),
        content: Text(
            'Booking ${b.code} (${money(b.total)}) will be cancelled, the seats released and the customer notified.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Keep it')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Cancel & refund')),
        ],
      ),
    );
    if (ok != true) return;
    await AdminOps.cancelBooking(b);
    AdminRefresh.instance.bump();
    _snack('Booking cancelled and refunded');
  }

  // ---------------- build ----------------

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return BackdropScaffold(
      style: BackdropStyle.soft,
      body: SafeArea(
        child: Column(
          children: [
            AdminHeader(
              title: 'Bookings',
              subtitle: widget.cinema.name,
              trailing: FilledButton.icon(
                style: FilledButton.styleFrom(shape: const StadiumBorder()),
                onPressed: _checkInDialog,
                icon: const Icon(Icons.qr_code_scanner, size: 18),
                label: const Text('Check in'),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 4, 24, 8),
              child: TextField(
                controller: _search,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: 'Search code, name, phone or movie...',
                  prefixIcon: const Icon(Icons.search),
                  filled: true,
                  fillColor: cs.surface,
                  contentPadding: const EdgeInsets.symmetric(vertical: 14),
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(28),
                      borderSide: BorderSide.none),
                ),
              ),
            ),
            SizedBox(
              height: 44,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 24),
                itemCount: filters.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (_, i) {
                  final sel = _filter == i;
                  return GestureDetector(
                    onTap: () => setState(() => _filter = i),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: sel ? cs.primary : cs.surface,
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(
                            color: cs.onSurface.withValues(alpha: 0.1)),
                      ),
                      child: Text(filters[i],
                          style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: sel ? Colors.white : cs.onSurface)),
                    ),
                  );
                },
              ),
            ),
            Expanded(
              child: FutureBuilder<List<Booking>>(
                future: _f,
                builder: (context, snap) {
                  if (snap.hasError) {
                    return const Center(child: Text('Could not load bookings.'));
                  }
                  if (!snap.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final list = _apply(snap.data!);
                  if (list.isEmpty) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(32),
                        child: Text(
                            snap.data!.isEmpty
                                ? 'No bookings yet.\nUse the ⋮ menu → "Generate demo data".'
                                : 'No bookings match.',
                            textAlign: TextAlign.center),
                      ),
                    );
                  }
                  return ListView.builder(
                    padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
                    itemCount: list.length,
                    itemBuilder: (_, i) => _tile(list[i], cs),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tile(Booking b, ColorScheme cs) {
    final status = _status(b);
    final faded = TextStyle(
        fontSize: 12, color: cs.onSurface.withValues(alpha: 0.6));
    return GestureDetector(
      onTap: () => _detail(b),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: cs.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: cs.onSurface.withValues(alpha: 0.08)),
        ),
        child: Row(children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(width: 44, height: 64, child: NetImage(b.poster)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(b.movieTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              Text('${fmtShort(b.start)} • ${fmtTime(b.start)} • ${b.hallName}',
                  style: faded),
              Text('${b.contactName} • ${b.seats.length} seat${b.seats.length == 1 ? '' : 's'}',
                  style: faded),
              Text(b.code,
                  style: TextStyle(
                      fontSize: 11,
                      letterSpacing: 1.2,
                      color: AppTheme.link(context))),
            ]),
          ),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text(money(b.total),
                style: const TextStyle(fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            StatusPill(status, _statusColor(status, cs)),
          ]),
        ]),
      ),
    );
  }
}