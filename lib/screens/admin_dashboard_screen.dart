import 'package:flutter/material.dart' hide Text;
import 'package:cinora/widgets/cinora_text.dart';
import '../models/booking_models.dart';
import '../services/admin_ops.dart';
import '../theme.dart';
import '../widgets/admin_widgets.dart';
import '../widgets/backdrops.dart';
import '../widgets/movie_widgets.dart';
import '../services/user_session.dart';

/// [cinema] = one cinema (cinema admin). null = whole platform (super admin).
class AdminDashboardScreen extends StatefulWidget {
  final Cinema? cinema;
  final bool embedded;
  const AdminDashboardScreen({super.key, this.cinema, this.embedded = false});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  static const _green = Color(0xFF2ECC71);
  static const _red = Color(0xFFE23B52);
  static const _amber = Color(0xFFF5A623);

  late Future<Dashboard> _f = AdminOps.dashboard(widget.cinema);

  @override
  void initState() {
    super.initState();
    AdminRefresh.instance.addListener(_reload);
  }

  @override
  void dispose() {
    AdminRefresh.instance.removeListener(_reload);
    super.dispose();
  }

  void _reload() {
    if (!mounted) return;
    setState(() {
      _f = AdminOps.dashboard(widget.cinema);
    });
  }

  String get _greeting {
    final h = DateTime.now().hour;
    return h < 12
        ? 'Good morning'
        : h < 18
            ? 'Good afternoon'
            : 'Good evening';
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final name = UserSession.name.split(' ').first;
    return BackdropScaffold(
      style: BackdropStyle.soft,
      appBar: widget.embedded
          ? AppBar(
              backgroundColor: Colors.transparent,
              scrolledUnderElevation: 0,
              title: Text(widget.cinema?.name ?? 'Platform'),
            )
          : null,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            _reload();
            await _f;
          },
          child: FutureBuilder<Dashboard>(
            future: _f,
            builder: (context, snap) {
              final header = widget.embedded
                  ? const SizedBox(height: 4)
                  : AdminHeader(
                      title: '$_greeting, $name',
                      subtitle: widget.cinema == null
                          ? 'Platform overview • all cinemas'
                          : '${widget.cinema!.name} • ${fmtDay(DateTime.now())}',
                    );
              if (snap.hasError) {
                return ListView(children: [
                  header,
                  const SizedBox(height: 80),
                  const Center(child: Text('Could not load the dashboard.')),
                  TextButton(onPressed: _reload, child: const Text('Retry')),
                ]);
              }
              if (!snap.hasData) {
                return ListView(children: [
                  header,
                  const SizedBox(height: 120),
                  const Center(child: CircularProgressIndicator()),
                ]);
              }
              return ListView(
                padding: const EdgeInsets.only(bottom: 32),
                children: [header, ..._content(snap.data!, cs)],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _pad(Widget w) =>
      Padding(padding: const EdgeInsets.symmetric(horizontal: 24), child: w);

  List<Widget> _content(Dashboard d, ColorScheme cs) {
    final platform = widget.cinema == null;
    final up = d.revenueYesterday > 0
        ? (d.revenueToday - d.revenueYesterday) / d.revenueYesterday * 100
        : null;
    final faded = TextStyle(
        fontSize: 12, color: cs.onSurface.withValues(alpha: 0.6));

    return [
      _pad(Row(children: [
        Expanded(
          child: KpiCard(
            label: 'Revenue today',
            value: money(d.revenueToday),
            icon: Icons.payments_outlined,
            color: _green,
            sub: up == null
                ? null
                : '${up >= 0 ? '▲' : '▼'} ${up.abs().round()}% vs yesterday',
            subColor: up == null ? null : (up >= 0 ? _green : _red),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: KpiCard(
            label: 'Tickets sold today',
            value: '${d.ticketsToday}',
            icon: Icons.confirmation_number_outlined,
            color: _amber,
            sub: '${d.bookingsToday} booking${d.bookingsToday == 1 ? '' : 's'}',
          ),
        ),
      ])),
      const SizedBox(height: 12),
      _pad(Row(children: [
        Expanded(
          child: platform
              ? KpiCard(
                  label: 'Customers',
                  value: '${d.customers}',
                  icon: Icons.people_outline,
                  color: const Color(0xFF3A86FF),
                  sub: '${d.byCinema.length} active cinemas',
                )
              : KpiCard(
                  label: 'Occupancy today',
                  value: '${(d.occupancy * 100).round()}%',
                  icon: Icons.event_seat_outlined,
                  color: const Color(0xFF3A86FF),
                  sub: 'avg over ${d.shows.where((s) => !s.cancelled).length} shows',
                ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: KpiCard(
            label: 'Snacks today',
            value: money(d.snacksToday),
            icon: Icons.local_cafe_outlined,
            color: const Color(0xFFB5179E),
            sub: '${d.preOrdersToday} pre-order${d.preOrdersToday == 1 ? '' : 's'} for tonight',
          ),
        ),
      ])),
      const AdminSection('Revenue • last 7 days'),
      _pad(AdminCard(
        padding: const EdgeInsets.fromLTRB(12, 18, 12, 10),
        child: Column(children: [
          RevenueChart(d.last7),
          const SizedBox(height: 8),
          Row(children: [
            Text('All-time: ${money(d.revenueTotal)}', style: faded),
            const Spacer(),
            Text('${d.ticketsTotal} tickets • ${d.bookingsTotal} bookings',
                style: faded),
          ]),
        ]),
      )),
      if (platform && d.byCinema.isNotEmpty) ...[
        const AdminSection('Revenue by cinema'),
        _pad(AdminCard(
          child: Column(children: [
            for (final c in d.byCinema) _cinemaBar(c, d.byCinema.first.revenue),
          ]),
        )),
      ],
      const AdminSection('Top movies • 7 days'),
      _pad(d.topMovies.isEmpty
          ? AdminCard(
              child: Text(
                  'No sales yet. Use the ⋮ menu → "Generate demo data" to fill the charts.',
                  style: faded))
          : AdminCard(
              child: Column(children: [
                for (final m in d.topMovies) _movieRow(m, d.topMovies.first.tickets),
              ]),
            )),
      if (!platform) ...[
        const AdminSection("Today's shows"),
        if (d.shows.isEmpty)
          _pad(AdminCard(child: Text('No showtimes today.', style: faded)))
        else
          _pad(Column(children: [for (final s in d.shows) _showTile(s, cs)])),
      ],
    ];
  }

  Widget _cinemaBar(CinemaStat c, double maxRev) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(
              child: Text(c.name,
                  style: const TextStyle(fontWeight: FontWeight.w700))),
          Text(money(c.revenue),
              style: const TextStyle(fontWeight: FontWeight.w800)),
        ]),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: maxRev <= 0 ? 0 : c.revenue / maxRev,
            minHeight: 8,
            backgroundColor: cs.onSurface.withValues(alpha: 0.08),
            color: cs.primary,
          ),
        ),
        const SizedBox(height: 2),
        Text('${c.tickets} tickets',
            style: TextStyle(
                fontSize: 11, color: cs.onSurface.withValues(alpha: 0.55))),
      ]),
    );
  }

  Widget _movieRow(MovieStat m, int maxTix) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: SizedBox(width: 38, height: 56, child: NetImage(m.poster)),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(m.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(5),
              child: LinearProgressIndicator(
                value: maxTix <= 0 ? 0 : m.tickets / maxTix,
                minHeight: 6,
                backgroundColor: cs.onSurface.withValues(alpha: 0.08),
                color: AppTheme.link(context),
              ),
            ),
          ]),
        ),
        const SizedBox(width: 12),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text('${m.tickets} tix',
              style: const TextStyle(fontWeight: FontWeight.w800)),
          Text(money(m.revenue),
              style: TextStyle(
                  fontSize: 11, color: cs.onSurface.withValues(alpha: 0.6))),
        ]),
      ]),
    );
  }

  Widget _showTile(ShowRow r, ColorScheme cs) {
    final now = DateTime.now();
    final occ = r.occupancy;
    final grey = cs.onSurface.withValues(alpha: 0.5);
    final color = r.cancelled
        ? grey
        : occ >= 0.9
            ? _red
            : occ >= 0.7
                ? _amber
                : _green;
    final pill = r.cancelled
        ? 'Cancelled'
        : r.show.start.isBefore(now)
            ? 'Started'
            : occ >= 0.9
                ? 'Almost full'
                : occ >= 0.7
                    ? 'Selling fast'
                    : 'Open';
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: cs.onSurface.withValues(alpha: 0.08)),
      ),
      child: Row(children: [
        SizedBox(
          width: 66,
          child: Text(fmtTime(r.show.start),
              style: TextStyle(
                  fontWeight: FontWeight.w800,
                  decoration: r.cancelled ? TextDecoration.lineThrough : null)),
        ),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(r.show.movie.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w700)),
            Text('${r.show.hall.name} • ${r.show.hall.type}',
                style: TextStyle(
                    fontSize: 12, color: cs.onSurface.withValues(alpha: 0.6))),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(5),
              child: LinearProgressIndicator(
                value: occ.clamp(0.0, 1.0).toDouble(),
                minHeight: 6,
                backgroundColor: cs.onSurface.withValues(alpha: 0.08),
                color: color,
              ),
            ),
          ]),
        ),
        const SizedBox(width: 12),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text('${r.sold}/${r.capacity}',
              style: const TextStyle(fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          StatusPill(pill, color),
        ]),
      ]),
    );
  }
}