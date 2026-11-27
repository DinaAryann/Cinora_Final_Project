import 'package:flutter/material.dart' hide Text;
import 'package:cinora/widgets/cinora_text.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/booking_models.dart';
import '../screens/cinema_menu_screen.dart';
import '../theme.dart';
import '../screens/cinema_map_screen.dart';

class CinemaActionBar extends StatelessWidget {
  final Cinema cinema;
  const CinemaActionBar(this.cinema, {super.key});

    void _directions(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => CinemaMapScreen(initial: cinema)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _Action(Icons.call_outlined, 'Call',
            () => showCinemaContact(context, cinema)),
        const SizedBox(width: 10),
        _Action(Icons.directions_outlined, 'Directions',
            () => _directions(context)),
        const SizedBox(width: 10),
        _Action(
          Icons.restaurant_menu_rounded,
          'Menu',
          () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => CinemaMenuScreen(cinema)),
          ),
        ),
      ],
    );
  }
}

class _Action extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _Action(this.icon, this.label, this.onTap);

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: cs.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: cs.onSurface.withValues(alpha: 0.08)),
          ),
          child: Column(children: [
            Icon(icon, color: AppTheme.link(context), size: 26),
            const SizedBox(height: 6),
            Text(label,
                style:
                    const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
          ]),
        ),
      ),
    );
  }
}

void showCinemaContact(BuildContext context, Cinema c) {
  final cs = Theme.of(context).colorScheme;

  void copy(String t) {
    Clipboard.setData(ClipboardData(text: t));
    ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Copied to clipboard')));
  }

  Future<void> call() async {
    try {
      await launchUrl(Uri(scheme: 'tel', path: c.phone.replaceAll(' ', '')));
    } catch (_) {
      copy(c.phone);
    }
  }

  Widget row(IconData icon, String label, String value,
      {bool ltr = false, bool copyable = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 22, color: AppTheme.link(context)),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: TextStyle(
                        fontSize: 12,
                        color: cs.onSurface.withValues(alpha: 0.6))),
                const SizedBox(height: 2),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Directionality(
                    textDirection:
                        ltr ? TextDirection.ltr : Directionality.of(context),
                    child: Text(value,
                        style: TextStyle(
                            fontSize: ltr ? 18 : 15,
                            fontWeight: FontWeight.w700)),
                  ),
                ),
              ],
            ),
          ),
          if (copyable)
            IconButton(
              icon: const Icon(Icons.copy_rounded, size: 20),
              onPressed: () => copy(value),
            ),
        ],
      ),
    );
  }

  showModalBottomSheet(
    context: context,
    backgroundColor: cs.surface,
    shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(c.name, style: AppTheme.serif(22, cs.onSurface)),
            const SizedBox(height: 4),
            Text('Contact',
                style: TextStyle(color: cs.onSurface.withValues(alpha: 0.6))),
            const SizedBox(height: 10),
            row(Icons.call_outlined, 'Phone', c.phone,
                ltr: true, copyable: true),
            row(Icons.mail_outline, 'Email', c.email, ltr: true, copyable: true),
            row(Icons.place_outlined, 'Address', c.address),
            row(Icons.schedule, 'Opening hours', c.hours),
            const SizedBox(height: 14),
            Row(children: [
              Expanded(
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(50),
                      shape: const StadiumBorder()),
                  onPressed: call,
                  icon: const Icon(Icons.call, size: 18),
                  label: const Text('Call now'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(50),
                    shape: const StadiumBorder(),
                    foregroundColor: cs.onSurface,
                    side: BorderSide(color: cs.onSurface.withValues(alpha: 0.25)),
                  ),
                  onPressed: () => copy(c.phone),
                  icon: const Icon(Icons.copy_rounded, size: 18),
                  label: const Text('Copy number'),
                ),
              ),
            ]),
          ],
        ),
      ),
    ),
  );
}