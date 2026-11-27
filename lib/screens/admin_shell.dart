import 'package:flutter/material.dart' hide Text;
import 'package:cinora/widgets/cinora_text.dart';
import '../services/cinema_data.dart';
import '../services/user_session.dart';
import 'admin_bookings_screen.dart';
import 'admin_dashboard_screen.dart';
import 'admin_showtimes_screen.dart';

/// What a cinema admin sees after signing in.
class AdminShell extends StatefulWidget {
  const AdminShell({super.key});

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  int _i = 0;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final cinema = CinemaData.cinemas.firstWhere(
        (c) => c.id == UserSession.cinemaId,
        orElse: () => CinemaData.cinemas.first);
    return Scaffold(
      body: IndexedStack(
        index: _i,
        children: [
          AdminDashboardScreen(cinema: cinema),
          AdminShowtimesScreen(cinema: cinema),
          AdminBookingsScreen(cinema: cinema),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _i,
        onDestinationSelected: (v) => setState(() => _i = v),
        backgroundColor: cs.surface,
        indicatorColor: cs.primary,
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.space_dashboard_outlined),
              selectedIcon: Icon(Icons.space_dashboard, color: Colors.white),
              label: 'Dashboard'),
          NavigationDestination(
              icon: Icon(Icons.calendar_month_outlined),
              selectedIcon: Icon(Icons.calendar_month, color: Colors.white),
              label: 'Showtimes'),
          NavigationDestination(
              icon: Icon(Icons.confirmation_number_outlined),
              selectedIcon: Icon(Icons.confirmation_number, color: Colors.white),
              label: 'Bookings'),
        ],
      ),
    );
  }
}

/// Super admin: platform overview for now (more tabs in stage 2).
class SuperAdminShell extends StatelessWidget {
  const SuperAdminShell({super.key});

  @override
  Widget build(BuildContext context) =>
      const AdminDashboardScreen(cinema: null);
}