import 'package:flutter/material.dart' hide Text;
import 'package:cinora/widgets/cinora_text.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/tmdb_extra.dart';
import '../theme.dart';
import 'movie_widgets.dart';

class WhereToWatch extends StatefulWidget {
  final int movieId;
  const WhereToWatch(this.movieId, {super.key});

  @override
  State<WhereToWatch> createState() => _WhereToWatchState();
}

class _WhereToWatchState extends State<WhereToWatch> {
  late final Future<WatchInfo?> _f = TmdbExtra.watch(widget.movieId);

  Future<void> _open(String? link) async {
    if (link == null) return;
    try {
      await launchUrl(Uri.parse(link), mode: LaunchMode.externalApplication);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final faded =
        TextStyle(fontSize: 12, color: cs.onSurface.withValues(alpha: 0.55));
    return FutureBuilder<WatchInfo?>(
      future: _f,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const SizedBox.shrink();
        }
        final info = snap.data;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Where to watch', style: AppTheme.serif(20, cs.onSurface)),
            const SizedBox(height: 10),
            if (info == null)
              Text('Not available to stream or rent right now.', style: faded)
            else ...[
              if (info.region != TmdbExtra.region)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text('Showing availability in the US', style: faded),
                ),
              _group('Stream', info.stream, info, cs),
              _group('Rent', info.rent, info, cs),
              _group('Buy', info.buy, info, cs),
              const SizedBox(height: 4),
              Text('Streaming data by JustWatch', style: faded),
            ],
          ],
        );
      },
    );
  }

  Widget _group(
      String label, List<WatchProvider> list, WatchInfo info, ColorScheme cs) {
    if (list.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final p in list)
                GestureDetector(
                  onTap: () => _open(info.link),
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(6, 6, 12, 6),
                    decoration: BoxDecoration(
                      color: cs.surface,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(
                          color: cs.onSurface.withValues(alpha: 0.08)),
                    ),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      ClipOval(
                        child: SizedBox(
                            width: 28, height: 28, child: NetImage(p.logo)),
                      ),
                      const SizedBox(width: 8),
                      Text(p.name,
                          style: const TextStyle(
                              fontSize: 12, fontWeight: FontWeight.w600)),
                    ]),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}