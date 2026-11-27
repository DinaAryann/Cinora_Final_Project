import 'package:flutter/material.dart' hide Text;
import 'package:cinora/widgets/cinora_text.dart';
import '../models/movie.dart';
import '../services/app_settings.dart';
import '../services/tmdb_service.dart';
import '../services/weather_service.dart';
import '../theme.dart';
import '../widgets/movie_widgets.dart';
import 'edit_profile_screen.dart';
import '../widgets/backdrops.dart';

class WeatherScreen extends StatefulWidget {
  const WeatherScreen({super.key});

  @override
  State<WeatherScreen> createState() => _WeatherScreenState();
}

class _WeatherScreenState extends State<WeatherScreen> {
  late Future<WeatherInfo> _w = WeatherService.forCity(AppSettings.instance.city);
  final Map<String, Future<List<Movie>>> _movies = {};

  Future<void> _changeCity() async {
    await Navigator.push(context,
        MaterialPageRoute(builder: (_) => const EditProfileScreen()));
    if (!mounted) return;
    setState(() {
      _w = WeatherService.forCity(AppSettings.instance.city);
    });
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
        return BackdropScaffold(
      style: BackdropStyle.soft,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        scrolledUnderElevation: 0,
        title: Text('Weather Picks', style: AppTheme.serif(24, cs.onSurface)),
      ),
      body: FutureBuilder<WeatherInfo>(
        future: _w,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            final notFound = snap.error is CityNotFoundException;
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('🌍', style: TextStyle(fontSize: 56)),
                    const SizedBox(height: 10),
                    Text(
                        notFound
                            ? 'We could not find "${AppSettings.instance.city}".'
                            : 'Could not load the weather. Check your internet.',
                        textAlign: TextAlign.center),
                    const SizedBox(height: 14),
                    ElevatedButton(
                        onPressed: _changeCity,
                        child: const Text('Change city')),
                  ],
                ),
              ),
            );
          }
          final w = snap.data!;
          final mood = WeatherService.moodFor(w);
          final f = _movies.putIfAbsent(
              mood.label, () => TmdbService.byGenres(mood.genres));
          return ListView(
            padding: const EdgeInsets.fromLTRB(24, 4, 24, 32),
            children: [
              Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(28),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(mood.colorA), Color(mood.colorB)],
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      const Icon(Icons.place_outlined,
                          color: Colors.white70, size: 18),
                      const SizedBox(width: 4),
                      Text(w.city,
                          style: const TextStyle(
                              color: Colors.white70, fontWeight: FontWeight.w600)),
                    ]),
                    const SizedBox(height: 8),
                    Row(children: [
                      Text(mood.emoji, style: const TextStyle(fontSize: 64)),
                      const SizedBox(width: 16),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${w.temp.round()}°C',
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 42,
                                  fontWeight: FontWeight.w800,
                                  height: 1)),
                          Text(mood.label,
                              style: const TextStyle(
                                  color: Colors.white, fontSize: 16)),
                        ],
                      ),
                    ]),
                    const SizedBox(height: 14),
                    Text(mood.headline,
                        style: AppTheme.serif(24, Colors.white)
                            .copyWith(height: 1.15)),
                  ],
                ),
              ),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: _changeCity,
                  icon: const Icon(Icons.edit_location_alt_outlined, size: 18),
                  label: const Text('Change city'),
                ),
              ),
              Text('Picked for this weather',
                  style: AppTheme.serif(22, cs.onSurface)),
              const SizedBox(height: 12),
              FutureBuilder<List<Movie>>(
                future: f,
                builder: (context, ms) {
                  if (ms.hasError) {
                    return const Text('Could not load movies.');
                  }
                  if (!ms.hasData) {
                    return const Padding(
                        padding: EdgeInsets.all(32),
                        child: Center(child: CircularProgressIndicator()));
                  }
                  return GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      mainAxisSpacing: 14,
                      crossAxisSpacing: 12,
                      childAspectRatio: 0.55,
                    ),
                    itemCount: ms.data!.length,
                    itemBuilder: (_, i) => PosterCard(ms.data![i]),
                  );
                },
              ),
            ],
          );
        },
      ),
    );
  }
}