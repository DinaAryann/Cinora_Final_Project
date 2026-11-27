import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/movie.dart';
import 'user_session.dart';

class UserReview {
  final Movie movie;
  final int stars;
  final String text;
  UserReview(this.movie, this.stars, this.text);

  Map<String, dynamic> toJson() =>
      {'movie': movie.toJson(), 'stars': stars, 'text': text};

  factory UserReview.fromJson(Map<String, dynamic> j) =>
      UserReview(Movie.fromJson(j['movie']), j['stars'], j['text']);
}

class UserData extends ChangeNotifier {
  UserData._();
  static final UserData instance = UserData._();

  final List<Movie> watchlist = [];
  final Map<int, UserReview> reviews = {};

  String _k(String k) =>
      '${k}_${UserSession.email.isEmpty ? 'guest' : UserSession.email.toLowerCase()}';

  /// Loads the signed-in user's data. The very first account created on this
  /// phone also inherits data saved before accounts existed.
  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    final mig = UserSession.email.isNotEmpty &&
        !(p.getBool('legacy_data_migrated') ?? false);
    var w = p.getString(_k('watchlist'));
    var r = p.getString(_k('reviews'));
    if (mig) {
      w ??= p.getString('watchlist');
      r ??= p.getString('reviews');
      await p.setBool('legacy_data_migrated', true);
    }
    watchlist.clear();
    reviews.clear();
    if (w != null) {
      watchlist.addAll((json.decode(w) as List).map((e) => Movie.fromJson(e)));
    }
    if (r != null) {
      for (final e in json.decode(r) as List) {
        final rv = UserReview.fromJson(e);
        reviews[rv.movie.id] = rv;
      }
    }
    notifyListeners();
    if (mig) await _save();
  }

  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    await p.setString(
        _k('watchlist'), json.encode(watchlist.map((m) => m.toJson()).toList()));
    await p.setString(_k('reviews'),
        json.encode(reviews.values.map((r) => r.toJson()).toList()));
  }

  bool inWatchlist(int id) => watchlist.any((m) => m.id == id);

  Future<void> toggleWatchlist(Movie m) async {
    if (inWatchlist(m.id)) {
      watchlist.removeWhere((x) => x.id == m.id);
    } else {
      watchlist.insert(0, m);
    }
    notifyListeners();
    await _save();
  }

  Future<void> saveReview(UserReview r) async {
    reviews[r.movie.id] = r;
    notifyListeners();
    await _save();
  }

  Future<void> deleteReview(int movieId) async {
    reviews.remove(movieId);
    notifyListeners();
    await _save();
  }
}