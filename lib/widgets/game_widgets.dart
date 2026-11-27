import 'package:flutter/material.dart' hide Text;
import 'package:cinora/widgets/cinora_text.dart';
import '../theme.dart';
import 'auth_widgets.dart';

const gameGreen = Color(0xFF2ECC71);
const gameRed = Color(0xFFE23B52);

class GameOption extends StatelessWidget {
  final String text;
  final bool answered;
  final bool isCorrect;
  final bool isPicked;
  final VoidCallback onTap;
  const GameOption({
    super.key,
    required this.text,
    required this.answered,
    required this.isCorrect,
    required this.isPicked,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    var border = cs.onSurface.withValues(alpha: 0.12);
    var fill = cs.surface;
    var opacity = 1.0;
    Widget? trailing;
    if (answered) {
      if (isCorrect) {
        border = gameGreen;
        fill = gameGreen.withValues(alpha: 0.16);
        trailing = const Icon(Icons.check_circle, color: gameGreen);
      } else if (isPicked) {
        border = gameRed;
        fill = gameRed.withValues(alpha: 0.16);
        trailing = const Icon(Icons.cancel, color: gameRed);
      } else {
        opacity = 0.5;
      }
    }
    return Opacity(
      opacity: opacity,
      child: GestureDetector(
        onTap: answered ? null : onTap,
        child: Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          decoration: BoxDecoration(
            color: fill,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: border, width: answered && (isCorrect || isPicked) ? 2 : 1),
          ),
          child: Row(children: [
            Expanded(
              child: Text(text,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
            ),
            if (trailing != null) trailing,
          ]),
        ),
      ),
    );
  }
}

class GameResult extends StatelessWidget {
  final String emoji;
  final String title;
  final int score;
  final List<String> lines;
  final VoidCallback onAgain;
  const GameResult({
    super.key,
    required this.emoji,
    required this.title,
    required this.score,
    required this.lines,
    required this.onAgain,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(emoji, style: const TextStyle(fontSize: 72)),
            const SizedBox(height: 8),
            Text(title,
                textAlign: TextAlign.center,
                style: AppTheme.serif(28, cs.onSurface)),
            const SizedBox(height: 16),
            TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0, end: score.toDouble()),
              duration: const Duration(milliseconds: 1200),
              curve: Curves.easeOutCubic,
              builder: (_, v, __) => Text('${v.round()}',
                  style: TextStyle(
                      fontSize: 72,
                      fontWeight: FontWeight.w900,
                      color: AppTheme.link(context),
                      height: 1)),
            ),
            const Text('points'),
            const SizedBox(height: 18),
            for (final l in lines)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Text(l,
                    style: TextStyle(color: cs.onSurface.withValues(alpha: 0.75))),
              ),
            const SizedBox(height: 24),
            PrimaryButton(label: 'Play again', onTap: onAgain),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Back to games'),
            ),
          ],
        ),
      ),
    );
  }
}

String ratingTitle(int score, {int legend = 700, int buff = 450, int rookie = 200}) {
  if (score >= legend) return 'Cinema legend 🏆';
  if (score >= buff) return 'Movie buff 🎬';
  if (score >= rookie) return 'Getting there 🍿';
  return 'Keep watching 👀';
}