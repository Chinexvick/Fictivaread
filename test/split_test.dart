import 'package:flutter_test/flutter_test.dart';
import 'package:fictiva_read/features/author/manuscript_import.dart';

String para(int w, String t) => List.generate(w, (i) => '$t$i').join(' ');
void main() {
  test('headings', () {
    final raw = ['Chapter 1', para(1400, 'a'), para(100, 'a2'), 'Chapter 2', para(1200, 'b'), 'Chapter 3', para(5000, 'c')].join('\n\n');
    final c = ManuscriptImport.split(raw);
    for (final x in c) { final w = ManuscriptImport.words(x['body']!); print('${x['title']} $w'); expect(w >= ManuscriptImport.minWords && w <= ManuscriptImport.maxWords, true); }
  });
  test('no headings', () {
    final raw = List.generate(30, (i) => para(250, 'p$i')).join('\n\n');
    final c = ManuscriptImport.split(raw);
    for (final x in c) { final w = ManuscriptImport.words(x['body']!); print(w); expect(w >= ManuscriptImport.minWords && w <= ManuscriptImport.maxWords, true); }
    expect(c.fold<int>(0, (a, x) => a + ManuscriptImport.words(x['body']!)), 7500);
  });
}
