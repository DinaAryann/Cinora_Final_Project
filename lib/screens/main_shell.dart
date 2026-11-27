import 'package:flutter/material.dart' hide Text;
import 'package:cinora/widgets/cinora_text.dart';
import '../services/l10n.dart';
import 'cinemas_screen.dart';
import 'home_screen.dart';
import 'movies_screen.dart';
import 'my_list_screen.dart';
import 'profile_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _i = 0;

  final _pages = const [
    HomeScreen(),
    MoviesScreen(),
    CinemasScreen(),
    MyListScreen(),
    ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return ListenableBuilder(
      listenable: L10n.instance,
      builder: (context, _) => Scaffold(
        body: IndexedStack(index: _i, children: _pages),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _i,
          onDestinationSelected: (v) => setState(() => _i = v),
          backgroundColor: cs.surface,
          indicatorColor: cs.primary,
          destinations: [
            NavigationDestination(
                icon: const Icon(Icons.home_outlined),
                selectedIcon: const Icon(Icons.home, color: Colors.white),
                label: 'Home'.tr),
            NavigationDestination(
                icon: const Icon(Icons.movie_outlined),
                selectedIcon: const Icon(Icons.movie, color: Colors.white),
                label: 'Movies'.tr),
            NavigationDestination(
                icon: const Icon(Icons.local_activity_outlined),
                selectedIcon:
                    const Icon(Icons.local_activity, color: Colors.white),
                label: 'Cinemas'.tr),
            NavigationDestination(
                icon: const Icon(Icons.bookmark_border),
                selectedIcon: const Icon(Icons.bookmark, color: Colors.white),
                label: 'My List'.tr),
            NavigationDestination(
                icon: const Icon(Icons.person_outline),
                selectedIcon: const Icon(Icons.person, color: Colors.white),
                label: 'Profile'.tr),
          ],
        ),
      ),
    );
  }
}