import 'package:flutter/material.dart' hide Text;
import 'package:cinora/widgets/cinora_text.dart';
import '../models/booking_models.dart';
import '../models/movie.dart';
import '../services/availability.dart';
import '../services/tmdb_service.dart';
import 'movie_widgets.dart';

class PresaleSection extends StatefulWidget {
  const PresaleSection({super.key});

  @override
  State<PresaleSection> createState() => _PresaleSectionState();
}

class _PresaleSectionState extends State<PresaleSection> {
  late final Future<List<Movie>> _f = TmdbService.upcoming().then((l) {
    final n = DateTime.now();
    final limit = DateTime(n.year, n.month, n.day)
        .add(const Duration(days: Availability.preSaleDays));
    return l.where((m) => !m.release!.isAfter(limit)).take(10).toList();
  });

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
            const SectionHeader('Reserve Early'),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Text('Book seats before release day.',
                  style: TextStyle(
                      fontSize: 13, color: cs.onSurface.withValues(alpha: 0.6))),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 250,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 24),
                itemCount: list.length,
                separatorBuilder: (_, __) => const SizedBox(width: 14),
                itemBuilder: (_, i) {
                  final m = list[i];
                  return GestureDetector(
                    onTap: () => openMovie(context, m),
                    child: SizedBox(
                      width: 130,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AspectRatio(
                            aspectRatio: 2 / 3,
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(16),
                                  child: NetImage(m.poster),
                                ),
                                Positioned(
                                  left: 8,
                                  top: 8,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF8E1220),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text('Out ${fmtShort(m.release!)}',
                                        style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700)),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(m.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 13, fontWeight: FontWeight.w500)),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }
}