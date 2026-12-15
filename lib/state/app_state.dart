import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../features/growth/offline.dart';
import '../core/token_store.dart';
import '../core/narrator.dart' show NarrationVoice;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import '../features/auth/auth_repository.dart' show apiBaseUrl;
import '../features/author/author_api.dart' show AuthorApi;
import '../data/models.dart';

class MonoRequest {
  MonoRequest(this.book, this.to, this.effective);
  final Book book;
  final Monetisation to;
  final DateTime effective;
}

/// App state. Signed-in users are fully server-backed; guests browse the live catalogue.
class AppState extends ChangeNotifier {
  AppState._();
  static final AppState I = AppState._();
  static bool get online => apiBaseUrl.isNotEmpty;

  String? token;
  String meId = '';
  /// Server-driven settings: prices, banners, tasks, social links, guidelines. Changes reach the app without an update.
  Map<String, dynamic> cfg = {};
  DateTime? shortUntil;
  bool adultOk = false;
  bool guidelinesOk = true, authorGuidelinesOk = true;
  /// True once this phone has shown the community guidelines and the person agreed (works before sign-up).
  bool guidelinesLocal = !online;
  bool get isAuthor => books.any((b) => b.authorId == 'me') || authorRole;
  bool authorRole = false;
  Future<Map<String, dynamic>?> api(String action, [Map<String, dynamic> body = const {}]) => _post(action, body);
  Future<void> loadConfig() async {
    final d = await _post('config', const {}, true);
    if (d != null) {
      cfg = d;
      _store.write(key: 'fr_cfg', value: jsonEncode(d)).catchError((_) {});
      notifyListeners();
    } else if (cfg.isEmpty) {
      // Use the last settings saved on this phone so prices, banners and links still show.
      try {
        final c = await _store.read(key: 'fr_cfg');
        if (c != null) {
          cfg = jsonDecode(c) as Map<String, dynamic>;
          notifyListeners();
        }
      } catch (_) {}
    }
  }

  static const _store = FlutterSecureStorage();
  String email = '';
  String name = 'Reader';
  String bio = '';
  String? avatar;
  bool guest = true;
  int coins = 60;
  String memberId = '';
  String fullName = '';
  String country = '';
  String region = '';
  List<String> favGenres = [];
  bool onboarded = !online;
  bool hasPassword = false;
  int streak = 0;
  int bestStreak = 0;
  bool checkedIn = false;
  int bonus = 0;
  int gems = 0;
  bool vip = false;
  DateTime? vipUntil;
  int chaptersRead = 0;
  String language = 'English';
  bool introSeen = !online;
  bool listMode = false;
  final waits = <String, DateTime>{};
  final daily = <String, int>{};
  final viewedAt = <String, DateTime>{};
  final myReviews = <(String bookId, int rating, String body)>[];

  /// Coins a reader can spend right now (bonus is used first).
  int get spendable => coins + bonus;

  // reader preferences
  double fontSize = 17;
  int readerTheme = 0;

  final books = <Book>[];
  final library = <String>{};
  final unlocked = <String, Set<int>>{};
  final tierUntil = <String, DateTime>{};
  final following = <String>{};
  final progress = <String, int>{};
  final requests = <MonoRequest>[];
  final people = <String, Person>{};
  final followers = <String, int>{};
  final tx = <WalletTx>[];
  final myComments = <(String postId, String body)>[];
  Map<String, int> earn = const {};

  final posts = <Post>[];

  final notifications = <AppNotification>[
    AppNotification('Welcome to Fictiva Read. Sign in to collect 60 free ZUBA.', Icons.card_giftcard_rounded),
  ];

  // ---------- server ----------
  Future<void> init() async {
    try {
      fontSize = double.tryParse(await _store.read(key: 'fr_font') ?? '') ?? 17;
      readerTheme = int.tryParse(await _store.read(key: 'fr_theme') ?? '') ?? 0;
      language = await _store.read(key: 'fr_lang') ?? 'English';
      listMode = await _store.read(key: 'fr_list') == '1';
      introSeen = await _store.read(key: 'fr_intro') == '1' || !online;
      guidelinesLocal = await _store.read(key: 'fr_guide') == '1' || !online;
      final g = await _store.read(key: 'fr_genres');
      if (g != null && g.isNotEmpty) favGenres = g.split('|');
    } catch (_) {}
    if (!online) return;
    try {
      token = await TokenStore.read();
    } catch (_) {}
    if (token != null) guest = false;
    await refresh();
  }

  void saveReaderPrefs() {
    _store.write(key: 'fr_font', value: '$fontSize').catchError((_) {});
    _store.write(key: 'fr_theme', value: '$readerTheme').catchError((_) {});
  }

