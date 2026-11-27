import 'package:flutter/material.dart' hide Text;
import 'package:cinora/widgets/cinora_text.dart';
import '../models/booking_models.dart';
import '../services/app_settings.dart';
import '../services/db_service.dart';
import '../services/user_data.dart';
import '../theme.dart';
import '../widgets/backdrops.dart';
import '../services/admin_data.dart';
import '../services/user_session.dart';

class AppNotification {
  final String id;
  final IconData icon;
  final Color color;
  final String title;
  final String body;
  final DateTime time;
  final bool showTime;
  AppNotification(this.id, this.icon, this.color, this.title, this.body,
      this.time, this.showTime);
}

Future<List<AppNotification>> buildNotifications() async {
  final s = AppSettings.instance;
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final list = <AppNotification>[];
  final bookings = await DbService.instance.bookings();

  for (final b in bookings) {
    if (s.notifBookings) {
        for (final n in await AdminData.instance.noticesFor(UserSession.email)) {
    list.add(AppNotification(
      'nt_${n.id}',
      n.broadcast ? Icons.campaign_outlined : Icons.event_busy,
      const Color(0xFFE23B52),
      n.title,
      n.body,
      n.at,
      true,
    ));
  }
      list.add(AppNotification(
        'bk_${b.code}',
        Icons.confirmation_number_outlined,
        const Color(0xFF2ECC71),
        b.payAtCinema ? 'Seats reserved' : 'Booking confirmed',
        '${b.movieTitle} • ${fmtDay(b.start)}, ${fmtTime(b.start)} • Seats ${b.seats.join(', ')}',
        b.createdAt,
        true,
      ));
    }
    final until = b.start.difference(now);
    if (s.notifReminders && !until.isNegative) {
      if (until.inHours <= 24) {
        final left = until.inHours >= 1
            ? 'in ${until.inHours} hour${until.inHours == 1 ? '' : 's'}'
            : 'in ${until.inMinutes} minutes';
        list.add(AppNotification(
          'rem_${b.code}',
          Icons.alarm,
          const Color(0xFFF5A623),
          'Your show starts $left',
          '${b.movieTitle} at ${b.cinemaName}, ${b.hallName}. Seats ${b.seats.join(', ')}.',
          now,
          false,
        ));
      }
      if (b.payAtCinema) {
        list.add(AppNotification(
          'pay_${b.code}',
          Icons.storefront_outlined,
          const Color(0xFFF5A623),
          'Pay at the counter',
          'Pay ${money(b.total)} for ${b.movieTitle} at least 20 minutes before the show.',
          b.createdAt.add(const Duration(seconds: 1)),
          true,
        ));
      }
    }
  }

  if (s.notifReleases) {
    for (final m in UserData.instance.watchlist) {
      final r = m.release;
      if (r == null) continue;
      final days = r.difference(today).inDays;
      if (days < 0 || days > 30) continue;
      list.add(AppNotification(
        'rel_${m.id}',
        Icons.movie_creation_outlined,
        const Color(0xFFE23B52),
        days == 0 ? '${m.title} is out today' : '${m.title} is coming soon',
        days == 0
            ? 'It is on your watchlist. Book your seats now.'
            : 'Releases in $days day${days == 1 ? '' : 's'}. It is on your watchlist.',
        now,
        false,
      ));
    }
  }

  list.add(AppNotification(
    'welcome',
    Icons.auto_awesome,
    const Color(0xFF4A90E2),
    'Welcome to Cinora',
    'Book seats, pre-order snacks, and keep track of every movie you love.',
    DateTime(2000),
    false,
  ));

  list.sort((a, b) => b.time.compareTo(a.time));
  return list;
}

String _ago(DateTime t) {
  final d = DateTime.now().difference(t);
  if (d.inMinutes < 1) return 'Just now';
  if (d.inMinutes < 60) return '${d.inMinutes} min ago';
  if (d.inHours < 24) return '${d.inHours} h ago';
  return '${d.inDays} d ago';
}

class NotificationBell extends StatelessWidget {
  const NotificationBell({super.key});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.push(context,
          MaterialPageRoute(builder: (_) => const NotificationsScreen())),
      child: const Icon(Icons.notifications_none),
    );
  }
}

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  late final Future<List<AppNotification>> _future = buildNotifications();

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
        return BackdropScaffold(
      style: BackdropStyle.soft,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        scrolledUnderElevation: 0,
        title: Text('Notifications', style: AppTheme.serif(24, cs.onSurface)),
        actions: [
          FutureBuilder<List<AppNotification>>(
            future: _future,
            builder: (context, snap) => TextButton(
              onPressed: snap.hasData
                  ? () => AppSettings.instance.update(() =>
                      AppSettings.instance.readNotifs
                          .addAll(snap.data!.map((n) => n.id)))
                  : null,
              child: const Text('Mark all read'),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: FutureBuilder<List<AppNotification>>(
        future: _future,
        builder: (context, snap) {
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final list = snap.data!;
          return ListenableBuilder(
            listenable: AppSettings.instance,
            builder: (context, _) => ListView.separated(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
              itemCount: list.length + 1,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (_, i) {
                if (i == list.length) {
                  return Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                        'Choose which alerts you get in Settings → Notifications.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontSize: 12,
                            color: cs.onSurface.withValues(alpha: 0.55))),
                  );
                }
                final n = list[i];
                final unread = !AppSettings.instance.readNotifs.contains(n.id);
                return GestureDetector(
                  onTap: () => AppSettings.instance
                      .update(() => AppSettings.instance.readNotifs.add(n.id)),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: cs.surface,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                          color: unread
                              ? n.color.withValues(alpha: 0.5)
                              : cs.onSurface.withValues(alpha: 0.08)),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                              color: n.color.withValues(alpha: 0.15),
                              shape: BoxShape.circle),
                          child: Icon(n.icon, color: n.color, size: 22),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(children: [
                                Expanded(
                                  child: Text(n.title,
                                      style: TextStyle(
                                          fontWeight: unread
                                              ? FontWeight.w700
                                              : FontWeight.w500)),
                                ),
                                if (unread)
                                  Container(
                                    width: 9,
                                    height: 9,
                                    decoration: BoxDecoration(
                                        color: n.color, shape: BoxShape.circle),
                                  ),
                              ]),
                              const SizedBox(height: 3),
                              Text(n.body,
                                  style: TextStyle(
                                      fontSize: 13,
                                      height: 1.35,
                                      color:
                                          cs.onSurface.withValues(alpha: 0.7))),
                              if (n.showTime) ...[
                                const SizedBox(height: 6),
                                Text(_ago(n.time),
                                    style: TextStyle(
                                        fontSize: 11,
                                        color: cs.onSurface
                                            .withValues(alpha: 0.5))),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}