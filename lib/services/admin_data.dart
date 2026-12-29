import 'server.dart';

/// Admin tools moved to the web portal. This small class is kept only so the
/// notifications screen can show messages the cinema sent to the customer.
class AdminNotice {
  final String id;
  final bool broadcast;
  final String title;
  final String body;
  final DateTime at;
  AdminNotice(this.id, this.broadcast, this.title, this.body, this.at);
}

class AdminData {
  AdminData._();
  static final AdminData instance = AdminData._();

  Future<void> load() async {}

  Future<List<AdminNotice>> noticesFor(String email) async {
    try {
      if (sb.auth.currentUser == null) return [];
      final r = await sb
          .from('notices')
          .select()
          .order('created_at', ascending: false)
          .limit(30);
      return [
        for (final n in (r as List))
          AdminNotice(
            '${n['id']}',
            n['user_id'] == null,
            '${n['title']}',
            '${n['body']}',
            DateTime.parse('${n['created_at']}').toLocal(),
          )
      ];
    } catch (_) {
      return [];
    }
  }
}