  /// First-launch taste choice for visitors; drives the Made For You shelf.
  void finishIntro(List<String> genres) {
    introSeen = true;
    if (genres.isNotEmpty && favGenres.isEmpty) favGenres = genres;
    _store.write(key: 'fr_intro', value: '1').catchError((_) {});
    _store.write(key: 'fr_genres', value: favGenres.join('|')).catchError((_) {});
    notifyListeners();
  }

  void setLanguage(String l) {
    language = l;
    _store.write(key: 'fr_lang', value: l).catchError((_) {});
    notifyListeners();
  }

  void toggleListMode() {
    listMode = !listMode;
    _store.write(key: 'fr_list', value: listMode ? '1' : '0').catchError((_) {});
    notifyListeners();
  }

  String? lastError;
  int lastStatus = 0;

  /// POST to the API. Returns null on failure and stores a readable message in [lastError].
  Future<Map<String, dynamic>?> _post(String action, [Map<String, dynamic> body = const {}, bool public = false]) async {
    if (!online || (token == null && !public)) return null;
    try {
      // The host sometimes answers with an HTML security page instead of data; try again a few times before giving up.
      var r = await http
          .post(Uri.parse('$apiBaseUrl/api/v1/$action'), headers: {'content-type': 'application/json', if (token != null) 'authorization': 'Bearer $token'}, body: jsonEncode(body))
          .timeout(const Duration(seconds: 25));
      for (var i = 0; i < 4 && r.body.trimLeft().startsWith('<'); i++) {
        await Future.delayed(Duration(milliseconds: 500 + 400 * i));
        r = await http
            .post(Uri.parse('$apiBaseUrl/api/v1/$action'), headers: {'content-type': 'application/json', if (token != null) 'authorization': 'Bearer $token'}, body: jsonEncode(body))
            .timeout(const Duration(seconds: 25));
      }
      if (r.statusCode == 401 && token != null) {
        token = null;
        guest = true;
        await TokenStore.clear();
        notifyListeners();
        lastError = 'Please sign in again.';
        return null;
      }
      lastStatus = r.statusCode;
      final d = r.body.isEmpty ? <String, dynamic>{} : jsonDecode(r.body) as Map<String, dynamic>;
      if (r.statusCode >= 400) {
        lastError = (d['error'] as String?) ?? 'Something went wrong.';
        return null;
      }
      return d;
    } catch (e) {
      debugPrint('API $action failed: $e');
      lastError = 'Network problem. Check your connection and try again.';
      return null;
    }
  }

  void _call(String action, [Map<String, dynamic> body = const {}, bool reload = false]) {
    if (token == null) return;
    _post(action, body).then((r) {
      if (r == null || reload) refresh();
    });
  }

  static Color _hex(String s) => Color(int.parse('FF$s', radix: 16));

  void _shared(Map<String, dynamic> d, Set liked) {
    List rows(String k) => (d[k] as List?) ?? const [];
    final old = {for (final b in books) b.id: b.chapterTitles};
    books
      ..clear()
      ..addAll(rows('books').map((r) => Book(
            id: r['id'],
            title: r['title'],
            author: r['author'],
            authorId: r['author_id'] != null && r['author_id'] == meId ? 'me' : 'x',
            genre: r['genre'],
            blurb: r['blurb'],
            colors: [for (final c in r['colors']) _hex(c)],
            chapters: (r['chapters'] as num).toInt(),
            reads: (r['reads'] as num).toInt(),
            rating: double.parse('${r['rating']}'),
            mono: Monetisation.values.firstWhere((m) => m.name == r['mono']),
            freeChapters: (r['free_chapters'] as num).toInt(),
            coinPrice: (r['coin_price'] as num).toInt(),
            tierNaira: (r['tier_naira'] as num).toInt(),
            status: r['status'],
            tags: [for (final x in r['tags']) '$x'],
            cover: r['cover_asset'],
            isShort: r['is_short'] == true,
            exclusive: r['exclusive'] == true || ((r['slots'] as List? ?? const []).contains('exclusive')),
            fanfiction: r['fanfiction'] == true,
            featured: r['featured'] == true,
            editorsPick: r['editors_pick'] == true,
            slots: [for (final x in (r['slots'] as List? ?? const [])) '$x'],
            saves: ((r['saves'] as num?) ?? 0).toInt(),
            ageRating: '${r['age_rating'] ?? '16+'}',
            warnings: [for (final x in (r['warnings'] as List? ?? const [])) '$x'],
            votes: ((r['votes'] as num?) ?? 0).toInt(),
            voters: ((r['voters'] as num?) ?? 0).toInt(),
            created: DateTime.tryParse('${r['created_at']}'),
            updated: DateTime.tryParse('${r['updated_at']}'),
          )..chapterTitles.addAll(old[r['id']] ?? const {})));
    final comm = <String, List<String>>{};
    myComments.clear();
    for (final c in rows('comments')) {
      comm.putIfAbsent(c['post_id'], () => []).add('${c['author']}: ${c['body']}');
      if (c['mine'] == true) myComments.add(('${c['post_id']}', '${c['body']}'));
    }
    final votes = rows('votes');
    posts
      ..clear()
      ..addAll(rows('posts').map((r) {
        Poll? poll;
        if (r['poll_options'] != null) {
          poll = Poll([for (final o in r['poll_options']) '$o']);
          final base = r['base_votes'] as List?;
          for (var i = 0; i < poll.options.length; i++) {
            poll.votes[i] = base == null || i >= base.length ? 0 : (base[i] as num).toInt();
          }
          for (final v in votes.where((v) => v['post_id'] == r['id'])) {
            final o = (v['option'] as num).toInt();
            if (o < 0 || o >= poll.options.length) continue;
            poll.votes[o] += (v['n'] as num).toInt();
            if (v['mine'] == true) poll.mine = o;
          }
        }
        return Post(
          id: r['id'],
          author: r['author'],
          body: r['body'],
          pinned: r['pinned'] == true,
          likes: (r['likes'] as num).toInt(),
          poll: poll,
          cover: r['cover'] == null ? null : [for (final c in r['cover']) _hex(c)],
          at: DateTime.parse(r['created_at']),
          comments: comm[r['id']],
        )
          ..liked = liked.contains(r['id'])
          ..mine = r['author_id'] != null && r['author_id'] == meId;
      }));
    people
      ..clear()
      ..addEntries(rows('people').map((r) => MapEntry(r['name'] as String, Person(avatar: r['avatar'], bio: r['bio']))));
    followers
      ..clear()
      ..addEntries(rows('followers').map((r) => MapEntry(r['author'] as String, (r['n'] as num).toInt())));
  }

