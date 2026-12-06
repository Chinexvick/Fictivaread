import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:fictiva_read/state/app_state.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('guest catalog parses real data', () async {
    final cat = File('/tmp/real_catalog.json').readAsStringSync();
    final cfg = File('/tmp/real_config.json').readAsStringSync();
    await http.runWithClient(() async {
      final s = AppState.I;
      s.token = null;
      await s.refresh();
      expect(s.books.length, 21);
    }, () => MockClient((r) async => http.Response.bytes(utf8.encode(r.url.path.endsWith('config') ? cfg : cat), 200, headers: {'content-type': 'application/json; charset=utf-8'})));
  });
  test('signed-in bootstrap parses real data', () async {
    final boot = File('/tmp/real_bootstrap.json').readAsStringSync();
    final cfg = File('/tmp/real_config.json').readAsStringSync();
    await http.runWithClient(() async {
      final s = AppState.I;
      s.token = 'x';
      s.books.clear();
      await s.refresh();
      expect(s.books.length, 21, reason: 'books after bootstrap, error: ${s.lastError}');
      expect(s.token, isNotNull);
    }, () => MockClient((r) async => http.Response.bytes(utf8.encode(r.url.path.endsWith('config') ? cfg : boot), 200, headers: {'content-type': 'application/json; charset=utf-8'})));
  });
}
