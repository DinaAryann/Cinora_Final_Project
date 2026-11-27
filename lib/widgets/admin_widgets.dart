import 'dart:math';
import 'package:flutter/material.dart' hide Text;
import 'package:cinora/widgets/cinora_text.dart';
import '../models/booking_models.dart';
import '../screens/change_password_screen.dart';
import '../screens/splash_screen.dart';
import '../services/admin_ops.dart';
import '../services/auth_service.dart';
import '../services/cinema_data.dart';
import '../services/theme_controller.dart';
import '../services/user_session.dart';
import '../theme.dart';

/// Screens listen to this and reload after any admin action.
class AdminRefresh extends ChangeNotifier {
  AdminRefresh._();
  static final AdminRefresh instance = AdminRefresh._();
  void bump() => notifyListeners();
}

class AdminHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? trailing;
  const AdminHeader(
      {super.key, required this.title, this.subtitle, this.trailing});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 14, 8, 6),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppTheme.serif(28, cs.onSurface)),
                if (subtitle != null)
                  Text(subtitle!,
                      style: TextStyle(
                          fontSize: 13,
                          color: cs.onSurface.withValues(alpha: 0.65))),
              ],
            ),
          ),
          if (trailing != null) trailing!,
          const AdminMenuButton(),
        ],
      ),
    );
  }
}

class AdminMenuButton extends StatelessWidget {
  const AdminMenuButton({super.key});

  Future<void> _seed(BuildContext context) async {
    final m = ScaffoldMessenger.of(context);
    m.showSnackBar(const SnackBar(content: Text('Generating demo data...')));
    var n = 0;
    if (UserSession.isSuperAdmin) {
      for (final c in CinemaData.cinemas) {
        n += await AdminOps.seedDemo(c);
      }
    } else {
      final c = CinemaData.cinemas.firstWhere(
          (c) => c.id == UserSession.cinemaId,
          orElse: () => CinemaData.cinemas.first);
      n = await AdminOps.seedDemo(c);
    }
    AdminRefresh.instance.bump();
    m.hideCurrentSnackBar();
    m.showSnackBar(SnackBar(content: Text('Added $n demo bookings')));
  }

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      icon: const Icon(Icons.more_vert),
      onSelected: (v) async {
        switch (v) {
          case 'theme':
            ThemeController.instance.toggle();
            break;
          case 'password':
            Navigator.push(context,
                MaterialPageRoute(builder: (_) => const ChangePasswordScreen()));
            break;
          case 'seed':
            await _seed(context);
            break;
          case 'clear':
            final n = await AdminOps.clearDemo();
            AdminRefresh.instance.bump();
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Removed $n demo bookings')));
            }
            break;
          case 'logout':
            await AuthService.instance.logout();
            if (!context.mounted) return;
            Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (_) => const SplashScreen()),
                (_) => false);
            break;
        }
      },
      itemBuilder: (_) => const [
        PopupMenuItem(value: 'seed', child: Text('Generate demo data')),
        PopupMenuItem(value: 'clear', child: Text('Clear demo data')),
        PopupMenuItem(value: 'theme', child: Text('Switch light / dark')),
        PopupMenuItem(value: 'password', child: Text('Change password')),
        PopupMenuItem(value: 'logout', child: Text('Sign out')),
      ],
    );
  }
}

class AdminSection extends StatelessWidget {
  final String title;
  final Widget? trailing;
  const AdminSection(this.title, {super.key, this.trailing});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 22, 24, 10),
      child: Row(children: [
        Expanded(child: Text(title, style: AppTheme.serif(20, cs.onSurface))),
        if (trailing != null) trailing!,
      ]),
    );
  }
}

class AdminCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  const AdminCard(
      {super.key, required this.child, this.padding = const EdgeInsets.all(16)});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: cs.onSurface.withValues(alpha: 0.08)),
      ),
      child: child,
    );
  }
}

class KpiCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final String? sub;
  final Color? subColor;
  const KpiCard({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    this.sub,
    this.subColor,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return AdminCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
                color: color.withValues(alpha: 0.16), shape: BoxShape.circle),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(height: 12),
          Text(value,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
          const SizedBox(height: 2),
          Text(label,
              style: TextStyle(
                  fontSize: 12, color: cs.onSurface.withValues(alpha: 0.65))),
          if (sub != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(sub!,
                  style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: subColor ?? cs.onSurface.withValues(alpha: 0.6))),
            ),
        ],
      ),
    );
  }
}

class StatusPill extends StatelessWidget {
  final String text;
  final Color color;
  const StatusPill(this.text, this.color, {super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(text,
          style: TextStyle(
              color: color, fontSize: 11, fontWeight: FontWeight.w800)),
    );
  }
}

class RevenueChart extends StatelessWidget {
  final List<DayStat> data;
  const RevenueChart(this.data, {super.key});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return SizedBox(
      height: 190,
      width: double.infinity,
      child: CustomPaint(
        painter: _BarPainter(
          data,
          cs.primary.withValues(alpha: 0.45),
          AppTheme.link(context),
          cs.onSurface.withValues(alpha: 0.7),
        ),
      ),
    );
  }
}

class _BarPainter extends CustomPainter {
  final List<DayStat> data;
  final Color bar;
  final Color hi;
  final Color label;
  _BarPainter(this.data, this.bar, this.hi, this.label);

  void _text(Canvas c, String t, Offset center, double size, Color col,
      {bool bold = false}) {
    final tp = TextPainter(
      text: TextSpan(
        text: t,
        style: TextStyle(
            fontSize: size,
            color: col,
            fontWeight: bold ? FontWeight.w800 : FontWeight.w500),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(c, Offset(center.dx - tp.width / 2, center.dy - tp.height / 2));
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (data.isEmpty) return;
    var maxV = 1.0;
    for (final d in data) {
      if (d.revenue > maxV) maxV = d.revenue;
    }
    final w = size.width / data.length;
    final chartH = size.height - 30;
    const top = 18.0;
    final usable = chartH - top;
    for (var i = 0; i < data.length; i++) {
      final d = data[i];
      final h = d.revenue <= 0 ? 3.0 : max(6.0, usable * d.revenue / maxV);
      final x = i * w;
      final rect = RRect.fromRectAndCorners(
        Rect.fromLTRB(x + w * 0.2, chartH - h, x + w * 0.8, chartH),
        topLeft: const Radius.circular(8),
        topRight: const Radius.circular(8),
      );
      final last = i == data.length - 1;
      canvas.drawRRect(rect, Paint()..color = last ? hi : bar);
      if (d.revenue > 0) {
        _text(canvas, '\$${d.revenue.round()}', Offset(x + w / 2, chartH - h - 9),
            10, label);
      }
      _text(canvas, last ? 'Today' : fmtWeekday(d.day),
          Offset(x + w / 2, chartH + 14), 11, label,
          bold: last);
    }
  }

  @override
  bool shouldRepaint(covariant _BarPainter old) => old.data != data;
}