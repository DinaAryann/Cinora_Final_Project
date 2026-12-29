import 'movie.dart';

const _wd = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const _mo = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
];

String fmtTime(DateTime d) {
  final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
  final m = d.minute.toString().padLeft(2, '0');
  return '$h:$m ${d.hour >= 12 ? 'PM' : 'AM'}';
}

String fmtDay(DateTime d) =>
    '${_wd[d.weekday - 1]}, ${_mo[d.month - 1]} ${d.day}';
String fmtShort(DateTime d) => '${_mo[d.month - 1]} ${d.day}';
String fmtWeekday(DateTime d) => _wd[d.weekday - 1];
String money(double v) => '\$${v.toStringAsFixed(2)}';

class Hall {
  final String name;
  final String type;
  final int rows;
  final int cols;
  final double price;
  const Hall(this.name, this.type, this.rows, this.cols, this.price);
}
class Cinema {
  final String id;
  final String name;
  final String address;
  final String phone;
  final String email;
  final String hours;
  final String image;
  final double rating;
  final String reviews;
  final double distanceKm;
  final double lat;
  final double lng;
  final List<Hall> halls;
  const Cinema({
    required this.id,
    required this.name,
    required this.address,
    required this.phone,
    required this.email,
    required this.hours,
    required this.image,
    required this.rating,
    required this.reviews,
    required this.distanceKm,
    required this.lat,
    required this.lng,
    required this.halls,
  });
}

class Showtime {
  final String id;
  final Cinema cinema;
  final Hall hall;
  final Movie movie;
  final DateTime start;
  Showtime({
    required this.id,
    required this.cinema,
    required this.hall,
    required this.movie,
    required this.start,
  });
}

class SnackItem {
  final String id;
  final String name;
  final String category;
  final double price;
  final String emoji;
  final String? desc;
  const SnackItem(this.id, this.name, this.category, this.price, this.emoji,
      [this.desc]);
}

class SnackLine {
  final String name;
  final double unitPrice;
  final int qty;
  SnackLine(this.name, this.unitPrice, this.qty);
  double get total => unitPrice * qty;
}

class Booking {
  final String id;
  final String code;
  final String cinemaName;
  final String hallName;
  final int movieId;
  final String movieTitle;
  final String? posterPath;
  final DateTime start;
  final List<String> seats;
  final List<String> holders;
  final List<SnackLine> snacks;
  final double ticketsTotal;
  final double snacksTotal;
  final double fee;
  final double discount;
  final double total;
  final int pointsEarned;
  final int pointsUsed;
  final List<int> genreIds;
  final String payMethod;
  final String last4;
  final String contactName;
  final String contactPhone;
  final DateTime createdAt;

  Booking({
    required this.id,
    required this.code,
    required this.cinemaName,
    required this.hallName,
    required this.movieId,
    required this.movieTitle,
    required this.posterPath,
    required this.start,
    required this.seats,
    required this.holders,
    required this.snacks,
    required this.ticketsTotal,
    required this.snacksTotal,
    required this.fee,
    required this.discount,
    required this.total,
    required this.pointsEarned,
    required this.pointsUsed,
    required this.genreIds,
    required this.payMethod,
    required this.last4,
    required this.contactName,
    required this.contactPhone,
    required this.createdAt,
  });

  String? get poster => posterPath == null
      ? null
      : 'https://image.tmdb.org/t/p/w500$posterPath';
  bool get payAtCinema => payMethod == 'Pay at cinema';
}