import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sbf;
import 'app_settings.dart';
import 'server.dart';
import 'user_data.dart';
import 'user_session.dart';

class AuthException implements Exception {
  final String message;
  AuthException(this.message);
  @override
  String toString() => message;
}

/// Customer accounts, now stored on the Cinora server (Supabase).
class AuthService {
  AuthService._();
  static final AuthService instance = AuthService._();

  // kept so older screens still compile; the server does not use them
  static const questions = [
    'What was the name of your first pet?',
    'In which city were you born?',
    'What is your favorite movie?',
  ];

  static bool validEmail(String e) =>
      RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(e.trim());

  static String? passwordProblem(String p) {
    if (p.length < 8) return 'Password must be at least 8 characters.';
    if (!RegExp(r'[A-Za-z]').hasMatch(p) || !RegExp(r'\d').hasMatch(p)) {
      return 'Password needs at least one letter and one number.';
    }
    return null;
  }

  String _norm(String a) => a.trim().toLowerCase();

  // ---------------- attempt limiting (on top of the server's own limits) ----------------
  final Map<String, int> _fails = {};
  final Map<String, DateTime> _lock = {};

  void _checkLock(String e) {
    final l = _lock[e];
    if (l != null && DateTime.now().isBefore(l)) {
      final s = l.difference(DateTime.now()).inSeconds + 1;
      throw AuthException('Too many attempts. Try again in $s seconds.');
    }
  }

  void _fail(String e) {
    final n = (_fails[e] ?? 0) + 1;
    _fails[e] = n;
    if (n >= 5) {
      _lock[e] = DateTime.now().add(const Duration(seconds: 30));
      _fails[e] = 0;
    }
  }

  // ---------------- session ----------------
  Future<Map<String, dynamic>> _profile(String uid) async =>
      Map<String, dynamic>.from(await sb.from('profiles').select().eq('id', uid).single());

  void _apply(Map<String, dynamic> p) {
    final email = '${p['email']}'.toLowerCase();
    final name = '${p['full_name'] ?? ''}'.trim();
    UserSession.email = email;
    UserSession.name = name.isEmpty ? email.split('@').first : name;
    UserSession.role = '${p['role'] ?? 'customer'}';
    UserSession.cinemaId = p['cinema_id'] as String?;
  }

  Future<void> _start(Map<String, dynamic> p) async {
    _apply(p);
    await UserData.instance.load();
    await AppSettings.instance.load();
  }

  Future<void> _safeSignOut() async {
    try {
      await sb.auth.signOut();
    } catch (_) {}
  }

  /// Loads the profile. Staff and suspended accounts are refused in the phone app.
  Future<Map<String, dynamic>> _customerProfile(String uid) async {
    final p = await _profile(uid);
    if (p['status'] == 'suspended') {
      await _safeSignOut();
      throw AuthException('This account has been suspended. Please contact support.');
    }
    if ('${p['role'] ?? 'customer'}' != 'customer') {
      await _safeSignOut();
      throw AuthException(
          'This is a staff account. Staff please use the Cinora admin website.');
    }
    return p;
  }

  Future<bool> restoreSession() async {
    final s = sb.auth.currentSession;
    if (s == null) return false;
    final prefs = await SharedPreferences.getInstance();
    if (!(prefs.getBool('remember_me') ?? true)) {
      await _safeSignOut();
      return false;
    }
    try {
      _apply(await _customerProfile(s.user.id));
      return true;
    } on AuthException {
      return false;
    } catch (_) {
      // offline: trust the saved session
      final u = s.user;
      final email = (u.email ?? '').toLowerCase();
      final n = '${u.userMetadata?['full_name'] ?? ''}'.trim();
      UserSession.email = email;
      UserSession.name = n.isEmpty ? email.split('@').first : n;
      UserSession.role = 'customer';
      return true;
    }
  }

  Future<void> logout() async {
    await _safeSignOut();
    UserSession.name = 'Guest';
    UserSession.email = '';
    UserSession.role = 'customer';
    UserSession.cinemaId = null;
    await UserData.instance.load();
    await AppSettings.instance.load();
  }

