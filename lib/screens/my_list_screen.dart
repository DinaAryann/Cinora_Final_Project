import 'package:flutter/material.dart' hide Text;
import 'package:cinora/widgets/cinora_text.dart';
import '../services/user_data.dart';
import '../theme.dart';
import '../widgets/movie_widgets.dart';
import '../widgets/backdrops.dart';

class MyListScreen extends StatefulWidget {
  final bool showBack;
  const MyListScreen({super.key, this.showBack = false});

  @override
  State<MyListScreen> createState() => _MyListScreenState();
}

class _MyListScreenState extends State<MyListScreen> {
  int _tab = 0;

  Widget _pill(String label, int i) {
    final cs = Theme.of(context).colorScheme;
    final sel = _tab == i;
    return GestureDetector(
      onTap: () => setState(() => _tab = i),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 10),
        decoration: BoxDecoration(
          color: sel ? cs.primary : cs.surface,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Text(label,
            style: TextStyle(
                color: sel ? Colors.white : cs.onSurface,
                fontWeight: FontWeight.w600)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
            return BackdropScaffold(
      style: BackdropStyle.list,
      appBar: widget.showBack
          ? AppBar(backgroundColor: Colors.transparent, scrolledUnderElevation: 0)
          : null,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 16),
              Text('My List', style: AppTheme.serif(32, cs.onSurface)),
              const SizedBox(height: 16),
              Row(children: [
                _pill('Watchlist', 0),
                const SizedBox(width: 10),
                _pill('Reviewed', 1),
              ]),
              const SizedBox(height: 16),
              Expanded(
                child: ListenableBuilder(
                  listenable: UserData.instance,
                  builder: (_, __) {
                    final movies = _tab == 0
                        ? UserData.instance.watchlist
                        : UserData.instance.reviews.values
                            .map((r) => r.movie)
                            .toList();
                    if (movies.isEmpty) {
                      return Center(
                        child: Text(
                          _tab == 0
                              ? 'Your watchlist is empty.\nTap the bookmark on any movie.'
                              : "You haven't reviewed any movies yet.",
                          textAlign: TextAlign.center,
                        ),
                      );
                    }
                    return GridView.builder(
                      padding: const EdgeInsets.only(bottom: 16),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 3,
                        mainAxisSpacing: 14,
                        crossAxisSpacing: 12,
                        childAspectRatio: 0.55,
                      ),
                      itemCount: movies.length,
                      itemBuilder: (_, i) => PosterCard(movies[i]),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}