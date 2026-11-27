import 'package:flutter/material.dart' hide Text;
import 'package:cinora/widgets/cinora_text.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/user_session.dart';
import '../theme.dart';
import '../widgets/auth_widgets.dart';
import 'legal_screen.dart';
import '../widgets/backdrops.dart';

const supportEmail = 'support@cinora.example'; // change to a real address

const _faqs = [
  [
    'How do I book tickets?',
    'Open the Cinemas tab, pick a cinema, a day and a showtime. Choose your seats, enter the guest names, add snacks if you like, then pay. Your ticket appears in Profile → My Tickets.'
  ],
  [
    'Can I cancel a booking?',
    'Yes. Go to Profile → My Tickets, open the ticket and tap Cancel booking. Your seats are released right away.'
  ],
  [
    'What does "Pay at cinema" mean?',
    'Your seats are reserved now and you pay at the cinema counter at least 20 minutes before the show.'
  ],
  [
    'Is my card information safe?',
    'Payments are a demo in this version and nothing is charged. We never save your full card number or CVV, only the last 4 digits.'
  ],
  [
    'Why can I not select some seats?',
    'Seats with an X are already taken. You can book up to 8 seats at once.'
  ],
  [
    'How do I save a movie for later?',
    'Tap the bookmark icon on any movie page, or the Watchlist button. Find them in Profile → My List.'
  ],
  [
    'Where can I watch trailers?',
    'Open a movie and tap the play button or the Trailer button. It plays right inside the app.'
  ],
  [
    'How do Swipe and Surprise Me work?',
    'On the Movies tab, Swipe to decide lets you drag right to save a movie or left to skip. Surprise me spins a reel and picks one movie for you.'
  ],
  [
    'Who can see my data?',
    'Only you. Everything is stored on this device. You can export or delete it in Settings.'
  ],
];

class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});

  Future<void> _email(BuildContext context, String subject, String body) async {
    final uri = Uri.parse(
        'mailto:$supportEmail?subject=${Uri.encodeComponent(subject)}&body=${Uri.encodeComponent(body)}');
    var ok = false;
    try {
      ok = await launchUrl(uri);
    } catch (_) {}
    if (!ok) {
      await Clipboard.setData(
          ClipboardData(text: 'To: $supportEmail\nSubject: $subject\n\n$body'));
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('No email app found. The message was copied.')));
      }
    }
  }

  void _report(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    const cats = ['Booking', 'Payment', 'Seats', 'App bug', 'Other'];
    var cat = 'App bug';
    final ctrl = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: cs.surface,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => Padding(
          padding: EdgeInsets.fromLTRB(
              24, 24, 24, MediaQuery.of(ctx).viewInsets.bottom + 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Report a problem', style: AppTheme.serif(22, cs.onSurface)),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final c in cats)
                    ChoiceChip(
                      label: Text(c),
                      selected: cat == c,
                      onSelected: (_) => setS(() => cat = c),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              TextField(
                controller: ctrl,
                maxLines: 5,
                decoration: InputDecoration(
                  hintText: 'Tell us what went wrong...'.tr,
                  filled: true,
                  fillColor: cs.onSurface.withValues(alpha: 0.06),
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(18),
                      borderSide: BorderSide.none),
                ),
              ),
              const SizedBox(height: 16),
              PrimaryButton(
                label: 'Send Report',
                onTap: () {
                  if (ctrl.text.trim().length < 5) {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                        content: Text('Please describe the problem')));
                    return;
                  }
                  Navigator.pop(ctx);
                  _email(
                    context,
                    'Cinora problem: $cat',
                    '${ctrl.text.trim()}\n\n---\nAccount: ${UserSession.email}\nApp version: 1.0.0',
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final border = BorderSide(color: cs.onSurface.withValues(alpha: 0.08));

    Widget action(IconData icon, String title, String sub, VoidCallback onTap) =>
        Expanded(
          child: GestureDetector(
            onTap: onTap,
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF7A1320), Color(0xFF3A0A10)],
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(icon, color: Colors.white, size: 26),
                  const SizedBox(height: 14),
                  Text(title,
                      style: const TextStyle(
                          color: Colors.white, fontWeight: FontWeight.w700)),
                  Text(sub,
                      style:
                          const TextStyle(color: Colors.white70, fontSize: 12)),
                ],
              ),
            ),
          ),
        );

        return BackdropScaffold(
      style: BackdropStyle.soft,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        scrolledUnderElevation: 0,
        title: Text('Help & Support', style: AppTheme.serif(24, cs.onSurface)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
        children: [
          Row(children: [
            action(Icons.mail_outline, 'Email us', 'We reply in 1-2 days',
                () => _email(context, 'Cinora support', 'Hi Cinora team,\n\n')),
            const SizedBox(width: 12),
            action(Icons.flag_outlined, 'Report a problem', 'Something broke?',
                () => _report(context)),
          ]),
          const SizedBox(height: 24),
          Text('Frequently asked', style: AppTheme.serif(22, cs.onSurface)),
          const SizedBox(height: 10),
          Material(
            color: cs.surface,
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20), side: border),
            child: Column(
              children: [
                for (int i = 0; i < _faqs.length; i++) ...[
                  ExpansionTile(
                    shape: const Border(),
                    collapsedShape: const Border(),
                    title: Text(_faqs[i][0],
                        style: const TextStyle(
                            fontSize: 15, fontWeight: FontWeight.w600)),
                    childrenPadding:
                        const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    expandedCrossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(_faqs[i][1],
                          style: TextStyle(
                              height: 1.5,
                              color: cs.onSurface.withValues(alpha: 0.78))),
                    ],
                  ),
                  if (i != _faqs.length - 1)
                    Divider(height: 1, color: cs.onSurface.withValues(alpha: 0.08)),
                ],
              ],
            ),
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              TextButton(
                onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const LegalScreen(
                            title: 'Terms & Conditions',
                            sections: termsSections))),
                child: const Text('Terms'),
              ),
              const Text('•'),
              TextButton(
                onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const LegalScreen(
                            title: 'Privacy Policy',
                            sections: privacySections))),
                child: const Text('Privacy'),
              ),
            ],
          ),
          Center(
            child: Text('Cinora v1.0.0',
                style: TextStyle(
                    fontSize: 12, color: cs.onSurface.withValues(alpha: 0.5))),
          ),
        ],
      ),
    );
  }
}