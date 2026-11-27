import 'package:flutter/material.dart' hide Text;
import 'package:cinora/widgets/cinora_text.dart';
import 'package:flutter/services.dart';
import '../models/booking_models.dart';
import '../services/app_settings.dart';
import '../services/cinema_data.dart';
import '../theme.dart';
import '../widgets/auth_widgets.dart';
import '../widgets/booking_widgets.dart';
import '../widgets/snack_art.dart';
import 'payment_screen.dart';

const _desc = {
  'pop_s': 'Perfect for one. Freshly popped and lightly salted.',
  'pop_m': 'Our most popular size, golden and buttery.',
  'pop_l': 'Big enough to share with the whole row.',
  'pop_c': 'Crunchy, sweet caramel coating.',
  'soda': 'Ice-cold fountain soda, 500 ml.',
  'tea': 'Peach iced tea with a slice of lemon, 500 ml.',
  'water': 'Still mineral water, 500 ml.',
  'juice': 'Freshly squeezed orange juice, 400 ml.',
};

const _tags = {
  'pop_m': 'BESTSELLER',
  'pop_c': 'NEW',
  'combo2': 'POPULAR',
};

// What each combo would cost if bought separately (for the SAVE badge)
const _worth = {
  'combo1': ['pop_m', 'soda'],
  'combo2': ['pop_l', 'soda', 'soda'],
  'combo3': ['pop_l', 'pop_l', 'soda', 'soda', 'soda', 'soda'],
};

class SnacksScreen extends StatefulWidget {
  final BookingDraft draft;
  const SnacksScreen(this.draft, {super.key});

  @override
  State<SnacksScreen> createState() => _SnacksScreenState();
}

class _SnacksScreenState extends State<SnacksScreen> {
  static const cats = ['Popcorn', 'Drinks', 'Combos'];
  String _cat = 'Popcorn';

  void _change(SnackItem s, int delta) {
    final cart = widget.draft.cart;
    final q = (cart[s.id] ?? 0) + delta;
    setState(() {
      if (q <= 0) {
        cart.remove(s.id);
      } else {
        cart[s.id] = q;
      }
    });
    if (delta > 0 && AppSettings.instance.haptics) {
      HapticFeedback.selectionClick();
    }
  }

  void _next() => Navigator.push(context,
      MaterialPageRoute(builder: (_) => PaymentScreen(widget.draft)));

  double _saving(SnackItem s) {
    final w = _worth[s.id];
    if (w == null) return 0;
    final total =
        w.fold<double>(0, (a, id) => a + CinemaData.snackById(id).price);
    return total - s.price;
  }

  int _countIn(String cat) {
    var n = 0;
    for (final e in widget.draft.cart.entries) {
      if (CinemaData.snackById(e.key).category == cat) n += e.value;
    }
    return n;
  }

