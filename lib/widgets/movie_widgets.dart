import 'package:flutter/material.dart' hide Text;
import 'package:cinora/widgets/cinora_text.dart';
import '../models/movie.dart';
import '../theme.dart';
import '../screens/movie_detail_screen.dart';

class NetImage extends StatelessWidget {
  final String? url;
  const NetImage(this.url, {super.key});

  @override
  Widget build(BuildContext context) {
    final ph = Container(
      color: Theme.of(context).colorScheme.surface,
      child: const Center(child: Icon(Icons.movie_outlined)),
    );
    if (url == null) return ph;
    return Image.network(
      url!,
      fit: BoxFit.cover,
      loadingBuilder: (c, child, p) => p == null ? child : ph,
      errorBuilder: (c, e, s) => ph,
    );
  }
}

class SectionHeader extends StatelessWidget {
  final String title;
  final VoidCallback? onSeeAll;
  const SectionHeader(this.title, {super.key, this.onSeeAll});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 12),
      child: Row(
        children: [
          Text(title, style: AppTheme.serif(22, cs.onSurface)),
          const Spacer(),
          if (onSeeAll != null)
            GestureDetector(
              onTap: onSeeAll,
              child: Row(children: [
                Text('See all',
                    style: TextStyle(color: cs.onSurface.withValues(alpha: 0.7))),
                const SizedBox(width: 4),
                Icon(Icons.arrow_forward,
                    size: 16, color: cs.onSurface.withValues(alpha: 0.7)),
              ]),
            ),
        ],
      ),
    );
  }
}

void openMovie(BuildContext context, Movie m) => Navigator.push(
    context, MaterialPageRoute(builder: (_) => MovieDetailScreen(m)));

class NowShowingCard extends StatelessWidget {
  final Movie movie;
  const NowShowingCard(this.movie, {super.key});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => openMovie(context, movie),
      child: SizedBox(
        width: 300,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(22),
          child: Stack(
            fit: StackFit.expand,
            children: [
              NetImage(movie.backdrop ?? movie.poster),
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.75)
                    ],
                    stops: const [0.35, 1],
                  ),
                ),
              ),
              Positioned(
                left: 16,
                bottom: 14,
                right: 70,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(movie.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.serif(22, Colors.white)),
                    const SizedBox(height: 4),
                    Row(children: [
                      const Icon(Icons.star,
                          color: Color(0xFFF5A623), size: 16),
                      const SizedBox(width: 4),
                      Text(movie.rating.toStringAsFixed(1),
                          style: const TextStyle(color: Colors.white)),
                    ]),
                  ],
                ),
              ),
              Positioned(
                right: 14,
                bottom: 14,
                child: Container(
                  width: 46,
                  height: 46,
                  decoration: const BoxDecoration(
                      color: Colors.white, shape: BoxShape.circle),
                  child: const Icon(Icons.play_arrow_rounded,
                      color: Colors.black, size: 28),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class PosterCard extends StatelessWidget {
  final Movie movie;
  const PosterCard(this.movie, {super.key});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => openMovie(context, movie),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AspectRatio(
            aspectRatio: 2 / 3,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: NetImage(movie.poster),
            ),
          ),
          const SizedBox(height: 6),
          Text(movie.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style:
                  const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }
}
class PosterRow extends StatelessWidget {
  final List<Movie> movies;
  const PosterRow(this.movies, {super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 235,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 24),
        itemCount: movies.length,
        separatorBuilder: (_, __) => const SizedBox(width: 14),
        itemBuilder: (_, i) => SizedBox(width: 130, child: PosterCard(movies[i])),
      ),
    );
  }
}

IconData genreIcon(int id) {
  switch (id) {
    case 28: return Icons.sports_martial_arts;
    case 12: return Icons.explore;
    case 16: return Icons.animation;
    case 35: return Icons.sentiment_very_satisfied;
    case 80: return Icons.gavel;
    case 99: return Icons.videocam;
    case 18: return Icons.theater_comedy;
    case 10751: return Icons.family_restroom;
    case 14: return Icons.auto_fix_high;
    case 36: return Icons.history_edu;
    case 27: return Icons.sentiment_very_dissatisfied;
    case 10402: return Icons.music_note;
    case 9648: return Icons.search;
    case 10749: return Icons.favorite;
    case 878: return Icons.rocket_launch;
    case 10770: return Icons.tv;
    case 53: return Icons.bolt;
    case 10752: return Icons.shield;
    case 37: return Icons.landscape;
    default: return Icons.movie;
  }
}

class GenreChip extends StatelessWidget {
  final Genre genre;
  final VoidCallback onTap;
  const GenreChip(this.genre, {super.key, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: 74,
        child: Column(
          children: [
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: cs.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: cs.onSurface.withValues(alpha: 0.08)),
              ),
              child: Icon(genreIcon(genre.id), size: 28),
            ),
            const SizedBox(height: 6),
            Text(genre.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12)),
          ],
        ),
      ),
    );
  }
}