  Future<void> refresh() async {
    if (!online) return;
    loadConfig();
    if (token == null) {
      final d = await _post('catalog', const {}, true);
      if (d != null) {
        _shared(d, const {});
        notifyListeners();
      }
      return;
    }
    final d = await _post('bootstrap');
    if (d == null) {
      if (token == null) {
        await refresh();
      } else if (books.isEmpty) {
        final c = await _post('catalog', const {}, true);
        if (c != null) {
          _shared(c, const {});
          notifyListeners();
        }
      }
      return;
    }
    final me = d['me'] as Map<String, dynamic>;
    meId = me['id'] as String;
    name = me['name'] as String;
    email = me['email'] as String;
    bio = (me['bio'] as String?) ?? '';
    avatar = me['avatar'] as String?;
    coins = (me['coins'] as num).toInt();
    memberId = (me['member_id'] as String?) ?? '';
    fullName = (me['full_name'] as String?) ?? '';
    country = (me['country'] as String?) ?? '';
    region = (me['state'] as String?) ?? '';
    final mine = [for (final g in (me['genres'] as List?) ?? const []) '$g'];
    if (mine.isNotEmpty) favGenres = mine;
    onboarded = me['onboarded'] == true;
    hasPassword = me['has_password'] == true;
    checkedIn = me['checked_in'] == true;
    streak = me['streak_alive'] == true ? ((me['streak'] as num?) ?? 0).toInt() : 0;
    bestStreak = ((me['best_streak'] as num?) ?? 0).toInt();
    bonus = ((me['bonus'] as num?) ?? 0).toInt();
    gems = ((me['gems'] as num?) ?? 0).toInt();
    vip = me['vip'] == true;
    vipUntil = DateTime.tryParse('${me['vip_until']}')?.toLocal();
    shortUntil = DateTime.tryParse('${me['short_until']}')?.toLocal();
    adultOk = me['adult_ok'] == true;
    guidelinesOk = me['guidelines_ok'] != false;
    if (!guidelinesOk && guidelinesLocal) {
      guidelinesOk = true;
      _post('accept-guidelines', {'kind': 'reader'});
    }
    authorGuidelinesOk = me['author_guidelines_ok'] != false;
    authorRole = me['role'] == 'author';
    chaptersRead = ((me['chapters_read'] as num?) ?? 0).toInt();
    List rows(String k) => (d[k] as List?) ?? const [];
    _shared(d, rows('likes').map((r) => r['post_id']).toSet());
    library
      ..clear()
      ..addAll(rows('library').map((r) => r['book_id'] as String));
    progress
      ..clear()
      ..addEntries(rows('progress').map((r) => MapEntry(r['book_id'] as String, (r['chapter'] as num).toInt())));
    viewedAt
      ..clear()
      ..addEntries(rows('progress').map((r) => MapEntry(r['book_id'] as String, DateTime.tryParse('${r['updated_at']}')?.toLocal() ?? DateTime.now())));
    waits
      ..clear()
      ..addEntries(rows('waits').map((r) => MapEntry(r['book_id'] as String, DateTime.parse('${r['at']}').toLocal())));
    daily
      ..clear()
      ..addEntries(rows('daily').map((r) => MapEntry(r['key'] as String, (r['n'] as num).toInt())));
    myReviews
      ..clear()
      ..addAll(rows('my_reviews').map((r) => ('${r['book_id']}', (r['rating'] as num).toInt(), '${r['body'] ?? ''}')));
    unlocked.clear();
    for (final r in rows('unlocks')) {
      unlocked.putIfAbsent(r['book_id'], () => {}).add((r['chapter'] as num).toInt());
    }
    tierUntil
      ..clear()
      ..addEntries(rows('subs').map((r) => MapEntry(r['book_id'] as String, DateTime.parse(r['until']).toLocal())));
    following
      ..clear()
      ..addAll(rows('follows').map((r) => r['author'] as String));
    const icons = {'like': Icons.favorite_rounded, 'comment': Icons.chat_bubble_rounded, 'premium': Icons.workspace_premium_rounded, 'coins': Icons.toll_rounded, 'schedule': Icons.schedule_rounded, 'rocket': Icons.rocket_launch_rounded};
    notifications
      ..clear()
      ..addAll(rows('notifs').map((r) => AppNotification(r['text'], icons[r['icon']] ?? Icons.notifications_rounded, at: DateTime.parse(r['created_at']).toLocal(), kind: r['kind'] as String?, ref: r['ref'] as String?)..read = r['read'] == true));
    requests.clear();
    for (final r in rows('requests')) {
      final b = books.where((b) => b.id == r['book_id']);
      if (b.isNotEmpty) requests.add(MonoRequest(b.first, Monetisation.values.firstWhere((m) => m.name == r['to_mono']), DateTime.parse(r['effective']).toLocal()));
    }
    tx
      ..clear()
      ..addAll(rows('tx').map((r) => WalletTx(r['kind'], (r['amount'] as num).toInt(), r['note'], DateTime.parse(r['created_at']).toLocal())));
    earn = {for (final e in ((d['earn'] as Map?) ?? const {}).entries) '${e.key}': (e.value as num).toInt()};
    notifyListeners();
  }

