import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as pth;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';
import 'admin_data.dart';
import 'app_settings.dart';
import 'user_data.dart';
import 'user_session.dart';

class AuthException implements Exception {
  final String message;
  AuthException(this.message);
  @override
  String toString() => message;
}

class AppUser {
  final String email;
  final String name;
  final String role;
  final String status;
  final String? cinemaId;
  final DateTime createdAt;
  const AppUser(
      this.email, this.name, this.role, this.status, this.cinemaId, this.createdAt);
}

class AuthService {
  AuthService._();
  static final AuthService instance = AuthService._();

  static const questions = [
    'What was the name of your first pet?',
    'In which city were you born?',
    'What is your favorite movie?',
    'What was your first school called?',
    'What was your childhood nickname?',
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

  // ---------------- database ----------------

  Database? _db;
  Future<Database> get _database async {
    if (_db != null) return _db!;
    final path = pth.join(await getDatabasesPath(), 'cinora_auth.db');
    _db = await openDatabase(
      path,
      version: 2,
      onCreate: (d, v) async {
        await d.execute('''
          CREATE TABLE users (
            email TEXT PRIMARY KEY,
            name TEXT NOT NULL,
            salt TEXT NOT NULL,
            hash TEXT NOT NULL,
            sec_question TEXT NOT NULL,
            sec_salt TEXT NOT NULL,
            sec_hash TEXT NOT NULL,
            created_at TEXT NOT NULL,
            role TEXT NOT NULL DEFAULT 'customer',
            cinema_id TEXT,
            status TEXT NOT NULL DEFAULT 'active'
          )''');
        await _seed(d);
      },
      onUpgrade: (d, oldV, newV) async {
        if (oldV < 2) {
          await d.execute(
              "ALTER TABLE users ADD COLUMN role TEXT NOT NULL DEFAULT 'customer'");
          await d.execute('ALTER TABLE users ADD COLUMN cinema_id TEXT');
          await d.execute(
              "ALTER TABLE users ADD COLUMN status TEXT NOT NULL DEFAULT 'active'");
          await _seed(d);
        }
      },
    );
    return _db!;
  }

  /// Demo staff accounts so you can log in as an admin right away.
  Future<void> _seed(Database d) async {
    Future<void> add(String email, String name, String role, String? cinema,
        String pw) async {
      final salt = _salt();
      final ss = _salt();
      await d.insert(
        'users',
        {
          'email': email,
          'name': name,
          'role': role,
          'cinema_id': cinema,
          'status': 'active',
          'salt': salt,
          'hash': _hash(pw, salt),
          'sec_question': questions.first,
          'sec_salt': ss,
          'sec_hash': _hash('admin', ss),
          'created_at': DateTime.now().toIso8601String(),
        },
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    }

    await add('super@cinora.app', 'Platform Owner', 'super_admin', null,
        'Super2026!');
    await add('imax.admin@cinora.app', 'IMAX Manager', 'cinema_admin', 'roxy',
        'Admin2026!');
    await add('grand.admin@cinora.app', 'Grand Manager', 'cinema_admin',
        'cinora', 'Admin2026!');
  }

  // ---------------- hashing ----------------

  String _salt() {
    final r = Random.secure();
    return base64UrlEncode(List<int>.generate(16, (_) => r.nextInt(256)));
  }

  String _hash(String value, String salt) {
    var d = sha256.convert(utf8.encode('$salt:$value'));
    final s = utf8.encode(salt);
    for (var i = 0; i < 5000; i++) {
      d = sha256.convert([...d.bytes, ...s]);
    }
    return d.toString();
  }

  String _norm(String a) => a.trim().toLowerCase();

  // ---------------- attempt limiting ----------------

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

  void _applyRow(Map<String, Object?> row) {
    UserSession.name = row['name'] as String;
    UserSession.email = row['email'] as String;
    UserSession.role = (row['role'] as String?) ?? 'customer';
    UserSession.cinemaId = row['cinema_id'] as String?;
  }

  Future<void> _startSession(Map<String, Object?> row, bool remember) async {
    _applyRow(row);
    final p = await SharedPreferences.getInstance();
    if (remember) {
      await p.setString('session_email', UserSession.email);
    } else {
      await p.remove('session_email');
    }
    await UserData.instance.load();
    await AppSettings.instance.load();
  }

  Future<bool> restoreSession() async {
    final p = await SharedPreferences.getInstance();
    final e = p.getString('session_email');
    if (e == null) return false;
    final d = await _database;
    final rows = await d.query('users', where: 'email = ?', whereArgs: [e]);
    if (rows.isEmpty || rows.first['status'] == 'suspended') {
      await p.remove('session_email');
      return false;
    }
    _applyRow(rows.first);
    return true;
  }

  Future<void> logout() async {
    UserSession.name = 'Guest';
    UserSession.email = '';
    UserSession.role = 'customer';
    UserSession.cinemaId = null;
    final p = await SharedPreferences.getInstance();
    await p.remove('session_email');
    await UserData.instance.load();
    await AppSettings.instance.load();
  }

  // ---------------- customer accounts ----------------

  Future<void> register({
    required String name,
    required String email,
    required String password,
    required String city,
    required String question,
    required String answer,
  }) async {
    final e = email.trim().toLowerCase();
    if (name.trim().length < 2) throw AuthException('Enter your full name');
    if (!validEmail(e)) throw AuthException('Enter a valid email');
    final problem = passwordProblem(password);
    if (problem != null) throw AuthException(problem);
    if (_norm(answer).length < 2) {
      throw AuthException('Enter an answer to your security question');
    }
    final d = await _database;
    final exists = await d.query('users',
        columns: ['email'], where: 'email = ?', whereArgs: [e]);
    if (exists.isNotEmpty) {
      throw AuthException('An account with this email already exists.');
    }
    final salt = _salt();
    final secSalt = _salt();
    final row = <String, Object?>{
      'email': e,
      'name': name.trim(),
      'salt': salt,
      'hash': _hash(password, salt),
      'sec_question': question,
      'sec_salt': secSalt,
      'sec_hash': _hash(_norm(answer), secSalt),
      'created_at': DateTime.now().toIso8601String(),
    };
    await d.insert('users', row);
    await _startSession(row, true);
    await AppSettings.instance
        .update(() => AppSettings.instance.city = city.trim());
  }

  Future<void> login(String email, String password,
      {bool remember = true}) async {
    final e = email.trim().toLowerCase();
    _checkLock(e);
    final d = await _database;
    final rows = await d.query('users', where: 'email = ?', whereArgs: [e]);
    if (rows.isEmpty ||
        _hash(password, rows.first['salt'] as String) != rows.first['hash']) {
      _fail(e);
      throw AuthException('Incorrect email or password.');
    }
    if (rows.first['status'] == 'suspended') {
      throw AuthException('This account has been suspended. Please contact support.');
    }
    _fails.remove(e);
    await _startSession(rows.first, remember);
  }

  Future<String?> questionFor(String email) async {
    final d = await _database;
    final rows = await d.query('users',
        columns: ['sec_question'],
        where: 'email = ?',
        whereArgs: [email.trim().toLowerCase()]);
    return rows.isEmpty ? null : rows.first['sec_question'] as String;
  }

  Future<void> resetPassword({
    required String email,
    required String answer,
    required String newPassword,
  }) async {
    final e = email.trim().toLowerCase();
    _checkLock(e);
    final problem = passwordProblem(newPassword);
    if (problem != null) throw AuthException(problem);
    final d = await _database;
    final rows = await d.query('users', where: 'email = ?', whereArgs: [e]);
    if (rows.isEmpty) throw AuthException('No account found with this email.');
    final row = rows.first;
    if (_hash(_norm(answer), row['sec_salt'] as String) != row['sec_hash']) {
      _fail(e);
      throw AuthException('That answer is not correct.');
    }
    final salt = _salt();
    await d.update('users', {'salt': salt, 'hash': _hash(newPassword, salt)},
        where: 'email = ?', whereArgs: [e]);
    _fails.remove(e);
  }

  Future<void> changePassword(String current, String newPassword) async {
    final e = UserSession.email.toLowerCase();
    if (e.isEmpty) throw AuthException('Please sign in again.');
    _checkLock(e);
    final problem = passwordProblem(newPassword);
    if (problem != null) throw AuthException(problem);
    final d = await _database;
    final rows = await d.query('users', where: 'email = ?', whereArgs: [e]);
    if (rows.isEmpty ||
        _hash(current, rows.first['salt'] as String) != rows.first['hash']) {
      _fail(e);
      throw AuthException('Your current password is not correct.');
    }
    final salt = _salt();
    await d.update('users', {'salt': salt, 'hash': _hash(newPassword, salt)},
        where: 'email = ?', whereArgs: [e]);
    _fails.remove(e);
  }

  Future<void> updateName(String name) async {
    final e = UserSession.email.toLowerCase();
    if (e.isEmpty) return;
    final d = await _database;
    await d.update('users', {'name': name.trim()},
        where: 'email = ?', whereArgs: [e]);
    UserSession.name = name.trim();
  }

  Future<void> deleteAccount() async {
    final e = UserSession.email.toLowerCase();
    if (e.isEmpty) return;
    final d = await _database;
    await d.delete('users', where: 'email = ?', whereArgs: [e]);
    final p = await SharedPreferences.getInstance();
    for (final k in p.getKeys().where((k) => k.endsWith('_$e')).toList()) {
      await p.remove(k);
    }
    await logout();
  }

  // ---------------- staff management (super admin) ----------------

  Future<List<AppUser>> allUsers() async {
    final d = await _database;
    final rows = await d.query('users', orderBy: 'created_at DESC');
    return [
      for (final r in rows)
        AppUser(
          r['email'] as String,
          r['name'] as String,
          (r['role'] as String?) ?? 'customer',
          (r['status'] as String?) ?? 'active',
          r['cinema_id'] as String?,
          DateTime.parse(r['created_at'] as String),
        )
    ];
  }

  Future<void> createStaff({
    required String name,
    required String email,
    required String password,
    required String cinemaId,
  }) async {
    final e = email.trim().toLowerCase();
    if (name.trim().length < 2) throw AuthException('Enter a full name');
    if (!validEmail(e)) throw AuthException('Enter a valid email');
    final problem = passwordProblem(password);
    if (problem != null) throw AuthException(problem);
    final d = await _database;
    final exists = await d.query('users',
        columns: ['email'], where: 'email = ?', whereArgs: [e]);
    if (exists.isNotEmpty) {
      throw AuthException('An account with this email already exists.');
    }
    final salt = _salt();
    final ss = _salt();
    await d.insert('users', {
      'email': e,
      'name': name.trim(),
      'role': 'cinema_admin',
      'cinema_id': cinemaId,
      'status': 'active',
      'salt': salt,
      'hash': _hash(password, salt),
      'sec_question': questions.first,
      'sec_salt': ss,
      'sec_hash': _hash(_salt(), ss), // random: reset-by-question disabled
      'created_at': DateTime.now().toIso8601String(),
    });
    await AdminData.instance.log('Created cinema admin', '$e ($cinemaId)');
  }

  Future<void> setStatus(String email, String status) async {
    final d = await _database;
    await d.update('users', {'status': status},
        where: 'email = ?', whereArgs: [email.toLowerCase()]);
    await AdminData.instance
        .log(status == 'suspended' ? 'Suspended account' : 'Reactivated account', email);
  }

  Future<void> adminResetPassword(String email, String newPassword) async {
    final problem = passwordProblem(newPassword);
    if (problem != null) throw AuthException(problem);
    final d = await _database;
    final salt = _salt();
    await d.update('users', {'salt': salt, 'hash': _hash(newPassword, salt)},
        where: 'email = ?', whereArgs: [email.toLowerCase()]);
    await AdminData.instance.log('Reset password', email);
  }
}