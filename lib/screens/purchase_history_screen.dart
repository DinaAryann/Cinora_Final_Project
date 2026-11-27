import 'package:flutter/material.dart' hide Text;
import 'package:cinora/widgets/cinora_text.dart';
import '../models/booking_models.dart';
import '../services/db_service.dart';
import '../theme.dart';
import 'ticket_screen.dart';
import '../widgets/backdrops.dart';

class PurchaseHistoryScreen extends StatefulWidget {
  const PurchaseHistoryScreen({super.key});

  @override
  State<PurchaseHistoryScreen> createState() => _PurchaseHistoryScreenState();
}

class _PurchaseHistoryScreenState extends State<PurchaseHistoryScreen> {
  late Future<List<Booking>> _future = DbService.instance.bookings();

  void _reload() => setState(() => _future = DbService.instance.bookings());

  String _when(DateTime d) => '${fmtShort(d)}, ${d.year} • ${fmtTime(d)}';

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
        return BackdropScaffold(
      style: BackdropStyle.soft,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        scrolledUnderElevation: 0,
        title: Text('Purchase History', style: AppTheme.serif(24, cs.onSurface)),
      ),
      body: FutureBuilder<List<Booking>>(
        future: _future,
        builder: (context, snap) {
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final all = [...snap.data!]
            ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
          if (all.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('🧾', style: TextStyle(fontSize: 56)),
                    const SizedBox(height: 10),
                    Text('No purchases yet',
                        style: AppTheme.serif(24, cs.onSurface)),
                    const SizedBox(height: 6),
                    const Text('Your receipts will show up here after you book.',
                        textAlign: TextAlign.center),
                  ],
                ),
              ),
            );
          }
          final paid = all.where((b) => !b.payAtCinema);
          final spent = paid.fold<double>(0, (a, b) => a + b.total);
          final tickets = all.fold<int>(0, (a, b) => a + b.seats.length);
          final snacks = all.fold<double>(0, (a, b) => a + b.snacksTotal);

          return ListView(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
            children: [
              Row(children: [
                Expanded(child: _Box(money(spent), 'Total spent')),
                const SizedBox(width: 10),
                Expanded(child: _Box('${all.length}', 'Orders')),
              ]),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(child: _Box('$tickets', 'Tickets')),
                const SizedBox(width: 10),
                Expanded(child: _Box(money(snacks), 'On snacks')),
              ]),
              const SizedBox(height: 20),
              Text('Receipts', style: AppTheme.serif(22, cs.onSurface)),
              const SizedBox(height: 10),
              for (final b in all) _receipt(b, cs),
            ],
          );
        },
      ),
    );
  }

  Widget _receipt(Booking b, ColorScheme cs) {
    final faded =
        TextStyle(fontSize: 13, color: cs.onSurface.withValues(alpha: 0.65));
    final statusColor =
        b.payAtCinema ? const Color(0xFFF5A623) : const Color(0xFF2ECC71);
    return GestureDetector(
      onTap: () async {
        await Navigator.push(
            context, MaterialPageRoute(builder: (_) => TicketScreen(b)));
        _reload();
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: cs.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: cs.onSurface.withValues(alpha: 0.08)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Expanded(child: Text(_when(b.createdAt), style: faded)),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(b.payAtCinema ? 'Reserved' : 'Paid',
                    style: TextStyle(
                        color: statusColor,
                        fontSize: 12,
                        fontWeight: FontWeight.w700)),
              ),
            ]),
            const SizedBox(height: 8),
            Text(b.movieTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style:
                    const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
            const SizedBox(height: 2),
            Text(
                '${b.seats.length} ticket${b.seats.length == 1 ? '' : 's'}'
                '${b.snacks.isNotEmpty ? ' + snacks' : ''} • ${b.cinemaName}',
                style: faded),
            const SizedBox(height: 10),
            Row(children: [
              Text(b.code,
                  style: TextStyle(
                      fontSize: 12,
                      letterSpacing: 1.5,
                      color: AppTheme.link(context))),
              const Spacer(),
              Text(b.payAtCinema ? 'Pay at cinema' : '${b.payMethod} •••• ${b.last4}',
                  style: faded),
              const SizedBox(width: 12),
              Text(money(b.total),
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.w800)),
            ]),
          ],
        ),
      ),
    );
  }
}

class _Box extends StatelessWidget {
  final String value;
  final String label;
  const _Box(this.value, this.label);

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: cs.onSurface.withValues(alpha: 0.08)),
      ),
      child: Column(children: [
        Text(value,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
        const SizedBox(height: 2),
        Text(label,
            style: TextStyle(
                fontSize: 12, color: cs.onSurface.withValues(alpha: 0.65))),
      ]),
    );
  }
}