  void syncRead() => _call('read-notifs');
  int get unread => notifications.where((n) => !n.read).length;

  void _n(String t, IconData i) {
    if (token == null) notifications.insert(0, AppNotification(t, i));
    notifyListeners();
  }

  Future<void> signIn(String e) async {
    email = e;
    guest = false;
    name = e.split('@').first;
    notifyListeners();
    try {
      token = await TokenStore.read();
    } catch (_) {}
    await refresh();
  }

  void _resetLocal() {
    token = null;
    meId = '';
    guest = true;
    name = 'Reader';
    email = '';
    bio = '';
    avatar = null;
    coins = 60;
    memberId = '';
    fullName = '';
    country = '';
    region = '';
    onboarded = !online;
    streak = 0;
    checkedIn = false;
    bonus = 0;
    gems = 0;
    vip = false;
    vipUntil = null;
    chaptersRead = 0;
    waits.clear();
    daily.clear();
    viewedAt.clear();
    myReviews.clear();
    library.clear();
    progress.clear();
    unlocked.clear();
    tierUntil.clear();
    following.clear();
    requests.clear();
    tx.clear();
    earn = const {};
    AuthorApi.I.clear();
    notifications.clear();
  }

  void signOut() {
    TokenStore.clear();
    _resetLocal();
    notifyListeners();
    refresh();
  }

  Future<bool> deleteAccount() async {
    if (token != null && await _post('delete-account') == null) return false;
    signOut();
    return true;
  }

  // ---------- people ----------
  String? avatarOf(String n) => n == name && !guest ? avatar ?? people[n]?.avatar : people[n]?.avatar;
  String bioOf(String n) => (n == name && !guest ? bio : people[n]?.bio) ?? '';
  int followersOf(String n) => followers[n] ?? 0;
  static String assetUrl(String id) => '$apiBaseUrl/api/asset?id=$id';

  Future<String?> upload(Uint8List bytes, {String mime = 'image/jpeg'}) async {
    final r = await _post('upload', {'data': base64Encode(bytes), 'mime': mime});
    return r?['id'] as String?;
  }

