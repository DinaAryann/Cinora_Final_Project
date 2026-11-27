import 'package:flutter/material.dart' hide Text;
import 'package:cinora/widgets/cinora_text.dart';
import '../models/booking_models.dart';
import '../services/cinema_data.dart';
import '../theme.dart';
import '../widgets/backdrops.dart';
import '../widgets/booking_widgets.dart';
import '../widgets/snack_art.dart';

const kSnackDesc = {
  'pop_s': 'Perfect for one. Freshly popped and lightly salted.',
  'pop_m': 'Our most popular size, golden and buttery.',
  'pop_l': 'Big enough to share with the whole row.',
  'pop_c': 'Crunchy, sweet caramel coating.',
  'soda': 'Ice-cold fountain soda, 500 ml.',
  'tea': 'Peach iced tea with a slice of lemon, 500 ml.',
  'water': 'Still mineral water, 500 ml.',
  'juice': 'Freshly squeezed orange juice, 400 ml.',
};

class CinemaMenuScreen extends StatefulWidget {
  final Cinema cinema;
  const CinemaMenuScreen(this.cinema, {super.key});

  @override
  State<CinemaMenuScreen> createState() => _CinemaMenuScreenState();
}

class _CinemaMenuScreenState extends State<CinemaMenuScreen> {
  static const cats = ['Popcorn', 'Drinks', 'Combos'];
  String _cat = 'Popcorn';

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final items = CinemaData.snacks.where((s) => s.category == _cat).toList();
    return BackdropScaffold(
      style: BackdropStyle.soft,
      appBar: flowAppBar(context, 'Menu'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(24, 4, 24, 32),
        children: [
          Text(widget.cinema.name, style: AppTheme.serif(24, cs.onSurface)),
          const SizedBox(height: 4),
          Text('Pre-order at checkout and skip the queue.',
              style: TextStyle(
                  fontSize: 13, color: cs.onSurface.withValues(alpha: 0.65))),
          const SizedBox(height: 18),
          Container(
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
                      child: Text(c,
                          style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: _cat == c
                                  ? Colors.white
                                  : cs.onSurface.withValues(alpha: 0.75))),
                    ),
                  ),
                ),
            ]),
          ),
          const SizedBox(height: 16),
          for (final s in items) _row(s, cs),
        ],
      ),
    );
  }

  Widget _row(SnackItem s, ColorScheme cs) {
    final desc = kSnackDesc[s.id] ?? s.desc ?? '';
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: cs.onSurface.withValues(alpha: 0.08)),
      ),
      child: Row(
        children: [
          Container(
            width: 84,
            height: 84,
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              gradient: RadialGradient(
                center: const Alignment(0, -0.3),
                colors: [
                  cs.primary.withValues(alpha: 0.35),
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
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w700)),
                if (desc.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(desc,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: 12.5,
                          height: 1.35,
                          color: cs.onSurface.withValues(alpha: 0.65))),
                ],
                const SizedBox(height: 8),
                Text(money(s.price),
                    style: const TextStyle(
                        fontSize: 17, fontWeight: FontWeight.w800)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}