  // ---------------- sign up / sign in ----------------
  Future<void> register({
    required String name,
    required String email,
    required String password,
    required String city,
    String question = '',
    String answer = '',
  }) async {
    final e = _norm(email);
    if (name.trim().length < 2) throw AuthException('Enter your full name');
    if (!validEmail(e)) throw AuthException('Enter a valid email');
    final problem = passwordProblem(password);
    if (problem != null) throw AuthException(problem);
    try {
      final res = await sb.auth
          .signUp(email: e, password: password, data: {'full_name': name.trim()});
      final u = res.user;
      if (u == null) throw AuthException('Could not create the account. Please try again.');
      if (res.session == null) {
        throw AuthException('Account created. Please confirm your email, then sign in.');
      }
      await sb.from('profiles').update({'city': city.trim()}).eq('id', u.id);
      final p = await _customerProfile(u.id);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('remember_me', true);
      await _start(p);
      await AppSettings.instance.update(() => AppSettings.instance.city = city.trim());
    } on sbf.AuthException catch (err) {
      final m = err.message.toLowerCase();
      if (m.contains('already registered') || m.contains('already been registered')) {
        throw AuthException('An account with this email already exists.');
      }
      throw AuthException(err.message);
    }
  }

  Future<void> login(String email, String password, {bool remember = true}) async {
    final e = _norm(email);
    _checkLock(e);
    try {
      final res = await sb.auth.signInWithPassword(email: e, password: password);
      final u = res.user;
      if (u == null) throw AuthException('Could not sign in. Please try again.');
      final p = await _customerProfile(u.id);
      _fails.remove(e);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('remember_me', remember);
      await _start(p);
    } on sbf.AuthException catch (err) {
      _fail(e);
      final m = err.message.toLowerCase();
      if (m.contains('invalid login')) throw AuthException('Incorrect email or password.');
      if (m.contains('not confirmed')) {
        throw AuthException('Please confirm your email first, then sign in.');
      }
      throw AuthException(err.message);
    }
  }

  // ---------------- forgot password (6-digit code by email) ----------------
  Future<void> sendResetCode(String email) async {
    final e = _norm(email);
    if (!validEmail(e)) throw AuthException('Enter a valid email');
    try {
      await sb.auth.signInWithOtp(email: e, shouldCreateUser: false);
    } on sbf.AuthException catch (err) {
      final m = err.message.toLowerCase();
      if (m.contains('signups not allowed') || m.contains('not found')) {
        throw AuthException('No account found with this email.');
      }
      if (m.contains('rate') || m.contains('seconds')) {
        throw AuthException('Please wait a minute before asking for another code.');
      }
      throw AuthException(err.message);
    }
  }

  Future<void> resetWithCode({
    required String email,
    required String code,
    required String newPassword,
  }) async {
    final e = _norm(email);
    final problem = passwordProblem(newPassword);
    if (problem != null) throw AuthException(problem);
    try {
      final res = await sb.auth
          .verifyOTP(email: e, token: code.trim(), type: sbf.OtpType.email);
      final u = res.user ?? sb.auth.currentUser;
      if (u == null) throw AuthException('That code is not correct.');
      await sb.auth.updateUser(sbf.UserAttributes(password: newPassword));
      final p = await _customerProfile(u.id);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('remember_me', true);
      await _start(p);
    } on sbf.AuthException catch (err) {
      final m = err.message.toLowerCase();
      if (m.contains('expired') || m.contains('invalid')) {
        throw AuthException('That code is not correct or has expired.');
      }
      throw AuthException(err.message);
    }
  }

  // ---------------- account ----------------
  Future<void> changePassword(String current, String newPassword) async {
    final e = UserSession.email.toLowerCase();
    if (e.isEmpty) throw AuthException('Please sign in again.');
    _checkLock(e);
    final problem = passwordProblem(newPassword);
    if (problem != null) throw AuthException(problem);
    try {
      await sb.auth.signInWithPassword(email: e, password: current);
    } on sbf.AuthException {
      _fail(e);
      throw AuthException('Your current password is not correct.');
    }
    try {
      await sb.auth.updateUser(sbf.UserAttributes(password: newPassword));
      _fails.remove(e);
    } on sbf.AuthException catch (err) {
      throw AuthException(err.message);
    }
  }

  Future<void> updateName(String name) async {
    final uid = sb.auth.currentUser?.id;
    if (uid == null) return;
    await sb.from('profiles').update({'full_name': name.trim()}).eq('id', uid);
    UserSession.name = name.trim();
  }

  Future<void> deleteAccount() async {
    final e = UserSession.email.toLowerCase();
    if (e.isEmpty) return;
    await sb.rpc('delete_my_account');
    final p = await SharedPreferences.getInstance();
    for (final k in p.getKeys().where((k) => k.endsWith('_$e')).toList()) {
      await p.remove(k);
    }
    await logout();
  }
}
