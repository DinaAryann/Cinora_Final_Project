import 'package:flutter/material.dart' hide Text;
import 'package:cinora/widgets/cinora_text.dart';
import '../models/movie.dart';
import '../screens/movie_grid_screen.dart';
import '../services/tmdb_service.dart';
import 'movie_widgets.dart';

class FanFavoritesSection extends StatefulWidget {
  const FanFavoritesSection({super.key});

  @override
  State<FanFavoritesSection> createState() => _FanFavoritesSectionState();
}

class _FanFavoritesSectionState extends State<FanFavoritesSection> {
  late final Future<List<Movie>> _f = TmdbService.fanFavorites();

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return FutureBuilder<List<Movie>>(
      future: _f,
      builder: (context, snap) {
        final list = snap.data;
        if (list == null || list.isEmpty) return const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionHeader(
              'Fan Favorites',
              onSeeAll: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => MovieGridScreen(
                      title: 'Fan Favorites',
                      future: TmdbService.fanFavorites()),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Text('Loved by fans around the world.',
                  style: TextStyle(
                      fontSize: 13, color: cs.onSurface.withValues(alpha: 0.6))),
            ),
            const SizedBox(height: 12),
            PosterRow(list),
          ],
        );
      },
    );
  }
}