  /// Returns an error message, or null on success.
  Future<String?> updateProfile({String? newName, String? newBio, String? newAvatar, String? newFullName, String? newCountry, String? newRegion, List<String>? genres, bool done = false}) async {
    if (token == null) {
      if (newFullName != null) fullName = newFullName;
      if (newCountry != null) country = newCountry;
      if (newRegion != null) region = newRegion;
      if (genres != null) favGenres = genres;
      if (done) onboarded = true;
      if (newName != null && newName.isNotEmpty) name = newName;
      if (newBio != null) bio = newBio;
      if (newAvatar != null) avatar = newAvatar;
      notifyListeners();
      return null;
    }
    final r = await _post('profile', {if (newName != null) 'name': newName, if (newBio != null) 'bio': newBio, if (newAvatar != null) 'avatar': newAvatar, if (newFullName != null) 'fullName': newFullName, if (newCountry != null) 'country': newCountry, if (newRegion != null) 'state': newRegion, if (genres != null) 'genres': genres, if (done) 'onboarded': true});
    if (r == null) return lastError;
    await refresh();
    return null;
  }

  // ---------- reading ----------
  List<Book> get mine => books.where((b) => b.authorId == 'me').toList();
  bool inLibrary(Book b) => library.contains(b.id);
  void toggleLibrary(Book b) {
    if (!inLibrary(b)) daily['save'] = (daily['save'] ?? 0) + 1;
    inLibrary(b) ? library.remove(b.id) : library.add(b.id);
    _call('library', {'bookId': b.id});
    notifyListeners();
  }

  bool tierActive(Book b) => (tierUntil[b.id]?.isAfter(DateTime.now())) ?? false;

  /// Chapter access rule: free chapters, free books, bought chapters, active tier, own stories.
  bool canRead(Book b, int ch) {
    if (b.authorId == 'me' || b.mono == Monetisation.free || ch <= b.freeChapters) return true;
    if (b.mono == Monetisation.coins) return unlocked[b.id]?.contains(ch) ?? false;
    return tierActive(b);
  }

  final _chapterCache = <String, (String, String)>{};

  /// Chapter text from the server; falls back to bundled sample text when none is stored yet.
  Future<(String title, String body)> chapter(Book b, int ch) async {
    final k = '${b.id}:$ch';
    if (_chapterCache[k] != null) return _chapterCache[k]!;
    final r = await _post('read', {'bookId': b.id, 'chapter': ch, 'adv': 1}, true);
    if (r == null && lastStatus == 402 && token != null) throw StateError('ad-gate');
    if (r != null && r['reactions'] is List) {
      final m = reactions[k] = {};
      myReaction.remove(k);
      for (final x in r['reactions'] as List) {
        m['${x['emoji']}'] = (x['n'] as num).toInt();
        if (x['mine'] == true) myReaction[k] = '${x['emoji']}';
      }
    }
    if (r != null && r['body'] != null) {
      final v = ((r['title'] as String?) ?? '', r['body'] as String);
      if (v.$1.isNotEmpty) b.chapterTitles[ch] = v.$1;
      return _chapterCache[k] = v;
    }
    final off = await OfflineStore.chapter(b.id, ch);
    if (off != null) {
      if (off.$1.isNotEmpty) b.chapterTitles[ch] = off.$1;
      return off;
    }
    return (b.chapterTitles[ch] ?? '', 'This chapter could not be loaded. Check your connection and open it again.');
  }

  /// Video-ad gate for free chapters. Null when the chapter is open, otherwise {need, have, minSeconds}.
  Future<Map<String, dynamic>?> adStatus(Book b, int ch) async {
    if (token == null || vip || b.authorId == 'me') return null;
    final r = await _post('ad-status', {'bookId': b.id, 'chapter': ch});
    if (r == null || r['gated'] != true) return null;
    return r;
  }

  // ---- audio mode ----
  int voice = 2;
  bool narratorReady = false;
  void setVoice(int v) {
    voice = v;
    _store.write(key: 'fr_voice', value: '$v').catchError((_) {});
  }

  Future<List<NarrationVoice>> ttsVoices() async {
    try {
      voice = int.tryParse(await _store.read(key: 'fr_voice') ?? '') ?? voice;
    } catch (_) {}
    final r = await _post('tts-voices');
    narratorReady = r?['ready'] == true;
    final l = (r?['voices'] as List?) ?? const [];
    if (l.isEmpty) {
      return const [NarrationVoice(1, 'Female voice', 'Female · phone voice'), NarrationVoice(2, 'Male voice', 'Male · phone voice')];
    }
    return [for (final v in l) NarrationVoice((v['i'] as num).toInt(), '${v['name']}', '${v['tag']}')];
  }

  Future<Map<String, dynamic>?> ttsPart(dynamic b, int ch, int voice, int part) => _post('tts', {'bookId': b.id, 'chapter': ch, 'voice': voice, 'part': part, 'adv': 1});

