import 'package:flutter/material.dart' hide Text;
import 'package:cinora/widgets/cinora_text.dart';
import '../models/booking_models.dart';
import '../services/db_service.dart';
import '../theme.dart';
import '../widgets/movie_widgets.dart';
import 'ticket_screen.dart';

class MyTicketsScreen extends StatefulWidget {
  const MyTicketsScreen({super.key});

  @override
  State<MyTicketsScreen> createState() => _MyTicketsScreenState();
}

class _MyTicketsScreenState extends State<MyTicketsScreen> {
  late Future<List<Booking>> _future = DbService.instance.bookings();
  int _tab = 0;

  void _reload() => setState(() => _future = DbService.instance.bookings());

  Widget _pill(String label, int i, ColorScheme cs) {
    final sel = _tab == i;
    return GestureDetector(
      onTap: () => setState(() => _tab = i),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 10),
        decoration: BoxDecoration(
          color: sel ? cs.primary : cs.surface,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Text(label,
            style: TextStyle(
                color: sel ? Colors.white : cs.onSurface,
                fontWeight: FontWeight.w600)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        scrolledUnderElevation: 0,
        title: Text('My Tickets', style: AppTheme.serif(26, cs.onSurface)),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 4, 24, 12),
            child: Row(children: [
              _pill('Upcoming', 0, cs),
              const SizedBox(width: 10),
              _pill('Past', 1, cs),
            ]),
          ),
          Expanded(
            child: FutureBuilder<List<Booking>>(
              future: _future,
              builder: (context, snap) {
                if (!snap.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final now = DateTime.now();
                final all = snap.data!;
                final list = _tab == 0
                    ? (all.where((b) => b.start.isAfter(now)).toList()
                      ..sort((a, b) => a.start.compareTo(b.start)))
                    : all.where((b) => !b.start.isAfter(now)).toList();
                if (list.isEmpty) {
                  return Center(
                    child: Text(
                        _tab == 0
                            ? 'No upcoming tickets.\nBook a movie from the Cinemas tab!'
                            : 'No past tickets yet.',
                        textAlign: TextAlign.center),
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(24, 4, 24, 24),
                  itemCount: list.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 14),
                  itemBuilder: (_, i) => _tile(list[i], cs),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _tile(Booking b, ColorScheme cs) {
    final faded =
        TextStyle(fontSize: 13, color: cs.onSurface.withValues(alpha: 0.7));
    return GestureDetector(
      onTap: () async {
        await Navigator.push(context,
            MaterialPageRoute(builder: (_) => TicketScreen(b)));
        _reload();
      },
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: cs.surface,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: cs.onSurface.withValues(alpha: 0.08)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child:
                  SizedBox(width: 64, height: 96, child: NetImage(b.poster)),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(b.movieTitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  Text('${fmtDay(b.start)} • ${fmtTime(b.start)}',
                      style: faded),
                  Text('${b.cinemaName} • ${b.hallName}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: faded),
                  const SizedBox(height: 4),
                  Text('Seats: ${b.seats.join(', ')}',
                      style: const TextStyle(
                          fontSize: 13, fontWeight: FontWeight.w600)),
                  Text(b.code,
                      style: TextStyle(
                          fontSize: 12,
                          letterSpacing: 1.5,
                          color: AppTheme.link(context))),
                ],
              ),
            ),
            const Icon(Icons.chevron_right),
          ],
        ),
      ),
    );
  }
}