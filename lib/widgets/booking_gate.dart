import 'package:flutter/material.dart' hide Text;
import 'package:cinora/widgets/cinora_text.dart';
import '../models/booking_models.dart';
import '../models/movie.dart';
import '../screens/cinemas_screen.dart';
import '../services/availability.dart';

/// Opens booking only if the movie can really be booked.
Future<void> openBooking(BuildContext context, Movie m) async {
  final a = await Availability.of(m);
  if (!context.mounted) return;
  if (!a.bookable) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(a.status == ShowStatus.comingLater
          ? 'Tickets open on ${fmtDay(a.salesOpen!)}'
          : 'Not in cinemas right now'),
    ));
    return;
  }
  Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => CinemasScreen(onlyMovie: m)),
  );
}