  Future<Map<String, dynamic>?> adStart(Book b, int ch) => _post('ad-start', {'bookId': b.id, 'chapter': ch});
  Future<Map<String, dynamic>?> adDone(String tokenId) => _post('ad-done', {'token': tokenId});

  Future<List<Review>> bookInfo(Book b) async {
    final r = await _post('book', {'bookId': b.id}, true);
    if (r == null) return localReviews[b.id] ?? [];
    for (final c in r['chapters'] as List) {
      if ('${c['title']}'.isNotEmpty) b.chapterTitles[(c['n'] as num).toInt()] = c['title'];
    }
    notifyListeners();
    return [for (final v in r['reviews'] as List) Review(v['author'], (v['rating'] as num).toInt(), v['body'] ?? '', mine: v['mine'] == true, reply: v['reply'] as String?)];
  }

  final localReviews = <String, List<Review>>{};
  Future<String?> review(Book b, int rating, String body) async {
    if (token == null) {
      (localReviews[b.id] ??= []).insert(0, Review(name, rating, body, mine: true));
      notifyListeners();
      return null;
    }
    final r = await _post('review', {'bookId': b.id, 'rating': rating, 'body': body});
    if (r == null) return lastError;
    b.rating = double.parse('${r['rating']}');
    notifyListeners();
    return null;
  }

  bool unlockChapter(Book b, int ch) {
    if (spendable < b.coinPrice) return false;
    final fromBonus = bonus < b.coinPrice ? bonus : b.coinPrice;
    bonus -= fromBonus;
    coins -= b.coinPrice - fromBonus;
    unlocked.putIfAbsent(b.id, () => {}).add(ch);
    _call('unlock', {'bookId': b.id, 'chapter': ch}, true);
    notifyListeners();
    return true;
  }

  /// Starts a checkout. Returns the checkout address and reference, or null with [lastError] set.
  Future<({String url, String ref})?> startPayment(Map<String, dynamic> body) async {
    final r = await _post('pay-start', body);
    if (r == null) return null;
    return (url: '${r['url']}', ref: '${r['ref']}');
  }

  Future<String> payStatus(String ref) async => (await _post('pay-status', {'ref': ref}))?['status'] as String? ?? 'unknown';

  void setProgress(Book b, int ch) {
    if (progress[b.id] == ch && library.contains(b.id)) return;
    progress[b.id] = ch;
    viewedAt[b.id] = DateTime.now();
    chaptersRead++;
    daily['read'] = (daily['read'] ?? 0) + 1;
    library.add(b.id);
    _call('progress', {'bookId': b.id, 'chapter': ch});
    notifyListeners();
  }

  // ---------- fun ----------
  /// Daily check-in. Returns the coins earned (0 when already claimed today), or null on failure.
  Future<int?> checkIn() async {
    if (checkedIn) return 0;
    if (token == null) {
      checkedIn = true;
      streak += 1;
      final reward = (2 + streak).clamp(3, 10);
      bonus += reward;
      notifyListeners();
      return reward;
    }
    final r = await _post('checkin');
    if (r == null) return null;
    checkedIn = true;
    streak = (r['streak'] as num).toInt();
    if (streak > bestStreak) bestStreak = streak;
    bonus = (r['bonus'] as num).toInt();
    notifyListeners();
    refresh();
    return (r['reward'] as num).toInt();
  }

  /// Reactions per chapter: key 'bookId:ch' -> emoji -> count, plus the reader's own pick.
  final reactions = <String, Map<String, int>>{};
  final myReaction = <String, String>{};
  void react(Book b, int ch, String emoji) {
    final k = '${b.id}:$ch';
    final m = reactions.putIfAbsent(k, () => {});
    final had = myReaction[k];
    if (had != null) m[had] = ((m[had] ?? 1) - 1).clamp(0, 1 << 30);
    if (had == emoji) {
      myReaction.remove(k);
    } else {
      myReaction[k] = emoji;
      m[emoji] = (m[emoji] ?? 0) + 1;
    }
    _call('react', {'bookId': b.id, 'chapter': ch, 'emoji': emoji});
    notifyListeners();
  }

  // Daily tasks: id -> (title, activity key, times needed, bonus coins, gems).
  static const tasks = <String, (String, String, int, int, int)>{
    'read3': ('Read 3 chapters', 'read', 3, 5, 0),
    'read10': ('Read 10 chapters', 'read', 10, 0, 1),
    'save': ('Add a story to your library', 'save', 1, 2, 0),
    'follow': ('Follow an author', 'follow', 1, 2, 0),
    'talk': ('Comment in the Community', 'talk', 1, 3, 0),
  };
  bool taskDone(String id) => (daily[tasks[id]!.$2] ?? 0) >= tasks[id]!.$3;
  bool taskClaimed(String id) => (daily['claim:$id'] ?? 0) > 0;

