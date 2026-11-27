import 'package:flutter/material.dart' hide Text;
import 'package:cinora/widgets/cinora_text.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeController extends ChangeNotifier {
  ThemeController._();
  static final ThemeController instance = ThemeController._();

  ThemeMode mode = ThemeMode.dark;

  bool get isDark =>
      mode == ThemeMode.dark ||
      (mode == ThemeMode.system &&
          WidgetsBinding.instance.platformDispatcher.platformBrightness ==
              Brightness.dark);

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    final saved = p.getString('theme_mode');
    if (saved != null) {
      mode = ThemeMode.values
          .firstWhere((m) => m.name == saved, orElse: () => ThemeMode.dark);
    } else {
      mode = (p.getBool('dark') ?? true) ? ThemeMode.dark : ThemeMode.light;
    }
    notifyListeners();
  }

  Future<void> setMode(ThemeMode m) async {
    mode = m;
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setString('theme_mode', m.name);
  }

  Future<void> toggle() => setMode(isDark ? ThemeMode.light : ThemeMode.dark);
}