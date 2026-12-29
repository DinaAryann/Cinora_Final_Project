import 'package:flutter/material.dart' hide Text;
import 'package:cinora/widgets/cinora_text.dart';
import '../theme.dart';

class _Section {
  final IconData icon;
  final String title;
  final List<String> steps;
  final String? note;
  const _Section(this.icon, this.title, this.steps, {this.note});
}

const _quick = [
  'Create an account or sign in.',
  'Pick a movie on Home, then tap Book Tickets.',
  'Choose cinema, time and seats, then pay.',
  'Show the ticket code at the cinema.',
];

const _sections = [
  _Section(Icons.person_add_alt_1_outlined, 'Create an account', [
    'On the Sign In screen tap Sign Up.',
    'Enter your name, email and city.',
    'Choose a password: at least 8 characters with a letter and a number.',
    'Tick the Terms box and tap Sign Up.',
  ], note: 'Forgot your password? Tap "Forgot password?" on the Sign In screen. We email you a 6-digit code to set a new one.'),
  _Section(Icons.home_outlined, 'The main screens', [
    'Home: search, Now Showing, Genres, Popular and Top Rated.',
    'Movies: Surprise me, Swipe to decide, Games, Weather picks and moods.',
    'Cinemas: choose a cinema, see showtimes, call, map and menu.',
    'My List: your watchlist, watched movies and ratings.',
    'Profile: tickets, points, settings and help.',
    'On Home, the sun/moon button changes light/dark mode. The bell opens notifications.',
  ]),
  _Section(Icons.search, 'Find a movie', [
    'On Home tap the search box.',
    'Type a movie title or an actor name.',
    'Tap a result to open the movie page.',
    'The movie page shows the story, cast, trailer, reviews and where to watch.',
  ]),
  _Section(Icons.confirmation_number_outlined, 'Book a ticket', [
    'Open a movie and tap Book Tickets.',
    'Choose the cinema, the day and a showtime.',
    'Tap your seats on the seat map (up to 8). Grey seats are taken. "Pick for me" chooses good seats.',
    'Check the name and phone for each ticket.',
    'Add snacks and drinks if you like (optional).',
    'Pick how to pay: Visa, Mastercard, Qi Card, ZainCash, FastPay, FIB or Pay at cinema.',
    'Tap Pay. Your ticket appears with its code.',
  ], note: 'Booking closes 15 minutes before the show. For coming-soon movies use Reserve Early (up to 30 days ahead). Payments are a demo: no real money is charged.'),
  _Section(Icons.qr_code_2, 'My tickets and cancelling', [
    'Go to Profile and tap My Tickets.',
    'Tap a ticket to see its code. Show it at the cinema.',
    'To cancel, open the ticket and tap Cancel.',
  ], note: 'You can cancel up to 2 hours before the show. Your seats are released and your points are given back.'),
  _Section(Icons.stars_outlined, 'Points', [
    'You earn 1 point for every \$1 and 10 bonus points for each booking.',
    '20 points = \$1 off snacks. Choose to use points at the snacks step.',
    'Levels: Bronze, Silver (300 points) and Gold (800 points).',
    'See your balance and history in Profile > Points.',
  ]),
  _Section(Icons.theaters_outlined, 'Cinemas', [
    'Open the Cinemas tab and choose a cinema.',
    'Tap Call to phone it, Directions to open the map, or Menu to see snacks and prices.',
  ]),
  _Section(Icons.bookmark_border, 'My List and reviews', [
    'Tap the bookmark on a movie to add it to your Watchlist.',
    'Mark movies as Watched and give them a rating.',
    'Write a review on the movie page. Find yours in Profile > Reviews & Ratings.',
  ]),
  _Section(Icons.casino_outlined, 'Games, mood and weather', [
    'Surprise me: a spinning reel picks a random movie.',
    'Swipe to decide: swipe right to like, left to skip.',
    'How are you feeling?: tap a mood to get matching movies.',
    'Weather picks: movie ideas based on the weather in your city.',
    'Games: Blurred Poster Quiz, This or That and Who\'s That Actor?',
  ]),
  _Section(Icons.settings_outlined, 'Profile and settings', [
    'Edit your name, photo and bio in Profile.',
    'Settings > Appearance: light or dark mode.',
    'Settings > Language: English or Kurdish (Sorani).',
    'Settings > Default cinema, Notifications, Change password.',
    'Sign Out leaves your account on this phone.',
    'Delete Account removes your account for good.',
  ]),
  _Section(Icons.help_outline, 'Problems and answers', [
    'No showtimes: check your internet, then reopen the app. The cinema may not have scheduled that movie yet.',
    'Cannot sign in: check email and password. After 5 wrong tries wait 30 seconds.',
    '"Staff account" message: staff use the admin website, customers use the app.',
    'Seat already taken: someone booked it first. Choose different seats.',
    'Cannot cancel: tickets can be cancelled only up to 2 hours before the show.',
    'Wrong language: Profile > Settings > Language.',
  ]),
];

class UserManualScreen extends StatelessWidget {
  const UserManualScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        scrolledUnderElevation: 0,
        title: Text('User Manual', style: AppTheme.serif(22, cs.onSurface)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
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
                const Text('Quick start',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w800)),
                const SizedBox(height: 10),
                for (var i = 0; i < _quick.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text('${i + 1}.  ${_quick[i]}',
                        style: const TextStyle(color: Colors.white)),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          for (final s in _sections)
            Container(
              margin: const EdgeInsets.only(bottom: 10),
              decoration: BoxDecoration(
                color: cs.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: cs.onSurface.withValues(alpha: 0.08)),
              ),
              child: Theme(
                data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                child: ExpansionTile(
                  leading: Icon(s.icon, color: cs.primary),
                  title: Text(s.title,
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  childrenPadding: const EdgeInsets.fromLTRB(18, 0, 18, 14),
                  expandedCrossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (var i = 0; i < s.steps.length; i++)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text('${i + 1}.  ${s.steps[i]}',
                            style: const TextStyle(height: 1.4)),
                      ),
                    if (s.note != null)
                      Container(
                        margin: const EdgeInsets.only(top: 4),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: cs.primary.withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text('Note: ${s.note}',
                            style: const TextStyle(fontSize: 13, height: 1.4)),
                      ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}