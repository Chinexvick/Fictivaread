import 'dart:io';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path_provider/path_provider.dart';

/// Keeps the sign-in token between app launches. The secure keystore is used first. If it cannot be read
/// (it sometimes fails after phone restores or updates) a copy in the app's private folder is used,
/// so people are not signed out every time they close the app.
class TokenStore {
  static const _s = FlutterSecureStorage();
  static const _k = 'fr_token';

  static Future<File?> _file() async {
    try {
      final d = await getApplicationSupportDirectory();
      return File('${d.path}/.frs');
    } catch (_) {
      return null;
    }
  }

  static Future<void> save(String token) async {
    try {
      await _s.write(key: _k, value: token);
    } catch (_) {}
    try {
      final f = await _file();
      await f?.writeAsString(token, flush: true);
    } catch (_) {}
  }

  static Future<String?> read() async {
    try {
      final t = await _s.read(key: _k);
      if (t != null && t.isNotEmpty) return t;
    } catch (_) {}
    try {
      final f = await _file();
      if (f != null && await f.exists()) {
        final t = (await f.readAsString()).trim();
        if (t.isNotEmpty) {
          try {
            await _s.write(key: _k, value: t);
          } catch (_) {}
          return t;
        }
      }
    } catch (_) {}
    return null;
  }

  static Future<void> clear() async {
    try {
      await _s.delete(key: _k);
    } catch (_) {}
    try {
      final f = await _file();
      if (f != null && await f.exists()) await f.delete();
    } catch (_) {}
  }
}
