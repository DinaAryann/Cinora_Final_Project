import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/booking_models.dart';
import 'cinema_data.dart';
import 'user_session.dart';

class AppSettings extends ChangeNotifier {
  AppSettings._();
  static final AppSettings instance = AppSettings._();

  // per phone
  bool notifBookings = true;
  bool notifReminders = true;
  bool notifReleases = true;
  bool haptics = true;
  String defaultCinemaId = CinemaData.cinemas.first.id;

  // per account
  String phone = '';
  String city = 'Sulaymaniyah';
  String bio = '';
  String avatarPath = '';
  int avatarColor = 0xFF8E1220;
  final Set<String> readNotifs = {};

  Cinema get defaultCinema => CinemaData.cinemas.firstWhere(
      (c) => c.id == defaultCinemaId,
      orElse: () => CinemaData.cinemas.first);

  String _k(String k) =>
      '${k}_${UserSession.email.isEmpty ? 'guest' : UserSession.email.toLowerCase()}';

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    // the first account on this phone inherits settings saved before accounts
    final mig = UserSession.email.isNotEmpty &&
        !(p.getBool('legacy_settings_migrated') ?? false);
    String? s(String k) => p.getString(_k(k)) ?? (mig ? p.getString(k) : null);

    notifBookings = p.getBool('n_bookings') ?? true;
    notifReminders = p.getBool('n_reminders') ?? true;
    notifReleases = p.getBool('n_releases') ?? true;
    haptics = p.getBool('haptics') ?? true;
    defaultCinemaId =
        p.getString('default_cinema') ?? CinemaData.cinemas.first.id;

    phone = s('phone') ?? '';
    city = s('city') ?? 'Sulaymaniyah';
    bio = s('bio') ?? '';
    avatarPath = s('avatar_path') ?? '';
    avatarColor = p.getInt(_k('avatar_color')) ??
        (mig ? p.getInt('avatar_color') : null) ??
        0xFF8E1220;
    readNotifs
      ..clear()
      ..addAll(p.getStringList(_k('read_notifs')) ??
          (mig ? p.getStringList('read_notifs') : null) ??
          <String>[]);

    if (mig) {
      await p.setBool('legacy_settings_migrated', true);
      await _save();
    }
    notifyListeners();
  }

  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    await p.setBool('n_bookings', notifBookings);
    await p.setBool('n_reminders', notifReminders);
    await p.setBool('n_releases', notifReleases);
    await p.setBool('haptics', haptics);
    await p.setString('default_cinema', defaultCinemaId);

    await p.setString(_k('phone'), phone);
    await p.setString(_k('city'), city);
    await p.setString(_k('bio'), bio);
    await p.setString(_k('avatar_path'), avatarPath);
    await p.setInt(_k('avatar_color'), avatarColor);
    await p.setStringList(_k('read_notifs'), readNotifs.toList());
  }

  /// Change settings inside [change], then save and refresh listeners.
  Future<void> update(void Function() change) async {
    change();
    notifyListeners();
    await _save();
  }

  Future<void> reset() async {
    notifBookings = true;
    notifReminders = true;
    notifReleases = true;
    haptics = true;
    defaultCinemaId = CinemaData.cinemas.first.id;
    phone = '';
    city = 'Sulaymaniyah';
    bio = '';
    avatarPath = '';
    avatarColor = 0xFF8E1220;
    readNotifs.clear();
    notifyListeners();
    await _save();
  }
}