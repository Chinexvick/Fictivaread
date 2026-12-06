import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../../state/app_state.dart';
import '../auth/auth_repository.dart' show apiBaseUrl;

/// Money is held in US cents everywhere.
String usd(num cents) => '\$${(cents / 100).toStringAsFixed(2)}';
String usdShort(num cents) {
  final d = cents / 100;
  if (d >= 1000000) return '\$${(d / 1000000).toStringAsFixed(1)}M';
  if (d >= 10000) return '\$${(d / 1000).toStringAsFixed(1)}K';
  return '\$${d.toStringAsFixed(d == d.roundToDouble() ? 0 : 2)}';
}

int wordCount(String s) {
  final t = s.trim();
  return t.isEmpty ? 0 : t.split(RegExp(r'\s+')).length;
}

const minWords = 500, maxWords = 2000, chapterCoins = 20, contractMinWords = 10000, maxTags = 12;

const authorGenres = [
  'Romance', 'Billionaire', 'Mafia', 'Werewolf', 'Fantasy', 'Paranormal', 'LGBTQ+', 'CEO Romance', 'Dark Romance', 'Historical Romance', 'Mystery', 'Thriller',
  'Adventure', 'Sci-Fi', 'Horror', 'Revenge', 'Drama', 'Young Adult', 'Contemporary', 'Action', 'Comedy', 'Crime', 'Vampire', 'Supernatural',
  'Mythology', 'African Folklore', 'History', 'Fan Fiction', 'Urban', 'Erotic', 'Other',
];
const ageRatings = [('all', 'All ages', 'Suitable for everyone'), ('13+', '13+', 'Mild themes, teen readers and up'), ('16+', '16+', 'Stronger themes, language or romance'), ('18+', '18+ Mature', 'Adults only: explicit or intense content')];
const contentWarnings = ['Violence', 'Strong language', 'Sexual content', 'Substance use', 'Abuse', 'Self-harm', 'Death', 'Disturbing themes'];
const suggestedTags = ['Enemies to Lovers', 'Slow Burn', 'Second Chance', 'Forced Marriage', 'Fake Dating', 'Alpha Male', 'Strong Heroine', 'Betrayal', 'Secret Identity', 'Billionaire', 'Mate Bond', 'Found Family', 'Love Triangle', 'Revenge', 'Happy Ending', 'Plot Twist'];

/// Author-side API: manuscripts, author details, earnings, payouts and contracts.
class AuthorApi extends ChangeNotifier {
  AuthorApi._();
  static final I = AuthorApi._();

  Map<String, dynamic> d = {};
  bool loaded = false, loading = false;
  String? error;

  List<Map<String, dynamic>> _l(String k) => ((d[k] as List?) ?? const []).map((e) => Map<String, dynamic>.from(e as Map)).toList();
  List<Map<String, dynamic>> get manuscripts => _l('manuscripts');
  List<Map<String, dynamic>> get payouts => _l('payouts');
  List<Map<String, dynamic>> get contracts => _l('contracts');
  List<Map<String, dynamic>> get announcements => _l('announcements');
  List<Map<String, dynamic>> get reviews => _l('reviews');
  List<Map<String, dynamic>> get series => _l('series');
  List<Map<String, dynamic>> get perBook => _l('perBook');
  List<Map<String, dynamic>> get live => _l('live');
  List<Map<String, dynamic>> get events => _l('events');
  List<Map<String, dynamic>> chaptersOf(String ms) => _l('chapters').where((c) => c['ms_id'] == ms).toList();
  Map<String, dynamic>? get kyc => d['kyc'] == null ? null : Map<String, dynamic>.from(d['kyc'] as Map);
  Map<String, dynamic>? get method => d['method'] == null ? null : Map<String, dynamic>.from(d['method'] as Map);
  Map<String, dynamic> get earnings => Map<String, dynamic>.from((d['earnings'] as Map?) ?? const {});
  int e(String k) => ((earnings[k] ?? 0) as num).toInt();
  Map<String, dynamic>? ms(String id) {
    for (final m in manuscripts) {
      if (m['id'] == id) return m;
    }
    return null;
  }

  Future<Map<String, dynamic>?> post(String action, [Map<String, dynamic> body = const {}]) async {
    final t = AppState.I.token;
    if (t == null || apiBaseUrl.isEmpty) {
      error = 'Sign in to continue.';
      return null;
    }
    try {
      final r = await http.post(Uri.parse('$apiBaseUrl/api/author/$action'), headers: {'content-type': 'application/json', 'authorization': 'Bearer $t'}, body: jsonEncode(body)).timeout(const Duration(seconds: 30));
      final j = r.body.isEmpty ? <String, dynamic>{} : jsonDecode(r.body) as Map<String, dynamic>;
      if (r.statusCode >= 400) {
        error = (j['error'] as String?) ?? 'Something went wrong.';
        return null;
      }
      return j;
    } catch (_) {
      error = 'Network problem. Check your connection and try again.';
      return null;
    }
  }

  Future<void> refresh() async {
    if (loading) return;
    loading = true;
    final r = await post('state');
    loading = false;
    if (r != null) {
      d = r;
      loaded = true;
    }
    notifyListeners();
  }

  /// Runs an action, refreshes, returns an error message or null.
  Future<String?> run(String action, Map<String, dynamic> body) async {
    final r = await post(action, body);
    if (r == null) return error ?? 'Something went wrong.';
    await refresh();
    return null;
  }

  /// Saves the draft details and returns the manuscript id (or null).
  Future<String?> saveDraft(Map<String, dynamic> body) async {
    final r = await post('ms-save', body);
    if (r == null) return null;
    await refresh();
    return r['id'] as String?;
  }

  Future<(String, String)?> chapter(String ms, int n) async {
    final r = await post('ms-chapter-get', {'id': ms, 'n': n});
    if (r == null) return null;
    return ((r['title'] ?? '') as String, (r['body'] ?? '') as String);
  }

  void clear() {
    d = {};
    loaded = false;
    notifyListeners();
  }
}
