import 'package:flutter/material.dart' hide Text;
import 'package:cinora/widgets/cinora_text.dart';
import '../services/theme_controller.dart';

class ThemeToggleButton extends StatelessWidget {
  const ThemeToggleButton({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: ThemeController.instance,
      builder: (context, _) {
        final dark = ThemeController.instance.isDark;
        final cs = Theme.of(context).colorScheme;
        return GestureDetector(
          onTap: ThemeController.instance.toggle,
          child: Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: cs.surface.withValues(alpha: 0.85),
              border: Border.all(color: cs.onSurface.withValues(alpha: 0.15)),
            ),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 350),
              transitionBuilder: (child, anim) => RotationTransition(
                turns: Tween<double>(begin: 0.75, end: 1.0).animate(anim),
                child: FadeTransition(opacity: anim, child: child),
              ),
              child: Icon(
                dark ? Icons.wb_sunny_rounded : Icons.nightlight_round,
                key: ValueKey(dark),
                color: dark ? const Color(0xFFF5A623) : cs.primary,
                size: 22,
              ),
            ),
          ),
        );
      },
    );
  }
}