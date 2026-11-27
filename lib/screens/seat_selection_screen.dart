import 'package:flutter/material.dart' hide Text;
import 'package:cinora/widgets/cinora_text.dart';
import '../models/booking_models.dart';
import '../services/cinema_data.dart';
import '../services/db_service.dart';
import '../widgets/booking_widgets.dart';
import 'guest_details_screen.dart';

const _gold = Color(0xFFFFC542);

class SeatSelectionScreen extends StatefulWidget {
  final Showtime showtime;
  const SeatSelectionScreen(this.showtime, {super.key});

  @override
  State<SeatSelectionScreen> createState() => _SeatSelectionScreenState();
}

class _SeatSelectionScreenState extends State<SeatSelectionScreen> {
  static const maxSeats = 8;
  late Future<Set<String>> _occupied;
  final List<String> _selected = [];
  bool _showBest = true;

  @override
  void initState() {
    super.initState();
    _occupied = _load();
  }

  Future<Set<String>> _load() async {
    final booked = await DbService.instance.bookedSeats(widget.showtime.id);
    return {...CinemaData.randomOccupied(widget.showtime), ...booked};
  }

  void _reload() => setState(() {
        _selected.clear();
        _occupied = _load();
      });

  void _toggle(String seat) {
    if (_selected.contains(seat)) {
      setState(() => _selected.remove(seat));
    } else if (_selected.length >= maxSeats) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('You can book up to 8 seats at once')));
    } else {
      setState(() => _selected.add(seat));
    }
  }

  int _cmp(String a, String b) {
    final r = a.codeUnitAt(0).compareTo(b.codeUnitAt(0));
    return r != 0
        ? r
        : int.parse(a.substring(1)).compareTo(int.parse(b.substring(1)));
  }

  // ---- best view logic ----
  double _rowDist(int r) {
    final h = widget.showtime.hall;
    return (r - (h.rows - 1) * 0.62).abs() / h.rows;
  }

  double _colDist(int c) {
    final h = widget.showtime.hall;
    return (c - 1 - (h.cols - 1) / 2).abs() / h.cols;
  }

  bool _isBest(int r, int c) => _rowDist(r) <= 0.17 && _colDist(c) <= 0.22;
  double _score(int r, int c) => _rowDist(r) * 1.2 + _colDist(c);

  String? _topPick(Set<String> occ) {
    final h = widget.showtime.hall;
    String? top;
    var best = double.infinity;
    for (var r = 0; r < h.rows; r++) {
      for (var c = 1; c <= h.cols; c++) {
        final name = CinemaData.seatName(r, c);
        if (occ.contains(name)) continue;
        final s = _score(r, c);
        if (s < best) {
          best = s;
          top = name;
        }
      }
    }
    return top;
  }

  void _autoPick(int n, Set<String> occ) {
    final h = widget.showtime.hall;
    List<String>? best;
    var bestScore = double.infinity;
    for (var r = 0; r < h.rows; r++) {
      for (var s = 1; s + n - 1 <= h.cols; s++) {
        final seats = [for (var k = 0; k < n; k++) CinemaData.seatName(r, s + k)];
        if (seats.any(occ.contains)) continue;
        var score = 0.0;
        for (var k = 0; k < n; k++) {
          score += _score(r, s + k);
        }
        if (score < bestScore) {
          bestScore = score;
          best = seats;
        }
      }
    }
    if (best == null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('No $n seats together are free in this hall')));
      return;
    }
    final picked = best;
    setState(() {
      _selected
        ..clear()
        ..addAll(picked);
    });
  }

  Future<void> _continue() async {
    if (_selected.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Select at least one seat')));
      return;
    }
    final seats = [..._selected]..sort(_cmp);
    await Navigator.push(
      context,
      MaterialPageRoute(
          builder: (_) =>
              GuestDetailsScreen(BookingDraft(widget.showtime, seats))),
    );
    if (mounted) _reload();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final s = widget.showtime;
    final sorted = [..._selected]..sort(_cmp);
    return Scaffold(
      appBar: flowAppBar(context, 'Select Your Seats'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(24, 4, 24, 24),
        children: [
          ShowtimeHeader(s),
          const SizedBox(height: 16),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 18,
            runSpacing: 8,
            children: [
              _legend('Available', cs.onSurface.withValues(alpha: 0.16),
                  cs.onSurface.withValues(alpha: 0.22)),
              _legend('Selected', cs.primary, cs.primary),
              _legend('Occupied', cs.onSurface.withValues(alpha: 0.05),
                  cs.onSurface.withValues(alpha: 0.08)),
              if (_showBest)
                _legend('Best view', _gold.withValues(alpha: 0.25), _gold),
            ],
          ),
          const SizedBox(height: 12),
          Row(children: [
            const Icon(Icons.auto_awesome, color: _gold, size: 18),
            const SizedBox(width: 8),
            const Expanded(child: Text('Highlight the best view')),
            Switch(
                value: _showBest,
                onChanged: (v) => setState(() => _showBest = v)),
          ]),
          const SizedBox(height: 8),
          CustomPaint(
            size: const Size(double.infinity, 28),
            painter: _CurvePainter(cs.onSurface.withValues(alpha: 0.4)),
          ),
          Center(
            child: Text('SCREEN',
                style: TextStyle(
                    fontSize: 11,
                    letterSpacing: 3,
                    color: cs.onSurface.withValues(alpha: 0.5))),
          ),
          const SizedBox(height: 14),
          FutureBuilder<Set<String>>(
            future: _occupied,
            builder: (context, snap) {
              if (!snap.hasData) {
                return const Padding(
                    padding: EdgeInsets.all(40),
                    child: Center(child: CircularProgressIndicator()));
              }
              final occ = snap.data!;
              return Column(
                children: [
                  _grid(occ, cs),
                  const SizedBox(height: 18),
                  Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    children: [
                      const Text('Pick for me:'),
                      for (final n in [1, 2, 3, 4])
                        ActionChip(
                          label: Text('$n'),
                          avatar: const Icon(Icons.event_seat, size: 16),
                          onPressed: () => _autoPick(n, occ),
                        ),
                    ],
                  ),
                ],
              );
            },
          ),
        ],
      ),
      bottomNavigationBar: BottomBar(
        info: Column(
          children: [
            Row(children: [
              Text(
                  '${_selected.length} Seat${_selected.length == 1 ? '' : 's'} Selected',
                  style: const TextStyle(fontWeight: FontWeight.w600)),
              const Spacer(),
              Text(money(_selected.length * s.hall.price),
                  style: const TextStyle(
                      fontSize: 22, fontWeight: FontWeight.w800)),
            ]),
            if (sorted.isNotEmpty)
              Align(
                alignment: Alignment.centerLeft,
                child: Text(sorted.join(', '),
                    style: TextStyle(
                        fontSize: 13,
                        color: cs.onSurface.withValues(alpha: 0.65))),
              ),
          ],
        ),
        label: 'Continue',
        onTap: _continue,
      ),
    );
  }

  Widget _legend(String label, Color fill, Color border) {
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Container(
        width: 18,
        height: 18,
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(5),
          border: Border.all(color: border),
        ),
      ),
      const SizedBox(width: 6),
      Text(label, style: const TextStyle(fontSize: 12)),
    ]);
  }

  Widget _grid(Set<String> occ, ColorScheme cs) {
    final h = widget.showtime.hall;
    final top = _showBest ? _topPick(occ) : null;
    final labelStyle =
        TextStyle(fontSize: 12, color: cs.onSurface.withValues(alpha: 0.6));
    return Column(
      children: [
        for (int r = 0; r < h.rows; r++)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 2.5),
            child: Row(
              children: [
                SizedBox(
                    width: 20,
                    child: Text(String.fromCharCode(65 + r),
                        textAlign: TextAlign.center, style: labelStyle)),
                for (int c = 1; c <= h.cols; c++)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(2.5),
                      child: _seat(CinemaData.seatName(r, c), occ, cs,
                          best: _showBest && _isBest(r, c),
                          star: CinemaData.seatName(r, c) == top),
                    ),
                  ),
                SizedBox(
                    width: 20,
                    child: Text(String.fromCharCode(65 + r),
                        textAlign: TextAlign.center, style: labelStyle)),
              ],
            ),
          ),
      ],
    );
  }

  Widget _seat(String name, Set<String> occ, ColorScheme cs,
      {required bool best, required bool star}) {
    final taken = occ.contains(name);
    final sel = _selected.contains(name);
    final glow = best && !taken && !sel;
    final fill = sel
        ? cs.primary
        : taken
            ? cs.onSurface.withValues(alpha: 0.05)
            : glow
                ? _gold.withValues(alpha: 0.22)
                : cs.onSurface.withValues(alpha: 0.16);
    return GestureDetector(
      onTap: taken ? null : () => _toggle(name),
      child: AspectRatio(
        aspectRatio: 1,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          decoration: BoxDecoration(
            color: fill,
            borderRadius: BorderRadius.circular(7),
            border: Border.all(
                color: sel
                    ? cs.primary
                    : glow
                        ? _gold
                        : cs.onSurface.withValues(alpha: taken ? 0.08 : 0.22),
                width: glow ? 1.8 : 1),
            boxShadow: glow
                ? [
                    BoxShadow(
                        color: _gold.withValues(alpha: star ? 0.7 : 0.35),
                        blurRadius: star ? 12 : 7)
                  ]
                : null,
          ),
          child: taken
              ? Icon(Icons.close,
                  size: 12, color: cs.onSurface.withValues(alpha: 0.25))
              : sel
                  ? const Icon(Icons.check, size: 14, color: Colors.white)
                  : (glow && star
                      ? const Icon(Icons.star_rounded, size: 15, color: _gold)
                      : null),
        ),
      ),
    );
  }
}

class _CurvePainter extends CustomPainter {
  final Color color;
  _CurvePainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(size.width * 0.06, size.height)
      ..quadraticBezierTo(size.width / 2, 0, size.width * 0.94, size.height);
    canvas.drawPath(
        path,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4
          ..strokeCap = StrokeCap.round);
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}