  void _openOrder() {
    final cs = Theme.of(context).colorScheme;
    final d = widget.draft;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: cs.surface,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) {
          final entries = d.cart.entries.toList();
          if (entries.isEmpty) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (Navigator.of(ctx).canPop()) Navigator.pop(ctx);
            });
          }
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Text('Your order', style: AppTheme.serif(24, cs.onSurface)),
                    const Spacer(),
                    TextButton(
                      onPressed: () {
                        setState(() {
                          d.cart.clear();
                        });
                        setS(() {});
                      },
                      child: const Text('Clear all'),
                    ),
                  ]),
                  const SizedBox(height: 8),
                  ConstrainedBox(
                    constraints: BoxConstraints(
                        maxHeight: MediaQuery.of(ctx).size.height * 0.45),
                    child: ListView(
                      shrinkWrap: true,
                      children: [
                        for (final e in entries)
                          _orderLine(CinemaData.snackById(e.key), e.value, cs,
                              () => setS(() {})),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  KeyValueRow('Snacks total', money(d.snacksTotal), bold: true),
                  const SizedBox(height: 12),
                  PrimaryButton(
                    label: 'Continue',
                    onTap: () {
                      Navigator.pop(ctx);
                      _next();
                    },
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _orderLine(
      SnackItem s, int q, ColorScheme cs, VoidCallback refreshSheet) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(children: [
        Container(
          width: 52,
          height: 52,
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: cs.primary.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(14),
          ),
          child: SnackArt(s),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(s.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w600)),
              Text(money(s.price * q),
                  style: TextStyle(
                      fontSize: 13,
                      color: cs.onSurface.withValues(alpha: 0.65))),
            ],
          ),
        ),
        _stepper(s, q, cs, after: refreshSheet),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final d = widget.draft;
    final items = CinemaData.snacks.where((s) => s.category == _cat).toList();
    final count = d.snackCount;

    return Scaffold(
      appBar: flowAppBar(context, 'Snack Bar'),
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          _hero(),
          _tabs(cs),
          const SizedBox(height: 16),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            child: Padding(
              key: ValueKey(_cat),
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(children: [for (final s in items) _row(s, cs)]),
            ),
          ),
          const SizedBox(height: 8),
        ],
      ),
      bottomNavigationBar: BottomBar(
        info: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: count > 0 ? _openOrder : null,
          child: Row(children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                const Icon(Icons.shopping_bag_outlined, size: 26),
                if (count > 0)
                  Positioned(
                    right: -8,
                    top: -8,
                    child: Container(
                      padding: const EdgeInsets.all(5),
                      decoration: BoxDecoration(
                          color: cs.primary, shape: BoxShape.circle),
                      child: Text('$count',
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w800)),
                    ),
                  ),
              ],
            ),
            const SizedBox(width: 14),
            Text(count > 0 ? 'View your order' : 'Nothing added yet',
                style: const TextStyle(fontWeight: FontWeight.w600)),
            if (count > 0) const Icon(Icons.keyboard_arrow_up),
            const Spacer(),
            Text(money(d.snacksTotal),
                style:
                    const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
          ]),
        ),
        label: count > 0 ? 'Continue' : 'Skip Snacks',
        onTap: _next,
      ),
    );
  }

  Widget _hero() {
    return Container(
      margin: const EdgeInsets.fromLTRB(24, 4, 24, 16),
      height: 150,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF7A1320), Color(0xFF2A070B)],
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(26),
        child: Stack(
          children: [
            Positioned(
              right: -40,
              top: -40,
              child: Container(
                width: 160,
                height: 160,
                decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.06)),
              ),
            ),
            Positioned(
              right: 8,
              top: 14,
              bottom: 4,
              child: Transform.rotate(
                angle: 0.12,
                child: SizedBox(
                    width: 130, child: SnackArt(CinemaData.snackById('pop_l'))),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 140, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Text('PRE-ORDER',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            letterSpacing: 1.5,
                            fontWeight: FontWeight.w800)),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Movie snacks,\nbetter together.',
                          style: AppTheme.serif(23, Colors.white)
                              .copyWith(height: 1.1)),
                      const SizedBox(height: 6),
                      const Text('Collect at the counter when you arrive.',
                          style: TextStyle(color: Colors.white70, fontSize: 12)),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tabs(ColorScheme cs) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: cs.surface,
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: cs.onSurface.withValues(alpha: 0.08)),
        ),
        child: Row(children: [
          for (final c in cats)
            Expanded(
              child: GestureDetector(
                onTap: () => setState(() => _cat = c),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: _cat == c ? cs.primary : Colors.transparent,
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: Text(
                    _countIn(c) > 0 ? '$c · ${_countIn(c)}' : c,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: _cat == c
                          ? Colors.white
                          : cs.onSurface.withValues(alpha: 0.75),
                    ),
                  ),
                ),
              ),
            ),
        ]),
      ),
    );
  }

  Widget _chip(String text, Color color) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(text,
            style: TextStyle(
                color: color,
                fontSize: 10,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.8)),
      );

  Widget _row(SnackItem s, ColorScheme cs) {
    final q = widget.draft.cart[s.id] ?? 0;
    final desc = _desc[s.id] ?? s.desc ?? '';
    final tag = _tags[s.id];
    final save = _saving(s);

    final chips = <Widget>[
      if (tag == 'BESTSELLER') _chip(tag!, const Color(0xFFE09A1A)),
      if (tag == 'NEW') _chip(tag!, const Color(0xFF3A7BD5)),
      if (tag == 'POPULAR') _chip(tag!, const Color(0xFFE23B52)),
      if (save > 0.009) _chip('SAVE ${money(save)}', const Color(0xFF1FAA59)),
    ];

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
            color: q > 0 ? cs.primary : cs.onSurface.withValues(alpha: 0.08),
            width: q > 0 ? 1.6 : 1),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 92,
            height: 92,
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              gradient: RadialGradient(
                center: const Alignment(0, -0.3),
                colors: [
                  cs.primary.withValues(alpha: 0.38),
                  cs.primary.withValues(alpha: 0.10),
                ],
              ),
            ),
            child: SnackArt(s),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w700)),
                if (chips.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Wrap(spacing: 6, runSpacing: 4, children: chips),
                  ),
                const SizedBox(height: 4),
                Text(desc,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontSize: 12.5,
                        height: 1.35,
                        color: cs.onSurface.withValues(alpha: 0.65))),
                const SizedBox(height: 8),
                Row(children: [
                  Text(money(s.price),
                      style: const TextStyle(
                          fontSize: 17, fontWeight: FontWeight.w800)),
                  const Spacer(),
                  _stepper(s, q, cs),
                ]),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _stepper(SnackItem s, int q, ColorScheme cs, {VoidCallback? after}) {
    void change(int delta) {
      _change(s, delta);
      if (after != null) after();
    }

    Widget btn(IconData i, VoidCallback onTap) => GestureDetector(
          onTap: onTap,
          child: Container(
            width: 32,
            height: 32,
            decoration:
                BoxDecoration(color: cs.primary, shape: BoxShape.circle),
            child: Icon(i, size: 18, color: Colors.white),
          ),
        );

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 180),
      child: q == 0
          ? GestureDetector(
              key: ValueKey('add_${s.id}'),
              onTap: () => change(1),
              child: Container(
                width: 40,
                height: 40,
                decoration:
                    BoxDecoration(color: cs.primary, shape: BoxShape.circle),
                child: const Icon(Icons.add, color: Colors.white),
              ),
            )
          : Container(
              key: ValueKey('step_${s.id}'),
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: cs.primary, width: 1.4),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                btn(Icons.remove, () => change(-1)),
                SizedBox(
                  width: 28,
                  child: Text('$q',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontWeight: FontWeight.w800)),
                ),
                btn(Icons.add, () => change(1)),
              ]),
            ),
    );
  }
}