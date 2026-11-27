import 'package:flutter/material.dart' hide Text;
import 'package:cinora/widgets/cinora_text.dart';
import 'package:google_fonts/google_fonts.dart';
import 'services/l10n.dart';

class AppTheme {
  static const _maroon = Color(0xFF5C1018);
  static const _red = Color(0xFF8E1220);

  static final Map<String, ThemeData> _cache = {};

  static ThemeData _get(Brightness b) => _cache.putIfAbsent(
      '${b.name}_${L10n.instance.lang}', () => _build(b));

  static ThemeData get light => _get(Brightness.light);
  static ThemeData get dark => _get(Brightness.dark);

  static ThemeData _build(Brightness b) {
    final isDark = b == Brightness.dark;
    final bg = isDark ? const Color(0xFF0A0708) : const Color(0xFFF6EEE9);
    final surface = isDark ? const Color(0xFF171213) : const Color(0xFFEFE4DE);
    final text = isDark ? const Color(0xFFF4EBE6) : const Color(0xFF2B1013);
    final base = ThemeData(brightness: b, useMaterial3: true);
    final family = L10n.instance.isKurdish
        ? GoogleFonts.notoSansArabic().fontFamily
        : GoogleFonts.inter().fontFamily;

    return base.copyWith(
      scaffoldBackgroundColor: bg,
      colorScheme: ColorScheme.fromSeed(seedColor: _maroon, brightness: b)
          .copyWith(
        primary: isDark ? _red : _maroon,
        surface: surface,
        onSurface: text,
      ),
      textTheme: base.textTheme.apply(
        fontFamily: family,
        bodyColor: text,
        displayColor: text,
      ),
    );
  }

  static TextStyle serif(double size, Color color) => L10n.instance.isKurdish
      ? GoogleFonts.notoNaskhArabic(
          fontSize: size, color: color, fontWeight: FontWeight.w600)
      : GoogleFonts.playfairDisplay(fontSize: size, color: color);

  static Color link(BuildContext c) =>
      Theme.of(c).brightness == Brightness.dark
          ? const Color(0xFFE23B52)
          : _maroon;
}