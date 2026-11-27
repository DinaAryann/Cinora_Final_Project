import 'package:flutter/material.dart' hide Text;
import 'package:cinora/widgets/cinora_text.dart';
import '../services/game_stats.dart';
import '../theme.dart';
import 'actor_quiz_screen.dart';
import 'blur_quiz_screen.dart';
import 'duel_screen.dart';
import '../widgets/backdrops.dart';

class GamesHubScreen extends StatelessWidget {
  const GamesHubScreen({super.key});

  void _go(BuildContext c, Widget w) =>
      Navigator.push(c, MaterialPageRoute(builder: (_) => w));

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
        return BackdropScaffold(
      style: BackdropStyle.games,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        scrolledUnderElevation: 0,
        title: Text('Games', style: AppTheme.serif(26, cs.onSurface)),
      ),
      body: ListenableBuilder(
        listenable: GameStats.instance,
        builder: (context, _) {
          final s = GameStats.instance;
          return ListView(
            padding: const EdgeInsets.fromLTRB(24, 4, 24, 32),
            children: [
              Row(children: [
                Expanded(child: _Stat('🔥 ${s.activeStreak}', 'Day streak')),
                const SizedBox(width: 10),
                Expanded(child: _Stat('${s.bestBlur}', 'Best poster score')),
                const SizedBox(width: 10),
                Expanded(child: _Stat('${s.bestActor}', 'Best actor score')),
              ]),
              const SizedBox(height: 18),
              _GameCard(
                colors: const [Color(0xFF3B0A45), Color(0xFFB5179E)],
                emoji: '🖼️',
                title: 'Blurred Poster Quiz',
                blurb:
                    'Guess the movie before the poster sharpens. The faster you guess, the more points you score.',
                actions: [
                  Expanded(
                    child: FilledButton(
                      style: _filled(),
                      onPressed: () =>
                          _go(context, const BlurQuizScreen(daily: true)),
                      child: Text(s.dailyDone ? 'Daily ✓' : 'Daily challenge'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton(
                      style: _outlined(),
                      onPressed: () => _go(context, const BlurQuizScreen()),
                      child: const Text('Free play'),
                    ),
                  ),
                ],
              ),
              _GameCard(
                colors: const [Color(0xFF023E5A), Color(0xFF0A9396)],
                emoji: '⚔️',
                title: 'This or That',
                blurb:
                    'Pick your favorite in 15 head-to-head duels and get your personal Top 10.',
                actions: [
                  Expanded(
                    child: FilledButton(
                      style: _filled(),
                      onPressed: () => _go(context, const DuelScreen()),
                      child: const Text('Start duels'),
                    ),
                  ),
                ],
              ),
              _GameCard(
                colors: const [Color(0xFF6A3E00), Color(0xFFE09F3E)],
                emoji: '🎭',
                title: "Who's That Actor?",
                blurb:
                    'Spot the face and pick the movie they were in. Build a combo for bonus points.',
                actions: [
                  Expanded(
                    child: FilledButton(
                      style: _filled(),
                      onPressed: () => _go(context, const ActorQuizScreen()),
                      child: const Text('Play'),
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  ButtonStyle _filled() => FilledButton.styleFrom(
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        minimumSize: const Size.fromHeight(46),
        shape: const StadiumBorder(),
      );

  ButtonStyle _outlined() => OutlinedButton.styleFrom(
        foregroundColor: Colors.white,
        side: const BorderSide(color: Colors.white70),
        minimumSize: const Size.fromHeight(46),
        shape: const StadiumBorder(),
      );
}

class _Stat extends StatelessWidget {
  final String value;
  final String label;
  const _Stat(this.value, this.label);

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: cs.onSurface.withValues(alpha: 0.08)),
      ),
      child: Column(children: [
        Text(value,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
        const SizedBox(height: 2),
        Text(label,
            textAlign: TextAlign.center,
            style: TextStyle(
                fontSize: 11, color: cs.onSurface.withValues(alpha: 0.65))),
      ]),
    );
  }
}

class _GameCard extends StatelessWidget {
  final List<Color> colors;
  final String emoji;
  final String title;
  final String blurb;
  final List<Widget> actions;
  const _GameCard({
    required this.colors,
    required this.emoji,
    required this.title,
    required this.blurb,
    required this.actions,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: LinearGradient(
            begin: Alignment.topLeft, end: Alignment.bottomRight, colors: colors),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Text(emoji, style: const TextStyle(fontSize: 38)),
            const SizedBox(width: 12),
            Expanded(
              child: Text(title, style: AppTheme.serif(24, Colors.white)),
            ),
          ]),
          const SizedBox(height: 10),
          Text(blurb,
              style: const TextStyle(
                  color: Colors.white, height: 1.4, fontSize: 14)),
          const SizedBox(height: 16),
          Row(children: actions),
        ],
      ),
    );
  }
}