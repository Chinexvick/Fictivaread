import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import '../../core/token_store.dart';

/// Set at build time:  --dart-define=API_BASE_URL=https://your-api.vercel.app
/// Defaults to the live API so a build can never end up in offline demo mode by accident.
const apiBaseUrl = String.fromEnvironment('API_BASE_URL', defaultValue: 'https://fictiva-api-vick22.vercel.app');

class AuthException implements Exception {
  AuthException(this.message);
  final String message;
  @override
  String toString() => message;
}

abstract class AuthRepository {
  /// [mode] is 'signup', 'reset' or 'code' (passwordless).
  Future<void> requestOtp(String email, {String mode = 'code'});

  /// Verifies the emailed code. [password] sets the account password (sign-up and reset).
  Future<void> verifyOtp(String email, String code, {String? password});
  Future<void> login(String email, String password);
  Future<void> social(String provider, String idToken, {String? name});

  /// Client ids for social sign-in, null when a provider is not switched on yet.
  Future<({String? google, String? apple})> config();
  static AuthRepository create() => apiBaseUrl.isEmpty ? MockAuthRepository() : HttpAuthRepository(apiBaseUrl);
}

class MockAuthRepository implements AuthRepository {
  Future<void> _wait() => Future.delayed(const Duration(milliseconds: 600));
  @override
  Future<void> requestOtp(String email, {String mode = 'code'}) => _wait();
  @override
  Future<void> verifyOtp(String email, String code, {String? password}) async {
    await _wait();
    if (code != '123456') throw AuthException('That code is incorrect. Try again.');
  }

  @override
  Future<void> login(String email, String password) => _wait();
  @override
  Future<void> social(String provider, String idToken, {String? name}) => _wait();
  @override
  Future<({String? google, String? apple})> config() async => (google: null, apple: null);
}

class HttpAuthRepository implements AuthRepository {
  HttpAuthRepository(this.base);
  final String base;
  static const _storage = FlutterSecureStorage();

  Future<Map<String, dynamic>> _post(String action, Map<String, dynamic> body) async {
    try {
      var res = await http.post(Uri.parse('$base/api/auth/$action'), headers: {'content-type': 'application/json'}, body: jsonEncode(body)).timeout(const Duration(seconds: 25));
      for (var i = 0; i < 4 && res.body.trimLeft().startsWith('<'); i++) {
        await Future.delayed(Duration(milliseconds: 500 + 400 * i));
        res = await http.post(Uri.parse('$base/api/auth/$action'), headers: {'content-type': 'application/json'}, body: jsonEncode(body)).timeout(const Duration(seconds: 25));
      }
      final data = res.body.isEmpty ? <String, dynamic>{} : jsonDecode(res.body) as Map<String, dynamic>;
      if (res.statusCode >= 400) throw AuthException((data['error'] as String?) ?? 'Something went wrong.');
      final token = data['token'] as String?;
      if (token != null) await TokenStore.save(token);
      return data;
    } on AuthException {
      rethrow;
    } catch (_) {
      throw AuthException('Network problem. Check your connection and retry.');
    }
  }

  @override
  Future<void> requestOtp(String email, {String mode = 'code'}) => _post('request-otp', {'email': email, 'mode': mode});
  @override
  Future<void> verifyOtp(String email, String code, {String? password}) => _post('verify-otp', {'email': email, 'code': code, if (password != null) 'password': password});
  @override
  Future<void> login(String email, String password) => _post('login', {'email': email, 'password': password});
  @override
  Future<void> social(String provider, String idToken, {String? name}) => _post(provider, {'idToken': idToken, if (name != null) 'name': name});
  @override
  Future<({String? google, String? apple})> config() async {
    try {
      final r = await http.get(Uri.parse('$base/api/auth/config')).timeout(const Duration(seconds: 15));
      final d = jsonDecode(r.body) as Map<String, dynamic>;
      return (google: d['google'] as String?, apple: d['apple'] as String?);
    } catch (_) {
      throw AuthException('Network problem. Check your connection and retry.');
    }
  }
}
