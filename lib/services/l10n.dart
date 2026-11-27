import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'ku_strings.dart';

class _Rule {
  final RegExp re;
  final String Function(Match) f;
  _Rule(this.re, this.f);
}

class L10n extends ChangeNotifier {
  L10n._();
  static final L10n instance = L10n._();

  String lang = 'en'; // 'en' or 'ckb'
  bool get isKurdish => lang == 'ckb';
  final Map<String, String> _cache = {};

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    lang = p.getString('lang') ?? 'en';
    notifyListeners();
  }

  Future<void> setLang(String l) async {
    lang = l;
    _cache.clear();
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setString('lang', l);
  }

  String tr(String s) {
    if (!isKurdish || s.isEmpty) return s;
    final hit = _cache[s];
    if (hit != null) return hit;
    final out = _translate(s);
    if (_cache.length > 4000) _cache.clear();
    _cache[s] = out;
    return out;
  }

  String _translate(String s) {
    final core = s.trim();
    if (core.isEmpty) return s;
    final start = s.indexOf(core);
    return '${s.substring(0, start)}${_core(core)}${s.substring(start + core.length)}';
  }

  String _core(String s) {
    final exact = kuStrings[s];
    if (exact != null) return _digits(exact);
    for (final r in _rules) {
      final m = r.re.firstMatch(s);
      if (m != null) return _digits(r.f(m));
    }
    if (s.contains(' • ')) return s.split(' • ').map(_core).join(' • ');
    if (s.contains('\n')) return s.split('\n').map(_core).join('\n');
    return _digits(_dateTime(s));
  }

  /// Kurdish-style digits, only for text with no Latin letters.
  String _digits(String s) {
    if (RegExp(r'[A-Za-z]').hasMatch(s)) return s;
    return s.replaceAllMapped(
        RegExp(r'[0-9]'), (m) => '٠١٢٣٤٥٦٧٨٩'[int.parse(m[0]!)]);
  }

  String _dateTime(String s) {
    const mon = 'Jan|Feb|Mar|Apr|May|Jun|Jul|Aug|Sep|Oct|Nov|Dec';
    var t = s;
    t = t.replaceAllMapped(
        RegExp('\\b(Mon|Tue|Wed|Thu|Fri|Sat|Sun), ($mon) (\\d{1,2})\\b'),
        (m) => '${kuWeekdays[m[1]]}، ${kuMonths[m[2]]} ${m[3]}');
    t = t.replaceAllMapped(RegExp('\\b($mon) (\\d{1,2})\\b'),
        (m) => '${kuMonths[m[1]]} ${m[2]}');
    t = t.replaceAllMapped(RegExp(r'(\d{1,2}:\d{2}) (AM|PM)'),
        (m) => '${m[1]} ${m[2] == 'AM' ? 'پ.ن' : 'د.ن'}');
    return t;
  }

  _Rule _r(String pattern, String Function(Match m) f) =>
      _Rule(RegExp(pattern), f);

  late final List<_Rule> _rules = [
    // emoji prefix, e.g. "🎟️ 3 tickets"
    _r(r'^([^\w\s$\u0600-\u06FF]{1,4}) (.+)$',
        (m) => '${m[1]} ${_core(m[2]!)}'),
    _r(r'^(\d+) Seats? Selected$', (m) => '${m[1]} کورسی هەڵبژێردراو'),
    _r(r'^(\d+) tickets?( \+ snacks)?$',
        (m) => '${m[1]} تیکێت${m[2] != null ? ' + خواردن' : ''}'),
    _r(r'^(\d+) items?$', (m) => '${m[1]} کاڵا'),
    _r(r'^Tickets \((\d+) × (.+)\)$', (m) => 'تیکێتەکان (${m[1]} × ${m[2]})'),
    _r(r'^Seats?: (.+)$', (m) => 'کورسییەکان: ${m[1]}'),
    _r(r'^Seats? ([A-Z]\d+.*)$', (m) => 'کورسی ${m[1]}'),
    _r(r'^In (\d+) days$', (m) => 'دوای ${m[1]} ڕۆژ'),
    _r(r'^In (\d+) months$', (m) => 'دوای ${m[1]} مانگ'),
    _r(r'^Results for "(.+)"$', (m) => 'ئەنجامەکانی "${m[1]}"'),
    _r(r'^No movies found for "(.+)"$',
        (m) => 'هیچ فیلمێک نەدۆزرایەوە بۆ "${m[1]}"'),
    _r(r'^(\d+) reviews?$', (m) => '${m[1]} هەڵسەنگاندن'),
    _r(r'^(\d+)h (\d+)m$', (m) => '${m[1]} کاتژمێر ${m[2]} خولەک'),
    _r(r'^Release date: (.+)$', (m) => 'بەرواری دەرچوون: ${_core(m[1]!)}'),
    _r(r'^Minimum rating: (.+)$',
        (m) => 'کەمترین هەڵسەنگاندن: ${_core(m[1]!)}'),
    _r(r'^Pay (\$[\d.]+)$', (m) => 'پارەدان ${m[1]}'),
    _r(r'^SAVE (\$[\d.]+)$', (m) => 'پاشەکەوت ${m[1]}'),
    _r(r'^(\d+) left$', (m) => '${m[1]} ماوە'),
    _r(r'^(\d+) added to watchlist$',
        (m) => '${m[1]} زیادکرا بۆ لیستی بینین'),
    _r(r'^You added (\d+) movies? to your watchlist\.$',
        (m) => 'تۆ ${m[1]} فیلمت زیادکرد بۆ لیستی بینین.'),
    _r(r'^Added (\d+) movies? to your watchlist$',
        (m) => '${m[1]} فیلم زیادکرا بۆ لیستی بینین'),
    _r(r'^Review (.+)$', (m) => 'هەڵسەنگاندنی ${m[1]}'),
    _r(r'^Your show starts (.+)$',
        (m) => 'نمایشەکەت دەستپێدەکات ${_core(m[1]!)}'),
    _r(r'^in (\d+) hours?$', (m) => 'دوای ${m[1]} کاتژمێر'),
    _r(r'^in (\d+) minutes$', (m) => 'دوای ${m[1]} خولەک'),
    _r(r'^(.+) is out today$', (m) => '${m[1]} ئەمڕۆ دەرچووە'),
    _r(r'^(.+) is coming soon$', (m) => '${m[1]} بەم زووانە دێت'),
    _r(r'^Releases in (\d+) days?\. It is on your watchlist\.$',
        (m) => 'دوای ${m[1]} ڕۆژ دەردەچێت. لە لیستی بینینەکەتدایە.'),
    _r(r'^(\d+) more points to reach (\w+)$',
        (m) => '${m[1]} خاڵی تر ماوە بۆ گەیشتن بە ${_core(m[2]!)}'),
    _r(r'^(Gold|Silver|Bronze) member$', (m) => 'ئەندامی ${_core(m[1]!)}'),
    _r(r'^Worth (\$[\d.]+) off your snacks$',
        (m) => 'بەهاکەی ${m[1]} داشکانە لەسەر خواردنەکانت'),
    _r(r'^Popcorn Points \(−(\d+) pts\)$',
        (m) => 'خاڵەکانی پۆپکۆرن (−${m[1]} خاڵ)'),
    _r(r'^You have (\d+) pts$', (m) => '${m[1]} خاڵت هەیە'),
    _r(r'^(\d+) pts = (\$\d+) off snacks$',
        (m) => '${m[1]} خاڵ = ${m[2]} داشکان لەسەر خواردن'),
    _r(r'^Add snacks to use your (\d+) points$',
        (m) => 'خواردن زیاد بکە بۆ بەکارهێنانی ${m[1]} خاڵەکەت'),
    _r(r'^You have (\d+) points \((\d+) needed to redeem\)$',
        (m) => '${m[1]} خاڵت هەیە (${m[2]} پێویستە بۆ بەکارهێنان)'),
    _r(r'^You will earn (\d+) points with this order\.$',
        (m) => 'بەم داواکارییە ${m[1]} خاڵ بەدەست دەهێنیت.'),
    _r(r'^Your (\d+) Wrapped$', (m) => 'کورتەی ساڵی ${m[1]}'),
    _r(r'^Hey (.+),\nyour year in\ncinema$',
        (m) => 'سڵاو ${m[1]}،\nساڵەکەت لە\nسینەمادا'),
    _r(r'^across (\d+) bookings?\. That is about (\d+) hours on the big screen\. 🍿$',
        (m) => 'لە ${m[1]} حیجزدا. نزیکەی ${m[2]} کاتژمێر لەسەر شاشەی گەورە. 🍿'),
    _r(r'^(\d+)% of your movie picks\. Nobody does it like you\.$',
        (m) => '%${m[1]}ی هەڵبژاردەکانی فیلمەکانت. کەس وەک تۆ ناکات.'),
    _r(r'^(\$[\d.]+) of it on snacks \((\d+) items?\)\. 🍿$',
        (m) => '${m[1]} لەمە لەسەر خواردن (${m[2]} کاڵا). 🍿'),
    _r(r'^And you earned (\d+) Popcorn Points along the way\.$',
        (m) => 'لە ڕێگادا ${m[1]} خاڵی پۆپکۆرنت بەدەست هێنا.'),
    _r(r'^(Midnight|Matinee|Prime-Time)\nwatcher$',
        (m) => '${_core(m[1]!)}\nبینەر'),
    _r(r'^(\d+) visits?$', (m) => '${m[1]} جار سەردان'),
    _r(r'^([\d.]+) average$', (m) => 'تێکڕا ${m[1]}'),
    _r(r'^The (Midnight|Matinee|Prime-Time) (.+)$',
        (m) => '${_core(m[2]!)} · ${_core(m[1]!)}'),
    _r(r'^([\d.]+) \((\w+) reviews\)$', (m) => '${m[1]} (${m[2]} هەڵسەنگاندن)'),
    _r(r'^([\d.]+) km$', (m) => '${m[1]} کم'),
    _r(r'^Hall (\w+)$', (m) => 'هۆڵی ${m[1]}'),
    _r(r'^Movies for (.+) today$', (m) => 'فیلم بۆ ${_core(m[1]!)} ئەمڕۆ'),
    _r(r'^We could not find "(.+)"\.$',
        (m) => 'نەمانتوانی "${m[1]}" بدۆزینەوە.'),
    _r(r'^Tickets are saved to (.+)\.$',
        (m) => 'تیکێتەکان پاشەکەوت دەکرێن بۆ ${m[1]}.'),
    _r(r'^Enter the name for each of your (\d+) tickets\.$',
        (m) => 'ناوی هەر یەک لە ${m[1]} تیکێتەکەت بنووسە.'),
    _r(r'^No (\d+) seats together are free in this hall$',
        (m) => 'هیچ ${m[1]} کورسییەکی تەنیشت یەک بەتاڵ نییە لەم هۆڵەدا'),
    _r(r'^(\d+) min ago$', (m) => '${m[1]} خولەک لەمەوبەر'),
    _r(r'^(\d+) h ago$', (m) => '${m[1]} کاتژمێر لەمەوبەر'),
    _r(r'^(\d+) d ago$', (m) => '${m[1]} ڕۆژ لەمەوبەر'),
    _r(r'^Pay (\$[\d.]+) for (.+) at least 20 minutes before the show\.$',
        (m) => 'لانیکەم ٢٠ خولەک پێش نمایشی ${m[2]}، ${m[1]} بدە.'),
    _r(r'^(Visa|Mastercard) •••• (\d+)$',
        (m) => '${_core(m[1]!)} •••• ${m[2]}'),
    _r(r'^Version (.+)$', (m) => 'وەشان ${m[1]}'),
    // games
    _r(r'^Round (\d+)/(\d+)$', (m) => 'خولی ${m[1]}/${m[2]}'),
    _r(r'^Duel (\d+) of (\d+)$', (m) => 'بەرەنگاری ${m[1]} لە ${m[2]}'),
    _r(r'^Correct! \+(\d+)$', (m) => 'ڕاستە! +${m[1]}'),
    _r(r'^It was (.+)$', (m) => 'ئەوە ${m[1]} بوو'),
    _r(r'^It is (.+)$', (m) => 'ئەوە ${m[1]}ە'),
    _r(r'^x(\d+) combo$', (m) => 'کۆمبۆ ×${m[1]}'),
    _r(r'^Correct answers: (\d+)/(\d+)$',
        (m) => 'وەڵامی ڕاست: ${m[1]}/${m[2]}'),
    _r(r'^Best: (\d+)$', (m) => 'باشترین: ${m[1]}'),
    _r(r'^Daily streak: (\d+) days?$',
        (m) => 'زنجیرەی ڕۆژانە: ${m[1]} ڕۆژ'),
            _r(r'^COMING SOON · (.+)$', (m) => 'بەزوویی · ${_core(m[1]!)}'),
    _r(r'^COMING (.+)$', (m) => 'دێت ${_core(m[1]!)}'),
    _r(r'^Tickets open on (.+)$', (m) => 'تیکێت دەکرێنەوە لە ${_core(m[1]!)}'),
    _r(r'^Showtimes start on (.+)$', (m) => 'نمایشەکان دەستپێدەکەن لە ${_core(m[1]!)}'),
    _r(r'^Out (.+)$', (m) => 'دەردەچێت ${_core(m[1]!)}'),
        _r(r'^Too many attempts. Try again in (\d+) seconds.$',
        (m) => 'هەوڵی زۆر. دوای ${m[1]} چرکە دووبارە هەوڵبدەرەوە.'),
  ];
}