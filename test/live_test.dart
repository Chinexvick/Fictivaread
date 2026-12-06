import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:fictiva_read/state/app_state.dart';

void main() {
  test('guest catalogue parses from the live API', () async {
    HttpOverrides.global = null;
    final s = AppState.I;
    await s.refresh();
    expect(s.books.length, greaterThanOrEqualTo(28));
    expect(s.books.where((b) => b.isShort).length, 6);
    expect(s.books.where((b) => b.featured).isNotEmpty, true);
    expect(s.posts.length, greaterThanOrEqualTo(3));
    final b = s.books.firstWhere((b) => b.id == 'b1');
    final ch = await s.chapter(b, 1);
    expect(ch.$1, 'The Price of a Daughter');
    expect(ch.$2.length, greaterThan(500));
    await s.bookInfo(b);
    expect(b.chapterTitles[1], 'The Price of a Daughter');
    expect(s.canRead(b, 9), false);
  });
}
