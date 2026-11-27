import 'dart:async';
import 'package:flutter/material.dart' hide Text;
import 'package:cinora/widgets/cinora_text.dart';
import '../models/booking_models.dart';
import '../models/movie.dart';
import '../services/admin_data.dart';
import '../services/admin_ops.dart';
import '../services/tmdb_service.dart';
import '../theme.dart';
import '../widgets/admin_widgets.dart';
import '../widgets/backdrops.dart';
import '../widgets/movie_widgets.dart';

class AdminShowtimesScreen extends StatefulWidget {
  final Cinema cinema;
  const AdminShowtimesScreen({super.key, required this.cinema});

  @override
  State<AdminShowtimesScreen> createState() => _AdminShowtimesScreenState();
}

class _AdminShowtimesScreenState extends State<AdminShowtimesScreen> {
  late final List<DateTime> _days = List.generate(8, (i) {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day).add(Duration(days: i));
  });
  int _day = 0;
  late Future<List<ShowRow>> _f = AdminOps.showsFor(widget.cinema, _days[0]);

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
      _f = AdminOps.showsFor(widget.cinema, _days[_day]);
    });
  }

  void _snack(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  Future<void> _add() async {
    final cs = Theme.of(context).colorScheme;
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: cs.surface,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (_) => _AddSheet(cinema: widget.cinema, day: _days[_day]),
    );
    if (ok == true) {
      AdminRefresh.instance.bump();
      _snack('Showtime added');
    }
  }

  Future<void> _editPrice(ShowRow r) async {
    final c = TextEditingController(text: r.show.hall.price.toStringAsFixed(2));
    final v = await showDialog<double>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Ticket price'),
        content: TextField(
          controller: c,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(prefixText: '\$ '),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              final p = double.tryParse(c.text.trim());
              if (p == null || p < 1 || p > 100) return;
              Navigator.pop(ctx, p);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (v == null) return;
    await AdminData.instance.setPrice(r.show.id, v);
    await AdminData.instance.log('Changed price',
        '${r.show.movie.title} • ${fmtDay(r.show.start)} ${fmtTime(r.show.start)} → ${money(v)}');
    AdminRefresh.instance.bump();
    _snack('Price updated');
  }

  Future<void> _cancel(ShowRow r) async {
    final n = await AdminOps.bookingsOnShow(r.show.id);
    if (!mounted) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cancel this showtime?'),
        content: Text(n == 0
            ? 'No online bookings are affected.'
            : '$n online booking${n == 1 ? '' : 's'} will be cancelled, refunded in full, and the customers notified.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Keep it')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Cancel showtime')),
        ],
      ),
    );
    if (ok != true) return;
    final refunded = await AdminOps.cancelShowtime(r.show);
    AdminRefresh.instance.bump();
    _snack('Showtime cancelled • $refunded booking${refunded == 1 ? '' : 's'} refunded');
  }

  Future<void> _restore(ShowRow r) async {
    await AdminData.instance.setCancelled(r.show.id, false);
    await AdminData.instance.log('Restored showtime',
        '${r.show.movie.title} • ${fmtDay(r.show.start)} ${fmtTime(r.show.start)}');
    AdminRefresh.instance.bump();
    _snack('Showtime restored');
  }

  void _actions(ShowRow r) {
    final cs = Theme.of(context).colorScheme;
    showModalBottomSheet(
      context: context,
      backgroundColor: cs.surface,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(r.show.movie.title, style: AppTheme.serif(22, cs.onSurface)),
              const SizedBox(height: 4),
              Text(
                  '${fmtDay(r.show.start)} • ${fmtTime(r.show.start)} • ${r.show.hall.name} • ${money(r.show.hall.price)}',
                  style: TextStyle(color: cs.onSurface.withValues(alpha: 0.65))),
              const SizedBox(height: 4),
              Text(
                  '${r.sold}/${r.capacity} seats • ${r.booked} sold online',
                  style: TextStyle(color: cs.onSurface.withValues(alpha: 0.65))),
              const SizedBox(height: 12),
              if (r.cancelled)
                ListTile(
                  leading: const Icon(Icons.restore),
                  title: const Text('Restore showtime'),
                  onTap: () {
                    Navigator.pop(ctx);
                    _restore(r);
                  },
                )
              else ...[
                ListTile(
                  leading: const Icon(Icons.price_change_outlined),
                  title: const Text('Change ticket price'),
                  onTap: () {
                    Navigator.pop(ctx);
                    _editPrice(r);
                  },
                ),
                ListTile(
                  leading: Icon(Icons.event_busy, color: AppTheme.link(context)),
                  title: Text('Cancel showtime',
                      style: TextStyle(color: AppTheme.link(context))),
                  onTap: () {
                    Navigator.pop(ctx);
                    _cancel(r);
                  },
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return BackdropScaffold(
      style: BackdropStyle.soft,
      body: SafeArea(
        child: Column(
          children: [
            AdminHeader(
              title: 'Showtimes',
              subtitle: widget.cinema.name,
              trailing: FilledButton.icon(
                style: FilledButton.styleFrom(shape: const StadiumBorder()),
                onPressed: _add,
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Add'),
              ),
            ),
            SizedBox(
              height: 74,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 4),
                itemCount: _days.length,
                separatorBuilder: (_, __) => const SizedBox(width: 10),
                itemBuilder: (_, i) {
                  final d = _days[i];
                  final sel = i == _day;
                  return GestureDetector(
                    onTap: () {
                      setState(() => _day = i);
                      _reload();
                    },
                    child: Container(
                      width: 62,
                      decoration: BoxDecoration(
                        color: sel ? cs.primary : cs.surface,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                            color: cs.onSurface.withValues(alpha: 0.1)),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(i == 0 ? 'Today' : fmtWeekday(d),
                              style: TextStyle(
                                  fontSize: 11,
                                  color: sel
                                      ? Colors.white
                                      : cs.onSurface.withValues(alpha: 0.7))),
                          const SizedBox(height: 2),
                          Text(fmtShort(d),
                              style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: sel ? Colors.white : cs.onSurface)),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            Expanded(
              child: FutureBuilder<List<ShowRow>>(
                future: _f,
                builder: (context, snap) {
                  if (snap.hasError) {
                    return const Center(child: Text('Could not load showtimes.'));
                  }
                  if (!snap.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final rows = snap.data!;
                  return ListView(
                    padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
                    children: [
                      for (final h in widget.cinema.halls) ...[
                        _hallHeader(h, cs),
                        ...(() {
                          final mine =
                              rows.where((r) => r.show.hall.name == h.name).toList();
                          if (mine.isEmpty) {
                            return [
                              Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: Text('No shows scheduled',
                                    style: TextStyle(
                                        fontSize: 12,
                                        color: cs.onSurface.withValues(alpha: 0.5))),
                              )
                            ];
                          }
                          return mine.map((r) => _tile(r, cs)).toList();
                        })(),
                      ],
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _hallHeader(Hall h, ColorScheme cs) => Padding(
        padding: const EdgeInsets.only(top: 12, bottom: 8),
        child: Row(children: [
          Text(h.name, style: AppTheme.serif(19, cs.onSurface)),
          const SizedBox(width: 8),
          StatusPill(h.type, cs.primary),
          const Spacer(),
          Text('${h.rows * h.cols} seats',
              style: TextStyle(
                  fontSize: 12, color: cs.onSurface.withValues(alpha: 0.55))),
        ]),
      );

  Widget _tile(ShowRow r, ColorScheme cs) {
    final grey = cs.onSurface.withValues(alpha: 0.5);
    return GestureDetector(
      onTap: () => _actions(r),
      child: Opacity(
        opacity: r.cancelled ? 0.55 : 1,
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
              child: SizedBox(
                  width: 42, height: 62, child: NetImage(r.show.movie.poster)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(fmtTime(r.show.start),
                    style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                        decoration:
                            r.cancelled ? TextDecoration.lineThrough : null)),
                Text(r.show.movie.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                Text('${r.sold}/${r.capacity} seats • ${r.booked} online',
                    style: TextStyle(fontSize: 12, color: grey)),
              ]),
            ),
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text(money(r.show.hall.price),
                  style: const TextStyle(fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              if (r.cancelled)
                StatusPill('Cancelled', grey)
              else
                Icon(Icons.more_horiz, color: grey),
            ]),
          ]),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------

class _AddSheet extends StatefulWidget {
  final Cinema cinema;
  final DateTime day;
  const _AddSheet({required this.cinema, required this.day});

  @override
  State<_AddSheet> createState() => _AddSheetState();
}

class _AddSheetState extends State<_AddSheet> {
  final _q = TextEditingController();
  final _price = TextEditingController();
  Timer? _t;
  Future<List<Movie>> _list = TmdbService.nowPlaying();
  Movie? _movie;
  late Hall _hall = widget.cinema.halls.first;
  late DateTime _date = widget.day;
  TimeOfDay _time = const TimeOfDay(hour: 19, minute: 0);
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _price.text = _hall.price.toStringAsFixed(2);
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  void _search(String v) {
    _t?.cancel();
    _t = Timer(const Duration(milliseconds: 300), () {
      final q = v.trim();
      setState(() {
        _list = q.isEmpty ? TmdbService.nowPlaying() : TmdbService.search(q);
      });
    });
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 120)),
    );
    if (d != null) setState(() => _date = d);
  }

  Future<void> _pickTime() async {
    final t = await showTimePicker(context: context, initialTime: _time);
    if (t != null) setState(() => _time = t);
  }

  Future<void> _save() async {
    final m = _movie;
    if (m == null) {
      setState(() => _error = 'Choose a movie');
      return;
    }
    final price = double.tryParse(_price.text.trim());
    if (price == null || price < 1 || price > 100) {
      setState(() => _error = 'Enter a valid price');
      return;
    }
    final start =
        DateTime(_date.year, _date.month, _date.day, _time.hour, _time.minute);
    if (!start.isAfter(DateTime.now().add(const Duration(minutes: 30)))) {
      setState(() => _error = 'Pick a time at least 30 minutes from now');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    // one hall cannot run two films at once (assume ~2.5 h per show)
    final rows = await AdminOps.showsFor(widget.cinema, start);
    for (final r in rows) {
      if (r.cancelled || r.show.hall.name != _hall.name) continue;
      if (r.show.start.difference(start).inMinutes.abs() < 150) {
        if (!mounted) return;
        setState(() {
          _busy = false;
          _error =
              '${_hall.name} is busy at ${fmtTime(r.show.start)} (${r.show.movie.title})';
        });
        return;
      }
    }
    await AdminData.instance.addExtra(ExtraShowtime(
      id: 'x_${widget.cinema.id}_${m.id}_${start.millisecondsSinceEpoch}',
      cinemaId: widget.cinema.id,
      hallName: _hall.name,
      movieId: m.id,
      movieTitle: m.title,
      posterPath: m.posterPath,
      rating: m.rating,
      overview: m.overview,
      genreIds: m.genreIds,
      releaseDate: m.releaseDate,
      start: start,
      price: price,
    ));
    await AdminData.instance.log('Added showtime',
        '${m.title} • ${widget.cinema.name} • ${_hall.name} • ${fmtDay(start)} ${fmtTime(start)} • ${money(price)}');
    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: EdgeInsets.fromLTRB(
          24, 20, 24, MediaQuery.of(context).viewInsets.bottom + 20),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Add showtime', style: AppTheme.serif(24, cs.onSurface)),
            const SizedBox(height: 12),
            TextField(
              controller: _q,
              onChanged: _search,
              decoration: InputDecoration(
                hintText: 'Search a movie...',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: cs.onSurface.withValues(alpha: 0.06),
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 200,
              child: FutureBuilder<List<Movie>>(
                future: _list,
                builder: (context, snap) {
                  if (!snap.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final list = snap.data!;
                  if (list.isEmpty) {
                    return const Center(child: Text('No movies found'));
                  }
                  return ListView.builder(
                    itemCount: list.length,
                    itemBuilder: (_, i) {
                      final m = list[i];
                      final sel = _movie?.id == m.id;
                      return ListTile(
                        dense: true,
                        selected: sel,
                        selectedTileColor: cs.primary.withValues(alpha: 0.15),
                        leading: ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: SizedBox(
                              width: 32, height: 46, child: NetImage(m.poster)),
                        ),
                        title: Text(m.title,
                            maxLines: 1, overflow: TextOverflow.ellipsis),
                        trailing: sel ? const Icon(Icons.check_circle) : null,
                        onTap: () => setState(() => _movie = m),
                      );
                    },
                  );
                },
              ),
            ),
            const SizedBox(height: 8),
            Text('Hall', style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Wrap(spacing: 8, children: [
              for (final h in widget.cinema.halls)
                ChoiceChip(
                  label: Text('${h.name} • ${h.type}'),
                  selected: _hall.name == h.name,
                  onSelected: (_) => setState(() {
                    _hall = h;
                    _price.text = h.price.toStringAsFixed(2);
                  }),
                ),
            ]),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _pickDate,
                  icon: const Icon(Icons.calendar_today, size: 16),
                  label: Text(fmtDay(_date)),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _pickTime,
                  icon: const Icon(Icons.schedule, size: 16),
                  label: Text(_time.format(context)),
                ),
              ),
            ]),
            const SizedBox(height: 10),
            TextField(
              controller: _price,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                  prefixText: '\$ ', labelText: 'Ticket price'),
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(_error!,
                    style: TextStyle(
                        color: AppTheme.link(context),
                        fontWeight: FontWeight.w600)),
              ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                    shape: const StadiumBorder()),
                onPressed: _busy ? null : _save,
                child: Text(_busy ? 'Saving...' : 'Add showtime'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}