  Future<String?> claimTask(String id) async {
    final t = tasks[id]!;
    if (token != null) {
      final r = await _post('task', {'task': id});
      if (r == null) return lastError;
    }
    bonus += t.$4;
    gems += t.$5;
    daily['claim:$id'] = 1;
    notifyListeners();
    return null;
  }

  Future<String?> exchangeGems(int n) async {
    if (gems < n) return 'Not enough gems.';
    if (token != null) {
      final r = await _post('exchange', {'gems': n});
      if (r == null) return lastError;
    }
    gems -= n;
    bonus += n * 10;
    notifyListeners();
    return null;
  }

  Future<String?> claimVipDaily() async {
    if (token != null) {
      final r = await _post('vip-daily');
      if (r == null) return lastError;
    }
    bonus += 30;
    daily['claim:vip'] = 1;
    notifyListeners();
    return null;
  }

  /// When the next free chapter of [b] can be claimed; null means now.
  DateTime? waitReadyAt(Book b) {
    final at = waits[b.id];
    if (at == null) return null;
    final ready = at.add(const Duration(hours: 23));
    return ready.isAfter(DateTime.now()) ? ready : null;
  }

  int? nextLocked(Book b) {
    if (b.mono != Monetisation.coins) return null;
    for (var c = b.freeChapters + 1; c <= b.chapters; c++) {
      if (!(unlocked[b.id]?.contains(c) ?? false)) return c;
    }
    return null;
  }

  /// Wait For Free: one locked chapter per coin story every 23 hours.
  Future<String?> waitFree(Book b) async {
    final ch = nextLocked(b);
    if (ch == null) return 'Nothing left to unlock here.';
    if (waitReadyAt(b) != null) return 'Your next free chapter is not ready yet.';
    if (token != null) {
      final r = await _post('wait-free', {'bookId': b.id});
      if (r == null) return lastError;
    }
    unlocked.putIfAbsent(b.id, () => {}).add(ch);
    waits[b.id] = DateTime.now();
    notifyListeners();
    return null;
  }

  bool tip(Book b, int amount) {
    if (coins < amount) return false;
    coins -= amount;
    _call('tip', {'bookId': b.id, 'amount': amount}, true);
    notifyListeners();
    return true;
  }

  /// Badges earned so far: (emoji-free icon, title, how, earned).
  List<(IconData, String, String, bool)> get badges => [
        (Icons.auto_stories_rounded, 'First Page', 'Start your first story', progress.isNotEmpty),
        (Icons.local_fire_department_rounded, 'On Fire', 'Reach a 3-day streak', bestStreak >= 3 || streak >= 3),
        (Icons.bolt_rounded, 'Unstoppable', 'Reach a 7-day streak', bestStreak >= 7 || streak >= 7),
        (Icons.collections_bookmark_rounded, 'Collector', 'Save 5 stories', library.length >= 5),
        (Icons.favorite_rounded, 'Superfan', 'Follow 3 authors', following.length >= 3),
        (Icons.lock_open_rounded, 'Supporter', 'Unlock a paid chapter or subscribe', unlocked.isNotEmpty || tierUntil.isNotEmpty),
        (Icons.forum_rounded, 'Voice', 'Post in the Community', posts.any((p) => p.mine)),
        (Icons.edit_rounded, 'Storyteller', 'Publish a story', mine.isNotEmpty),
      ];

  // ---------- community ----------
  Future<({List<Map<String, dynamic>> followers, List<Map<String, dynamic>> following})?> connections(String who) async {
    final d = await _post('connections', {'name': who});
    if (d == null) return null;
    List<Map<String, dynamic>> l(String k) => ((d[k] as List?) ?? const []).map((e) => Map<String, dynamic>.from(e as Map)).toList();
    return (followers: l('followers'), following: l('following'));
  }

  void toggleFollow(String a) {
    final on = !following.contains(a);
    on ? following.add(a) : following.remove(a);
    followers[a] = ((followers[a] ?? 0) + (on ? 1 : -1)).clamp(0, 1 << 30);
    _call('follow', {'author': a});
    notifyListeners();
  }

  void like(Post p) {
    p.liked = !p.liked;
    p.likes += p.liked ? 1 : -1;
    _call('like', {'postId': p.id});
    notifyListeners();
  }

  void comment(Post p, String t) {
    p.comments.add('$name: $t');
    daily['talk'] = (daily['talk'] ?? 0) + 1;
    _call('comment', {'postId': p.id, 'text': t});
    notifyListeners();
  }

  void vote(Post p, int i) {
    if (p.poll == null || p.poll!.mine != null) return;
    p.poll!.mine = i;
    p.poll!.votes[i]++;
    _call('vote', {'postId': p.id, 'option': i});
    notifyListeners();
  }

