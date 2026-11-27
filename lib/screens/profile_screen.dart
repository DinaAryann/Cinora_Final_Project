import 'package:flutter/material.dart' hide Text;
import 'package:cinora/widgets/cinora_text.dart';
import '../services/app_settings.dart';
import '../services/db_service.dart';
import '../services/user_data.dart';
import '../services/user_session.dart';
import '../theme.dart';
import 'edit_profile_screen.dart';
import 'help_screen.dart';
import 'my_list_screen.dart';
import 'my_tickets_screen.dart';
import 'notifications_screen.dart';
import 'purchase_history_screen.dart';
import 'reviews_screen.dart';
import 'settings_screen.dart';
import 'splash_screen.dart';
import 'points_screen.dart';
import 'wrapped_screen.dart';
import '../widgets/profile_background.dart';
import '../widgets/avatar_circle.dart';
import '../services/auth_service.dart';


class _Item {
  final IconData icon;
  final String label;
  final Widget Function() page;
  _Item(this.icon, this.label, this.page);
}

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  Future<void> _open(Widget w) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => w));
    if (mounted) setState(() {});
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

    final items = [
      _Item(Icons.confirmation_number_outlined, 'My Tickets',
          () => const MyTicketsScreen()),
      _Item(Icons.bookmark_border, 'My List',
          () => const MyListScreen(showBack: true)),
      _Item(Icons.chat_bubble_outline, 'Reviews & Ratings',
          () => const ReviewsScreen()),
      _Item(Icons.receipt_long_outlined, 'Purchase History',
          () => const PurchaseHistoryScreen()),
      _Item(Icons.notifications_none, 'Notifications',
          () => const NotificationsScreen()),
      _Item(Icons.settings_outlined, 'Settings', () => const SettingsScreen()),
      _Item(Icons.help_outline, 'Help & Support', () => const HelpScreen()),
    ];

    return Scaffold(
      body: Stack(
        children: [
               const Positioned(
              top: 0, left: 0, right: 0, child: ProfileBackground()),
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                children: [
                  const SizedBox(height: 24),
                  Stack(
                    children: [
                                        const AvatarCircle(size: 116),
                      Positioned(
                        right: 0,
                        bottom: 0,
                        child: GestureDetector(
                          onTap: () => _open(const EditProfileScreen()),
                          child: Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: cs.surface,
                              shape: BoxShape.circle,
                              border: Border.all(
                                  color: cs.onSurface.withValues(alpha: 0.15)),
                            ),
                            child: const Icon(Icons.edit_outlined, size: 18),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(name, style: AppTheme.serif(28, cs.onSurface)),
                  const SizedBox(height: 2),
                  Text(UserSession.email,
                      style: TextStyle(
                          color: cs.onSurface.withValues(alpha: 0.65))),
                                            ListenableBuilder(
                    listenable: AppSettings.instance,
                    builder: (_, __) => AppSettings.instance.bio.isEmpty
                        ? const SizedBox.shrink()
                        : Padding(
                            padding: const EdgeInsets.only(top: 10),
                            child: Text(AppSettings.instance.bio,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                    height: 1.4,
                                    color:
                                        cs.onSurface.withValues(alpha: 0.8))),
                          ),
                  ),
                  const SizedBox(height: 22),

                  ListenableBuilder(
                    listenable: Listenable.merge(
                        [UserData.instance, DbService.instance]),
                    builder: (_, __) => Row(
                      children: [
                        Expanded(
                          child: FutureBuilder<int>(
                            future: DbService.instance.countTickets(),
                            builder: (_, s) =>
                                _Stat('${s.data ?? 0}', 'Tickets'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                            child: _Stat('${UserData.instance.reviews.length}',
                                'Reviews')),
                        const SizedBox(width: 12),
                        Expanded(
                            child: _Stat('${UserData.instance.watchlist.length}',
                                'Watchlist')),
                      ],
                    ),
                  ),
                                    const SizedBox(height: 16),
                  const PointsCard(),
                  const SizedBox(height: 12),
                  const WrappedBanner(),
                  const SizedBox(height: 22),
                  Material(
                    color: cs.surface,
                    clipBehavior: Clip.antiAlias,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                      side: BorderSide(
                          color: cs.onSurface.withValues(alpha: 0.08)),
                    ),
                    child: Column(
                      children: [
                        for (int i = 0; i < items.length; i++) ...[
                          ListTile(
                            leading: Icon(items[i].icon),
                            title: Text(items[i].label),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => _open(items[i].page()),
                          ),
                          if (i != items.length - 1)
                            Divider(
                                height: 1,
                                indent: 56,
                                endIndent: 16,
                                color: cs.onSurface.withValues(alpha: 0.08)),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextButton.icon(
                                     onPressed: () async {
                      await AuthService.instance.logout();
                      if (!context.mounted) return;
                      Navigator.pushAndRemoveUntil(
                          context,
                          MaterialPageRoute(
                              builder: (_) => const SplashScreen()),
                          (_) => false);
                    },
                    icon: Icon(Icons.logout, color: AppTheme.link(context)),
                    label: Text('Sign Out',
                        style: TextStyle(color: AppTheme.link(context))),
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  final String value;
  final String label;
  const _Stat(this.value, this.label);

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: cs.onSurface.withValues(alpha: 0.08)),
      ),
      child: Column(
        children: [
          Text(value,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
          const SizedBox(height: 2),
          Text(label,
              style: TextStyle(
                  fontSize: 13, color: cs.onSurface.withValues(alpha: 0.7))),
        ],
      ),
    );
  }
}

class _CornerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final p = Path()
      ..moveTo(s.width * 0.2, 0)
      ..lineTo(s.width, 0)
      ..lineTo(s.width, s.height)
      ..cubicTo(s.width * 0.85, s.height * 0.95, s.width * 0.35,
          s.height * 0.55, s.width * 0.2, 0)
      ..close();
    canvas.drawPath(p, Paint()..color = const Color(0xFF5C1018));
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}