import 'package:flutter/material.dart' hide Text;
import 'package:cinora/widgets/cinora_text.dart';
import '../theme.dart';

const termsSections = [
  [
    '1. About Cinora',
    'Cinora is a cinema booking and movie discovery app built as a university project. Cinemas, showtimes and prices shown in the app are sample data.'
  ],
  [
    '2. Bookings',
    'You can reserve up to 8 seats per booking. Seats are held for you as soon as the booking is confirmed. You can cancel an upcoming booking at any time from My Tickets, and your seats are released immediately.'
  ],
  [
    '3. Payments',
    'Payments in this version are a demonstration. No real money is charged. If you choose Pay at cinema, your seats are reserved and should be paid for at the counter at least 20 minutes before the show.'
  ],
  [
    '4. Your content',
    'Reviews you write are your own opinions. Please keep them respectful. You can edit or delete your reviews whenever you like.'
  ],
  [
    '5. Movie information',
    'Movie details, posters and trailers come from TMDB and YouTube. This product uses the TMDB API but is not endorsed or certified by TMDB.'
  ],
];

const privacySections = [
  [
    'What we store',
    'Your name, email, phone number, watchlist, reviews and bookings are stored on your device only. They are not sent to any server.'
  ],
  [
    'Card details',
    'We never store your full card number or security code (CVV). Only the last 4 digits of the card are kept so you can recognise the payment on your receipt.'
  ],
  [
    'Third parties',
    'The app requests movie information from TMDB. Trailers open in YouTube or your browser, which have their own privacy policies.'
  ],
  [
    'Your control',
    'In Settings you can export your data, clear your watchlist, reviews or ticket history, or delete everything and sign out.'
  ],
];

class LegalScreen extends StatelessWidget {
  final String title;
  final List<List<String>> sections;
  const LegalScreen({super.key, required this.title, required this.sections});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        scrolledUnderElevation: 0,
        title: Text(title, style: AppTheme.serif(24, cs.onSurface)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
        children: [
          Text('Last updated: November 2026',
              style: TextStyle(
                  fontSize: 12, color: cs.onSurface.withValues(alpha: 0.55))),
          const SizedBox(height: 16),
          for (final s in sections) ...[
            Text(s[0], style: AppTheme.serif(20, cs.onSurface)),
            const SizedBox(height: 6),
            Text(s[1],
                style: TextStyle(
                    height: 1.5, color: cs.onSurface.withValues(alpha: 0.8))),
            const SizedBox(height: 20),
          ],
        ],
      ),
    );
  }
}