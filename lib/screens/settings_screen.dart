import 'dart:convert';
import 'package:flutter/material.dart' hide Text;
import 'package:cinora/widgets/cinora_text.dart';
import 'package:flutter/services.dart';
import '../models/booking_models.dart';
import '../services/app_settings.dart';
import '../services/cinema_data.dart';
import '../services/db_service.dart';
import '../services/theme_controller.dart';
import '../services/user_data.dart';
import '../services/user_session.dart';
import '../theme.dart';
import 'edit_profile_screen.dart';
import 'legal_screen.dart';
import 'splash_screen.dart';
import '../services/l10n.dart';
import '../widgets/backdrops.dart';
import '../widgets/avatar_circle.dart';
import '../services/auth_service.dart';
import 'change_password_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _s = AppSettings.instance;

  void _snack(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  Future<bool> _confirm(String title, String msg, String action) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(msg),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true), child: Text(action)),
        ],
      ),
    );
    return ok == true;
  }

  Future<void> _export() async {
    final bookings = await DbService.instance.bookings();
    final data = {
      'exportedAt': DateTime.now().toIso8601String(),
      'account': {'name': UserSession.name, 'email': UserSession.email},
      'tickets': [
        for (final b in bookings)
          {
            'code': b.code,
            'movie': b.movieTitle,
            'cinema': b.cinemaName,
            'hall': b.hallName,
            'showtime': b.start.toIso8601String(),
            'seats': b.seats,
            'guests': b.holders,
            'total': b.total,
            'payment': b.payMethod,
          }
      ],
      'watchlist': [for (final m in UserData.instance.watchlist) m.title],
      'reviews': [
        for (final r in UserData.instance.reviews.values)
          {'movie': r.movie.title, 'stars': r.stars, 'text': r.text}
      ],
    };
    await Clipboard.setData(ClipboardData(
        text: const JsonEncoder.withIndent('  ').convert(data)));
    if (mounted) _snack('Your data was copied to the clipboard');
  }

  Future<void> _clearWatchlist() async {
    if (!await _confirm('Clear watchlist?',
        'Every movie in your watchlist will be removed.', 'Clear')) return;
    for (final m in List.of(UserData.instance.watchlist)) {
      await UserData.instance.toggleWatchlist(m);
    }
    if (mounted) _snack('Watchlist cleared');
  }

  Future<void> _clearReviews() async {
    if (!await _confirm(
        'Delete all reviews?', 'All your reviews will be removed.', 'Delete')) {
      return;
    }
    for (final id in UserData.instance.reviews.keys.toList()) {
      await UserData.instance.deleteReview(id);
    }
    if (mounted) _snack('Reviews deleted');
  }

  Future<void> _clearTickets() async {
    if (!await _confirm(
        'Delete ticket history?',
        'All your tickets will be removed and any upcoming seats will be released.',
        'Delete')) {
      return;
    }
    for (final b in await DbService.instance.bookings()) {
      await DbService.instance.cancel(b.id);
    }
    if (mounted) _snack('Ticket history deleted');
  }

  void _goToStart() {
    Navigator.pushAndRemoveUntil(context,
        MaterialPageRoute(builder: (_) => const SplashScreen()), (_) => false);
  }

  Future<void> _deleteAccount() async {
    if (!await _confirm(
        'Delete account & data?',
        'This permanently deletes your tickets, watchlist, reviews and settings from this device.',
        'Delete everything')) {
      return;
    }
    for (final b in await DbService.instance.bookings()) {
      await DbService.instance.cancel(b.id);
    }
    for (final m in List.of(UserData.instance.watchlist)) {
      await UserData.instance.toggleWatchlist(m);
    }
    for (final id in UserData.instance.reviews.keys.toList()) {
      await UserData.instance.deleteReview(id);
    }
        await AuthService.instance.deleteAccount();
    if (mounted) _goToStart();
  }

    void _pickCinema() {
    final cs = Theme.of(context).colorScheme;
    showModalBottomSheet(
      context: context,
      backgroundColor: cs.surface,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.all(20),
              child: Text('Default cinema',
                  style: AppTheme.serif(22, cs.onSurface)),
            ),
            for (final c in CinemaData.cinemas)
              ListTile(
                leading: Icon(c.id == _s.defaultCinemaId
                    ? Icons.radio_button_checked
                    : Icons.radio_button_off),
                title: Text(c.name),
                subtitle: Text('${c.distanceKm} km away'),
                onTap: () {
                  _s.update(() => _s.defaultCinemaId = c.id);
                  Navigator.pop(ctx);
                },
              ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  void _pickLanguage() {
    final cs = Theme.of(context).colorScheme;
    showModalBottomSheet(
      context: context,
      backgroundColor: cs.surface,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.all(20),
              child: Text('Language', style: AppTheme.serif(22, cs.onSurface)),
            ),
            for (final o in const [
              ['en', 'English'],
              ['ckb', 'کوردی (سۆرانی)'],
            ])
              ListTile(
                leading: Icon(L10n.instance.lang == o[0]
                    ? Icons.radio_button_checked
                    : Icons.radio_button_off),
                title: Text(o[1]),
                onTap: () {
                  L10n.instance.setLang(o[0]);
                  Navigator.pop(ctx);
                },
              ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  // ---------- small UI helpers ----------

  Widget _section(String title, List<Widget> rows) {
    final cs = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 24, 8, 8),
          child: Text(title,
              style: TextStyle(
                  fontSize: 11,
                  letterSpacing: 1.5,
                  fontWeight: FontWeight.w700,
                  color: cs.onSurface.withValues(alpha: 0.55))),
        ),
        Material(
          color: cs.surface,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(color: cs.onSurface.withValues(alpha: 0.08)),
          ),
          child: Column(
            children: [
              for (int i = 0; i < rows.length; i++) ...[
                rows[i],
                if (i != rows.length - 1)
                  Divider(
                      height: 1,
                      indent: 56,
                      color: cs.onSurface.withValues(alpha: 0.08)),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _tile(IconData icon, String title,
      {String? subtitle, VoidCallback? onTap, Color? color}) {
    return ListTile(
      leading: Icon(icon, color: color),
      title: Text(title, style: TextStyle(color: color)),
      subtitle: subtitle == null ? null : Text(subtitle),
      trailing: onTap == null ? null : const Icon(Icons.chevron_right),
      onTap: onTap,
    );
  }

  Widget _switch(IconData icon, String title, String sub, bool value,
      ValueChanged<bool> onChanged) {
    return SwitchListTile(
      secondary: Icon(icon),
      title: Text(title),
      subtitle: Text(sub),
      value: value,
      onChanged: onChanged,
    );
  }

  Widget _themePicker() {
    final cs = Theme.of(context).colorScheme;
    final current = ThemeController.instance.mode;
    Widget pill(String label, IconData icon, ThemeMode m) {
      final sel = current == m;
      return Expanded(
        child: GestureDetector(
          onTap: () => ThemeController.instance.setMode(m),
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 4),
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              color: sel ? cs.primary : cs.onSurface.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(children: [
              Icon(icon, color: sel ? Colors.white : cs.onSurface, size: 22),
              const SizedBox(height: 4),
              Text(label,
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: sel ? Colors.white : cs.onSurface)),
            ]),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.all(12),
      child: Row(children: [
        pill('System', Icons.phone_android, ThemeMode.system),
        pill('Light', Icons.wb_sunny_outlined, ThemeMode.light),
        pill('Dark', Icons.nightlight_outlined, ThemeMode.dark),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final name = UserSession.name;
    final initials = name
        .trim()
        .split(' ')
        .where((p) => p.isNotEmpty)
        .take(2)
        .map((p) => p[0].toUpperCase())
        .join();

        return BackdropScaffold(
      style: BackdropStyle.soft,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        scrolledUnderElevation: 0,
        title: Text('Settings', style: AppTheme.serif(24, cs.onSurface)),
      ),
      body: ListenableBuilder(
                listenable: Listenable.merge(
            [AppSettings.instance, ThemeController.instance, L10n.instance]),
        builder: (context, _) => ListView(
          padding: const EdgeInsets.fromLTRB(24, 4, 24, 32),
          children: [
            // account card
            GestureDetector(
              onTap: () async {
                await Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const EditProfileScreen()));
                if (mounted) setState(() {});
              },
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: cs.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: cs.onSurface.withValues(alpha: 0.08)),
                ),
                child: Row(children: [
                                  const AvatarCircle(size: 54),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(name,
                            style: const TextStyle(
                                fontSize: 17, fontWeight: FontWeight.w700)),
                        Text(UserSession.email,
                            style: TextStyle(
                                fontSize: 13,
                                color: cs.onSurface.withValues(alpha: 0.65))),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right),
                ]),
              ),
            ),
            _section('APPEARANCE', [_themePicker()]),
                        _section('LANGUAGE', [
              _tile(Icons.language, 'Language',
                  subtitle:
                      L10n.instance.isKurdish ? 'کوردی (سۆرانی)' : 'English',
                  onTap: _pickLanguage),
            ]),
            _section('NOTIFICATIONS', [
              _switch(Icons.confirmation_number_outlined, 'Booking confirmations',
                  'Tickets and reservations', _s.notifBookings,
                  (v) => _s.update(() => _s.notifBookings = v)),
              _switch(Icons.alarm, 'Show reminders',
                  'Starting soon and pay-at-cinema alerts', _s.notifReminders,
                  (v) => _s.update(() => _s.notifReminders = v)),
              _switch(Icons.movie_creation_outlined, 'Watchlist releases',
                  'When a saved movie is coming out', _s.notifReleases,
                  (v) => _s.update(() => _s.notifReleases = v)),
            ]),
            _section('PREFERENCES', [
              _tile(Icons.local_activity_outlined, 'Default cinema',
                  subtitle: _s.defaultCinema.name, onTap: _pickCinema),
              _switch(Icons.vibration, 'Haptic feedback',
                  'Vibration when the Surprise reel lands', _s.haptics,
                  (v) => _s.update(() => _s.haptics = v)),
            ]),
            _section('ACCOUNT & DATA', [
                            _tile(Icons.lock_outline, 'Change password',
                  onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const ChangePasswordScreen()))),
              _tile(Icons.person_outline, 'Edit profile',
                  subtitle: 'Name, phone, avatar', onTap: () async {
                await Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const EditProfileScreen()));
                if (mounted) setState(() {});
              }),
              _tile(Icons.ios_share, 'Export my data',
                  subtitle: 'Copy tickets, watchlist and reviews', onTap: _export),
              _tile(Icons.bookmark_remove_outlined, 'Clear watchlist',
                  onTap: _clearWatchlist),
              _tile(Icons.rate_review_outlined, 'Delete all reviews',
                  onTap: _clearReviews),
              _tile(Icons.receipt_long_outlined, 'Delete ticket history',
                  onTap: _clearTickets),
            ]),
            _section('LEGAL & ABOUT', [
              _tile(Icons.description_outlined, 'Terms & Conditions',
                  onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const LegalScreen(
                              title: 'Terms & Conditions',
                              sections: termsSections)))),
              _tile(Icons.privacy_tip_outlined, 'Privacy Policy',
                  onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const LegalScreen(
                              title: 'Privacy Policy',
                              sections: privacySections)))),
              _tile(Icons.info_outline, 'About Cinora',
                  subtitle: 'Version 1.0.0',
                  onTap: () => showAboutDialog(
                        context: context,
                        applicationName: 'Cinora',
                        applicationVersion: '1.0.0',
                        applicationIcon: const Icon(Icons.auto_awesome, size: 36),
                        children: const [
                          Text('Movies. More than movies.'),
                          SizedBox(height: 12),
                          Text(
                              'This product uses the TMDB API but is not endorsed or certified by TMDB.'),
                        ],
                      )),
            ]),
            _section('SESSION', [
                          _tile(Icons.logout, 'Sign out', onTap: () async {
                await AuthService.instance.logout();
                if (mounted) _goToStart();
              }),
              _tile(Icons.delete_forever_outlined, 'Delete account & data',
                  subtitle: 'Removes everything from this device',
                  color: AppTheme.link(context),
                  onTap: _deleteAccount),
            ]),
          ],
        ),
      ),
    );
  }
}