import 'dart:convert';
import 'package:http/http.dart' as http;

class CityNotFoundException implements Exception {}

class WeatherInfo {
  final String city;
  final double temp;
  final int code;
  final bool isDay;
  const WeatherInfo(this.city, this.temp, this.code, this.isDay);
}

class WeatherMood {
  final String emoji;
  final String label;
  final String headline;
  final List<int> genres;
  final int colorA;
  final int colorB;
  const WeatherMood(
      this.emoji, this.label, this.headline, this.genres, this.colorA, this.colorB);
}

class WeatherService {
  static const _coords = <String, List<double>>{
    'sulaymaniyah': [35.5558, 45.4351],
    'sulaimaniyah': [35.5558, 45.4351],
    'sulaimani': [35.5558, 45.4351],
    'slemani': [35.5558, 45.4351],
    'erbil': [36.1912, 44.0092],
    'hawler': [36.1912, 44.0092],
    'hewler': [36.1912, 44.0092],
    'duhok': [36.8679, 42.9885],
    'dohuk': [36.8679, 42.9885],
    'kirkuk': [35.4681, 44.3922],
    'halabja': [35.1778, 45.9861],
    'zakho': [37.1442, 42.6869],
    'baghdad': [33.3152, 44.3661],
    'mosul': [36.3350, 43.1189],
    'basra': [30.5085, 47.7804],
    'najaf': [32.0259, 44.3462],
    'karbala': [32.6160, 44.0249],
  };

  static final Map<String, WeatherInfo> _cache = {};
  static final Map<String, DateTime> _at = {};

  static Future<List<double>> _locate(String key, String raw) async {
    for (final e in _coords.entries) {
      if (key.contains(e.key)) return e.value;
    }
    final uri = Uri.parse(
        'https://geocoding-api.open-meteo.com/v1/search?name=${Uri.encodeComponent(raw.trim())}&count=1&format=json');
    final res = await http.get(uri).timeout(const Duration(seconds: 12));
    final results = res.statusCode == 200
        ? (json.decode(res.body) as Map)['results'] as List?
        : null;
    if (results == null || results.isEmpty) throw CityNotFoundException();
    final r = results.first as Map;
    return [(r['latitude'] as num).toDouble(), (r['longitude'] as num).toDouble()];
  }

  static Future<WeatherInfo> forCity(String city) async {
    final key = city.trim().toLowerCase();
    final hit = _cache[key];
    final at = _at[key];
    if (hit != null && at != null && DateTime.now().difference(at).inMinutes < 20) {
      return hit;
    }
    final pos = await _locate(key, city);
    final uri = Uri.parse(
        'https://api.open-meteo.com/v1/forecast?latitude=${pos[0]}&longitude=${pos[1]}&current=temperature_2m,weather_code,is_day&timezone=auto');
    final res = await http.get(uri).timeout(const Duration(seconds: 12));
    if (res.statusCode != 200) throw Exception('weather');
    final cur = (json.decode(res.body) as Map)['current'] as Map;
    final w = WeatherInfo(
      city.trim(),
      (cur['temperature_2m'] as num).toDouble(),
      (cur['weather_code'] as num).toInt(),
      (cur['is_day'] as num) == 1,
    );
    _cache[key] = w;
    _at[key] = DateTime.now();
    return w;
  }

  static WeatherMood moodFor(WeatherInfo w) {
    final c = w.code;
    if (c >= 95) {
      return const WeatherMood('⛈️', 'Stormy', 'Storm outside, thrills inside',
          [53, 27, 9648], 0xFF1B1F3B, 0xFF4B3F72);
    }
    if ((c >= 51 && c <= 67) || (c >= 80 && c <= 82)) {
      return const WeatherMood('🌧️', 'Rainy', 'Perfect cozy movie weather',
          [18, 10749, 9648], 0xFF16324F, 0xFF3A6EA5);
    }
    if ((c >= 71 && c <= 77) || c == 85 || c == 86) {
      return const WeatherMood('❄️', 'Snowy', 'Snuggle up with something magical',
          [10751, 14, 16], 0xFF284B63, 0xFF9DB4C0);
    }
    if (c == 45 || c == 48) {
      return const WeatherMood('🌫️', 'Foggy', 'Mysterious vibes today',
          [9648, 53, 80], 0xFF2B2D42, 0xFF8D99AE);
    }
    if (w.temp >= 34) {
      return const WeatherMood('🥵', 'Scorching',
          'Escape the heat in a cool, dark cinema', [35, 12, 16], 0xFF9A3412, 0xFFF59E0B);
    }
    if (w.temp <= 8) {
      return const WeatherMood('🥶', 'Chilly', 'Warm up with a great story',
          [18, 14, 10749], 0xFF1E3A5F, 0xFF6B9AC4);
    }
    if (c <= 1) {
      return w.isDay
          ? const WeatherMood('☀️', 'Sunny', 'Feel-good picks for a bright day',
              [35, 12, 10751], 0xFFB45309, 0xFFFBBF24)
          : const WeatherMood('🌙', 'Clear night', 'A starry night calls for sci-fi',
              [878, 12, 14], 0xFF0B132B, 0xFF3A506B);
    }
    return const WeatherMood('☁️', 'Cloudy', 'A great day for a good story',
        [28, 12, 878], 0xFF374151, 0xFF9CA3AF);
  }
}