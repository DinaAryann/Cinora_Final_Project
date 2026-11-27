import 'package:flutter/material.dart' hide Text;
import 'package:cinora/widgets/cinora_text.dart';
import '../models/booking_models.dart';
import '../services/db_service.dart';
import '../theme.dart';
import '../services/cinema_data.dart';
import '../widgets/backdrops.dart';


Color _tierColor(String t) => t == 'Gold'
    ? const Color(0xFFFFC542)
    : t == 'Silver'
        ? const Color(0xFFC9D1D9)
        : const Color(0xFFCD7F32);

class PointsCard extends StatelessWidget {
  const PointsCard({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: DbService.instance,
      builder: (context, _) => FutureBuilder<PointsInfo>(
        future: DbService.instance.pointsInfo(),
        builder: (context, snap) {
          final info = snap.data ?? const PointsInfo(0, 0);
          return GestureDetector(
            onTap: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const PointsScreen())),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                gradient: const LinearGradient(
                  colors: [Color(0xFF7A1320), Color(0xFF3A0A10)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Row(children: [
                const Text('🍿', style: TextStyle(fontSize: 34)),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Popcorn Points',
                          style: TextStyle(color: Colors.white70, fontSize: 12)),
                      Text('${info.balance}',
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 28,
                              fontWeight: FontWeight.w800)),
                    ],
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                  decoration: BoxDecoration(
                    color: _tierColor(info.tier).withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: _tierColor(info.tier)),
                  ),
                  child: Text(info.tier,
                      style: TextStyle(
                          color: _tierColor(info.tier),
                          fontWeight: FontWeight.w800,
                          fontSize: 12)),
                ),
                const SizedBox(width: 6),
                const Icon(Icons.chevron_right, color: Colors.white70),
              ]),
            ),
          );
        },
      ),
    );
  }
}

class PointsScreen extends StatelessWidget {
  const PointsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
       return BackdropScaffold(
      style: BackdropStyle.soft,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        scrolledUnderElevation: 0,
        title: Text('Popcorn Points', style: AppTheme.serif(24, cs.onSurface)),
      ),
      body: ListenableBuilder(
        listenable: DbService.instance,
        builder: (context, _) => FutureBuilder<List<dynamic>>(
          future: Future.wait([
            DbService.instance.pointsInfo(),
            DbService.instance.pointsHistory(),
          ]),
          builder: (context, snap) {
            if (!snap.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final info = snap.data![0] as PointsInfo;
            final history = snap.data![1] as List<PointsEntry>;
            final tc = _tierColor(info.tier);
            return ListView(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(26),
                    gradient: const LinearGradient(
                      colors: [Color(0xFF7A1320), Color(0xFF2A070B)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 5),
                          decoration: BoxDecoration(
                            color: tc.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: tc),
                          ),
                          child: Text('${info.tier} member',
                              style: TextStyle(
                                  color: tc,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 12)),
                        ),
                        const Spacer(),
                        const Text('🍿', style: TextStyle(fontSize: 34)),
                      ]),
                      const SizedBox(height: 14),
                      Text('${info.balance}',
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 56,
                              fontWeight: FontWeight.w900,
                              height: 1)),
                      const Text('points available',
                          style: TextStyle(color: Colors.white70)),
                      const SizedBox(height: 6),
                      Text(
                          'Worth ${money(info.balance / BookingDraft.pointsPerDollar)} off your snacks',
                          style: const TextStyle(
                              color: Color(0xFFFFC542),
                              fontWeight: FontWeight.w700)),
                      const SizedBox(height: 18),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: info.progress,
                          minHeight: 8,
                          backgroundColor: Colors.white24,
                          color: tc,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                          info.nextTier == null
                              ? 'You reached the top tier. Enjoy!'
                              : '${info.nextTierAt! - info.lifetime} more points to reach ${info.nextTier}',
                          style: const TextStyle(
                              color: Colors.white70, fontSize: 12)),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                Text('How it works', style: AppTheme.serif(22, cs.onSurface)),
                const SizedBox(height: 10),
                _how('🎟️',
                    'Earn 1 point for every \$1 you spend, plus 10 bonus points on each booking.',
                    cs),
                _how('🍿',
                    'Redeem 20 points for \$1 off your snacks at checkout.', cs),
                _how('🏅', 'Reach Silver at 300 points and Gold at 800.', cs),
                const SizedBox(height: 14),
                Text('History', style: AppTheme.serif(22, cs.onSurface)),
                const SizedBox(height: 10),
                if (history.isEmpty)
                  const Text('Book a movie to start earning points.')
                else
                  for (final h in history)
                    Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: cs.surface,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                            color: cs.onSurface.withValues(alpha: 0.08)),
                      ),
                      child: Row(children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                  h.delta > 0
                                      ? 'Earned from booking'
                                      : 'Redeemed on snacks',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w600)),
                              Text('${h.movieTitle ?? ''} • ${fmtShort(h.date)}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                      fontSize: 12,
                                      color: cs.onSurface
                                          .withValues(alpha: 0.6))),
                            ],
                          ),
                        ),
                        Text('${h.delta > 0 ? '+' : ''}${h.delta}',
                            style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: h.delta > 0
                                    ? const Color(0xFF2ECC71)
                                    : AppTheme.link(context))),
                      ]),
                    ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _how(String emoji, String text, ColorScheme cs) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(emoji, style: const TextStyle(fontSize: 22)),
          const SizedBox(width: 12),
          Expanded(child: Text(text, style: const TextStyle(height: 1.4))),
        ]),
      );
}