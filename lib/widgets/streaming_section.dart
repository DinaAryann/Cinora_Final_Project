import 'package:flutter/material.dart' hide Text;
import 'package:cinora/widgets/cinora_text.dart';
import '../screens/movie_grid_screen.dart';
import '../services/tmdb_extra.dart';
import '../theme.dart';
import 'movie_widgets.dart';

class _Svc {
  final int id;
  final String name;
  final Color color;
  const _Svc(this.id, this.name, this.color);
}

const _services = [
  _Svc(8, 'Netflix', Color(0xFFE50914)),
  _Svc(9, 'Prime Video', Color(0xFF00A8E1)),
  _Svc(337, 'Disney+', Color(0xFF113CCF)),
  _Svc(1899, 'Max', Color(0xFF5822B4)),
  _Svc(350, 'Apple TV+', Color(0xFF2B2B2B)),
  _Svc(15, 'Hulu', Color(0xFF1CE783)),
  _Svc(531, 'Paramount+', Color(0xFF0064FF)),
];

class StreamingSection extends StatefulWidget {
  const StreamingSection({super.key});

  @override
  State<StreamingSection> createState() => _StreamingSectionState();
}

class _StreamingSectionState extends State<StreamingSection> {
  int _sel = 8;
  late Future<StreamResult> _f = TmdbExtra.streaming(8);

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final faded = TextStyle(fontSize: 12, color: cs.onSurface.withValues(alpha: 0.55));
    final name = _services.firstWhere((s) => s.id == _sel).name;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          'Now Streaming',
          onSeeAll: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => MovieGridScreen(
                title: name,
                future: TmdbExtra.streaming(_sel).then((r) => r.movies),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Text('Pick a service to see what is popular on it.',
              style: TextStyle(
                  fontSize: 13, color: cs.onSurface.withValues(alpha: 0.6))),
        ),
        const SizedBox(height: 14),
        SizedBox(
          height: 96,
          child: FutureBuilder<Map<int, String>>(
            future: TmdbExtra.logos(),
            builder: (context, snap) {
              final logos = snap.data ?? const <int, String>{};
              return ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 24),
                itemCount: _services.length,
                separatorBuilder: (_, __) => const SizedBox(width: 14),
                itemBuilder: (_, i) {
                  final s = _services[i];
                  final sel = s.id == _sel;
                  final logo = logos[s.id];
                  return GestureDetector(
                    onTap: () => setState(() {
                      _sel = s.id;
                      _f = TmdbExtra.streaming(s.id);
                    }),
                    child: SizedBox(
                      width: 68,
                      child: Column(children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          width: 60,
                          height: 60,
                          padding: EdgeInsets.all(sel ? 2.5 : 0),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                                color: sel
                                    ? AppTheme.link(context)
                                    : Colors.transparent,
                                width: 3),
                          ),
                          child: ClipOval(
                            child: logo != null
                                ? NetImage(logo)
                                : Container(
                                    color: s.color,
                                    alignment: Alignment.center,
                                    child: Text(s.name[0],
                                        style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 22,
                                            fontWeight: FontWeight.w800)),
                                  ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(s.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                fontSize: 11,
                                fontWeight:
                                    sel ? FontWeight.w800 : FontWeight.w500)),
                      ]),
                    ),
                  );
                },
              );
            },
          ),
        ),
        const SizedBox(height: 12),
        FutureBuilder<StreamResult>(
          future: _f,
          builder: (context, snap) {
            if (snap.hasError) {
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: const Text('Could not load movies. Check your internet.'),
              );
            }
            if (!snap.hasData) {
              return const SizedBox(
                  height: 120,
                  child: Center(child: CircularProgressIndicator()));
            }
            final r = snap.data!;
            if (r.movies.isEmpty) {
              return const Padding(
                padding: EdgeInsets.symmetric(horizontal: 24),
                child: Text('No movies found'),
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (r.fellBack)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 0, 24, 10),
                    child: Text(
                        'Showing the US catalog (no Iraq data for this service).',
                        style: faded),
                  ),
                PosterRow(r.movies.take(20).toList()),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 6, 24, 0),
                  child: Text('Streaming data by JustWatch', style: faded),
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}