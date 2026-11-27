import 'package:flutter/material.dart' hide Text;
import 'package:cinora/widgets/cinora_text.dart';
import '../models/booking_models.dart';
import '../theme.dart';
import 'auth_widgets.dart';
import 'movie_widgets.dart';

PreferredSizeWidget flowAppBar(BuildContext context, String title) {
  final cs = Theme.of(context).colorScheme;
  return AppBar(
    backgroundColor: Colors.transparent,
    scrolledUnderElevation: 0,
    centerTitle: true,
    title: Text(title, style: AppTheme.serif(22, cs.onSurface)),
  );
}

InputDecoration inputDeco(BuildContext context, String hint, IconData icon) {
  final cs = Theme.of(context).colorScheme;
  final b = OutlineInputBorder(
    borderRadius: BorderRadius.circular(20),
    borderSide: BorderSide(color: cs.onSurface.withValues(alpha: 0.12)),
  );
  return InputDecoration(
    hintText: hint.tr,
    filled: true,
    fillColor: cs.surface,
    prefixIcon: Icon(icon),
    counterText: '',
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
    border: b,
    enabledBorder: b,
    focusedBorder: b.copyWith(
        borderSide: BorderSide(color: cs.primary, width: 1.5)),
    errorBorder:
        b.copyWith(borderSide: const BorderSide(color: Colors.redAccent)),
    focusedErrorBorder: b.copyWith(
        borderSide: const BorderSide(color: Colors.redAccent, width: 1.5)),
  );
}

class ShowtimeHeader extends StatelessWidget {
  final Showtime showtime;
  final List<String>? seats;
  const ShowtimeHeader(this.showtime, {super.key, this.seats});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final s = showtime;
    final faded = TextStyle(
        fontSize: 13, color: cs.onSurface.withValues(alpha: 0.7));
    return Container(
      padding: const EdgeInsets.all(14),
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
            child: SizedBox(
                width: 62, height: 92, child: NetImage(s.movie.poster)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.movie.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.serif(19, cs.onSurface)),
                const SizedBox(height: 4),
                Text('${fmtDay(s.start)} • ${fmtTime(s.start)}', style: faded),
                Text(s.cinema.name, style: faded),
                Text('${s.hall.name} • ${s.hall.type}', style: faded),
                if (seats != null) ...[
                  const SizedBox(height: 4),
                  Text('Seats: ${seats!.join(', ')}',
                      style: const TextStyle(
                          fontSize: 13, fontWeight: FontWeight.w700)),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class BottomBar extends StatelessWidget {
  final Widget info;
  final String label;
  final VoidCallback? onTap;
  final bool busy;
  const BottomBar(
      {super.key,
      required this.info,
      required this.label,
      this.onTap,
      this.busy = false});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: cs.surface,
        border: Border(
            top: BorderSide(color: cs.onSurface.withValues(alpha: 0.08))),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 14, 24, 14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              info,
              const SizedBox(height: 12),
              if (busy)
                Container(
                  height: 56,
                  width: double.infinity,
                  decoration: ShapeDecoration(
                      shape: const StadiumBorder(),
                      color: cs.primary.withValues(alpha: 0.6)),
                  child: const Center(
                    child: SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                            strokeWidth: 2.5, color: Colors.white)),
                  ),
                )
              else
                PrimaryButton(label: label, onTap: onTap ?? () {}),
            ],
          ),
        ),
      ),
    );
  }
}

class KeyValueRow extends StatelessWidget {
  final String k;
  final String v;
  final bool bold;
  const KeyValueRow(this.k, this.v, {super.key, this.bold = false});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(k,
                style: TextStyle(
                    fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
                    color: bold
                        ? cs.onSurface
                        : cs.onSurface.withValues(alpha: 0.7))),
          ),
          const SizedBox(width: 12),
          Text(v,
              style: TextStyle(
                  fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
                  fontSize: bold ? 17 : 14)),
        ],
      ),
    );
  }
}