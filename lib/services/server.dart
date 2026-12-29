import 'package:supabase_flutter/supabase_flutter.dart';

/// The one connection to the Cinora server (Supabase).
SupabaseClient get sb => Supabase.instance.client;

/// Server error text -> something a customer can read.
String friendlyError(Object e) {
  if (e is PostgrestException) {
    switch (e.message) {
      case 'seat_taken':
        return 'Someone just booked one of those seats. Please pick different seats.';
      case 'showtime_closed':
        return 'Booking for this show has closed.';
      case 'showtime_unavailable':
        return 'This show is no longer available.';
      case 'account_suspended':
        return 'Your account has been suspended. Please contact support.';
      case 'not_signed_in':
        return 'Please sign in again.';
      case 'too_late':
        return 'This booking can no longer be cancelled.';
    }
    return e.message;
  }
  return 'Something went wrong. Check your internet and try again.';
}