  void addPost(String body, {Poll? poll, bool cover = false}) {
    posts.insert(0, Post(id: 'tmp${posts.length + 1}', author: name, body: body, poll: poll, cover: cover ? const [Color(0xFF7A2BA0), Color(0xFF2B0A3D)] : null)..mine = true);
    _call('post', {'body': body, 'poll': poll?.options, 'cover': cover}, true);
    notifyListeners();
  }

  void pin(Post p) {
    p.pinned = !p.pinned;
    _call('pin', {'postId': p.id});
    posts.sort((a, b) => (b.pinned ? 1 : 0) - (a.pinned ? 1 : 0));
    notifyListeners();
  }

  void deletePost(Post p) {
    posts.remove(p);
    _call('delete-post', {'postId': p.id});
    notifyListeners();
  }

  void report(Post p, String reason) => _call('report', {'postId': p.id, 'reason': reason});

  // ---------- authoring ----------
  /// Returns an error message, or null on success.
  Future<String?> publish({required String title, required String genre, required String blurb, required Monetisation mono, int free = 0, int price = 5, int tier = 2000, String? cover, required String chapterTitle, required String chapterBody}) async {
    if (token != null) {
      final r = await _post('publish', {'title': title, 'genre': genre, 'blurb': blurb, 'mono': mono.name, 'free': free, 'price': price, 'tier': tier, 'cover': cover, 'chapterTitle': chapterTitle, 'chapterBody': chapterBody});
      if (r == null) return lastError;
      await refresh();
      return null;
    }
    final b = Book(id: 'me${books.length}', title: title, author: name, authorId: 'me', genre: genre, blurb: blurb, colors: const [Color(0xFF7A2BA0), Color(0xFF2B0A3D)], chapters: 1, reads: 0, rating: 0, mono: mono, freeChapters: free, coinPrice: price, tierNaira: tier);
    b.chapterTitles[1] = chapterTitle;
    _chapterCache['${b.id}:1'] = (chapterTitle, chapterBody);
    books.insert(0, b);
    _n('"$title" is live on Fictiva Read.', Icons.rocket_launch_rounded);
    return null;
  }

  /// Saves a chapter. [n] null adds a new chapter. Returns an error message, or null on success.
  Future<String?> saveChapter(Book b, {int? n, required String title, required String body}) async {
    final ch = n ?? b.chapters + 1;
    if (token != null) {
      final r = await _post('chapter', {'bookId': b.id, if (n != null) 'n': n, 'title': title, 'body': body});
      if (r == null) return lastError;
    }
    if (n == null) b.chapters = ch;
    b.chapterTitles[ch] = title;
    _chapterCache['${b.id}:$ch'] = (title, body);
    notifyListeners();
    return null;
  }

  Future<String?> editBook(Book b, {String? title, String? blurb, String? genre, String? status, String? cover}) async {
    if (token != null) {
      final r = await _post('book-edit', {'bookId': b.id, 'title': title, 'blurb': blurb, 'genre': genre, 'status': status, 'cover': cover});
      if (r == null) return lastError;
    }
    if (title != null && title.isNotEmpty) b.title = title;
    if (blurb != null && blurb.isNotEmpty) b.blurb = blurb;
    if (genre != null) b.genre = genre;
    if (status != null) b.status = status;
    if (cover != null) b.cover = cover;
    notifyListeners();
    return null;
  }

  /// Records that the person agreed to the community (or author) guidelines.
  Future<bool> acceptGuidelines({bool author = false}) async {
    if (!author) {
      guidelinesLocal = true;
      _store.write(key: 'fr_guide', value: '1').catchError((_) {});
    }
    if (token == null) {
      if (author) { authorGuidelinesOk = true; } else { guidelinesOk = true; }
      return true;
    }
    final r = await _post('accept-guidelines', {'kind': author ? 'author' : 'reader'});
    if (r == null) return false;
    if (author) { authorGuidelinesOk = true; } else { guidelinesOk = true; }
    notifyListeners();
    return true;
  }

  /// Monetisation changes are sent to the Head Admin, who approves or declines them. An approved change starts after a 14-day notice.
  Future<String?> requestMonoChange(Book b, Monetisation to) async {
    if (requests.any((r) => r.book.id == b.id)) return 'A change is already waiting for this story.';
    if (token != null) {
      final r = await _post('mono-request', {'bookId': b.id, 'to': to.name});
      if (r == null) return lastError;
      await refresh();
      return null;
    }
    requests.add(MonoRequest(b, to, DateTime.now().add(const Duration(days: 14))));
    _n('Your request for "${b.title}" was sent to the Head Admin for approval.', Icons.schedule_rounded);
    return null;
  }
}
