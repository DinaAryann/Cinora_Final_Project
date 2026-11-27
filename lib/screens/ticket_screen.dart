import 'package:flutter/material.dart' hide Text;
import 'package:cinora/widgets/cinora_text.dart';
import '../models/booking_models.dart';
import '../services/db_service.dart';
import '../theme.dart';
import '../widgets/auth_widgets.dart';
import '../widgets/booking_widgets.dart';
import '../widgets/movie_widgets.dart';

class TicketScreen extends StatelessWidget {
  final Booking booking;
  final bool justBooked;
  const TicketScreen(this.booking, {super.key, this.justBooked = false});

  Future<void> _cancel(BuildContext context) async {
        if (booking.start.difference(DateTime.now()) <= const Duration(hours: 2)) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Cancellation closes 2 hours before the show')));
      return;
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cancel booking?'),
        content: const Text('Your seats will be released.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Keep it')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Cancel booking')),
        ],
      ),
    );
    if (ok != true) return;
    await DbService.instance.cancel(booking.id);
    if (context.mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final upcoming = booking.start.isAfter(DateTime.now());

    return Scaffold(
      appBar: flowAppBar(context, justBooked ? 'Booking Confirmed' : 'Your Ticket'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
        children: [
          if (justBooked) ...[
            Center(
              child: Container(
                width: 68,
                height: 68,
                decoration:
                    BoxDecoration(color: cs.primary, shape: BoxShape.circle),
                child: const Icon(Icons.check, color: Colors.white, size: 40),
              ),
            ),
            const SizedBox(height: 14),
            Center(
                child: Text("You're all set!",
                    style: AppTheme.serif(28, cs.onSurface))),
            const SizedBox(height: 4),
            Center(
              child: Text(
                  booking.payAtCinema
                      ? 'Seats reserved. Pay at the cinema counter.'
                      : 'Show this ticket at the cinema entrance.',
                  style: TextStyle(color: cs.onSurface.withValues(alpha: 0.7))),
            ),
            const SizedBox(height: 22),
          ],
          _card(context, cs),
          const SizedBox(height: 22),
          if (justBooked)
            PrimaryButton(
                label: 'Back to Home',
                onTap: () => Navigator.popUntil(context, (r) => r.isFirst))
          else if (upcoming)
            OutlinedButton.icon(
              onPressed: () => _cancel(context),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
                shape: const StadiumBorder(),
                foregroundColor: AppTheme.link(context),
                side: BorderSide(color: AppTheme.link(context)),
              ),
              icon: const Icon(Icons.cancel_outlined),
              label: const Text('Cancel booking'),
            ),
        ],
      ),
    );
  }

  Widget _card(BuildContext context, ColorScheme cs) {
    final b = booking;
    final faded = TextStyle(
        fontSize: 13, color: cs.onSurface.withValues(alpha: 0.7));
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: cs.onSurface.withValues(alpha: 0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: SizedBox(
                    width: 78, height: 116, child: NetImage(b.poster)),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(b.movieTitle,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.serif(22, cs.onSurface)),
                    const SizedBox(height: 8),
                    Text('${fmtDay(b.start)} • ${fmtTime(b.start)}',
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    Text(b.cinemaName, style: faded),
                    Text(b.hallName, style: faded),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          _dashes(cs),
          const SizedBox(height: 16),
          Text('SEATS', style: _caption(cs)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final s in b.seats)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                      color: cs.primary,
                      borderRadius: BorderRadius.circular(12)),
                  child: Text(s,
                      style: const TextStyle(
                          color: Colors.white, fontWeight: FontWeight.w700)),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Text('GUESTS', style: _caption(cs)),
          const SizedBox(height: 6),
          for (int i = 0; i < b.seats.length; i++)
            KeyValueRow(b.holders[i], 'Seat ${b.seats[i]}'),
          if (b.snacks.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text('SNACKS', style: _caption(cs)),
            const SizedBox(height: 6),
            for (final s in b.snacks) KeyValueRow('${s.name} × ${s.qty}', money(s.total)),
          ],
          const SizedBox(height: 14),
          _dashes(cs),
          const SizedBox(height: 14),
          KeyValueRow('Tickets', money(b.ticketsTotal)),
          if (b.snacksTotal > 0) KeyValueRow('Snacks', money(b.snacksTotal)),
          KeyValueRow('Booking fee', money(b.fee)),
                    if (b.discount > 0)
            KeyValueRow('Popcorn Points (−${b.pointsUsed} pts)',
                '−${money(b.discount)}'),
          KeyValueRow(b.payAtCinema ? 'Due at cinema' : 'Total paid',
              money(b.total),
              bold: true),
          KeyValueRow(
              'Payment',
              b.payAtCinema
                  ? 'Pay at cinema'
                  : '${b.payMethod} •••• ${b.last4}'),
                            KeyValueRow('Points earned', '+${b.pointsEarned}'),
          const SizedBox(height: 18),
          SizedBox(
            height: 64,
            width: double.infinity,
            child: CustomPaint(
                painter: _BarcodePainter(b.code, cs.onSurface)),
          ),
          const SizedBox(height: 8),
          Center(
            child: Text(b.code,
                style: const TextStyle(
                    fontSize: 16,
                    letterSpacing: 4,
                    fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  TextStyle _caption(ColorScheme cs) => TextStyle(
      fontSize: 11,
      letterSpacing: 1.5,
      fontWeight: FontWeight.w700,
      color: cs.onSurface.withValues(alpha: 0.55));

  Widget _dashes(ColorScheme cs) => LayoutBuilder(
        builder: (context, c) {
          final n = (c.maxWidth / 10).floor();
          return Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(
              n,
              (_) => Container(
                  width: 5,
                  height: 1.5,
                  color: cs.onSurface.withValues(alpha: 0.25)),
            ),
          );
        },
      );
}

class _BarcodePainter extends CustomPainter {
  final String code;
  final Color color;
  _BarcodePainter(this.code, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final widths = <int>[];
    for (var i = 0; i < code.length * 6; i++) {
      final c = code.codeUnitAt(i % code.length);
      widths.add(1 + ((c >> (i % 5)) & 1) + (i % 3 == 0 ? 1 : 0));
    }
    final total = widths.fold<int>(0, (a, b) => a + b);
    final unit = size.width / total;
    var x = 0.0;
    final paint = Paint()..color = color;
    for (var i = 0; i < widths.length; i++) {
      final w = widths[i] * unit;
      if (i.isEven) {
        canvas.drawRect(Rect.fromLTWH(x, 0, w, size.height), paint);
      }
      x += w;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}