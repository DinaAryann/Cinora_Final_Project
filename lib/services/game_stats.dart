import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class GameStats extends ChangeNotifier {
  GameStats._();
  static final GameStats instance = GameStats._();

  int bestBlur = 0;
  int bestActor = 0;
  int duels = 0;
  int streak = 0;
  String lastDaily = '';

  static String _ymd(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  String get today => _ymd(DateTime.now());
  bool get dailyDone => lastDaily == today;
  int get activeStreak {
    final y = _ymd(DateTime.now().subtract(const Duration(days: 1)));
    return (lastDaily == today || lastDaily == y) ? streak : 0;
  }

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    bestBlur = p.getInt('g_best_blur') ?? 0;
    bestActor = p.getInt('g_best_actor') ?? 0;
    duels = p.getInt('g_duels') ?? 0;
    streak = p.getInt('g_streak') ?? 0;
    lastDaily = p.getString('g_last_daily') ?? '';
    notifyListeners();
  }

  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    await p.setInt('g_best_blur', bestBlur);
    await p.setInt('g_best_actor', bestActor);
    await p.setInt('g_duels', duels);
    await p.setInt('g_streak', streak);
    await p.setString('g_last_daily', lastDaily);
  }

  Future<void> recordBlur(int score) async {
    if (score > bestBlur) bestBlur = score;
    notifyListeners();
    await _save();
  }

  Future<void> recordActor(int score) async {
    if (score > bestActor) bestActor = score;
    notifyListeners();
    await _save();
  }

  Future<void> recordDuel() async {
    duels++;
    notifyListeners();
    await _save();
  }

  Future<void> completeDaily() async {
    if (lastDaily == today) return;
    final y = _ymd(DateTime.now().subtract(const Duration(days: 1)));
    streak = lastDaily == y ? streak + 1 : 1;
    lastDaily = today;
    notifyListeners();
    await _save();
  }
}