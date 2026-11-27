import 'package:flutter/material.dart' hide Text;
import 'package:cinora/widgets/cinora_text.dart';
import '../models/movie.dart';
import '../theme.dart';
import '../widgets/movie_widgets.dart';

class MovieGridScreen extends StatelessWidget {
  final String title;
  final Future<List<Movie>> future;
  const MovieGridScreen({super.key, required this.title, required this.future});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        scrolledUnderElevation: 0,
        title: Text(title, style: AppTheme.serif(24, cs.onSurface)),
      ),
      body: FutureBuilder<List<Movie>>(
        future: future,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return const Center(child: Text('Could not load movies'));
          }
          final movies = snap.data!;
          if (movies.isEmpty) {
            return const Center(child: Text('No movies found'));
          }
          return GridView.builder(
            padding: const EdgeInsets.all(16),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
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
    );
  }
}