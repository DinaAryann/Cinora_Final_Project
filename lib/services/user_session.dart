class UserSession {
  static String name = 'Guest';
  static String email = '';
  static String role = 'customer'; // customer | cinema_admin | super_admin
  static String? cinemaId;

  static bool get isSuperAdmin => role == 'super_admin';
  static bool get isCinemaAdmin => role == 'cinema_admin';
  static bool get isStaff => isSuperAdmin || isCinemaAdmin;
}