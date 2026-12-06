import 'dart:convert';
import 'package:archive/archive.dart';
import 'package:file_picker/file_picker.dart';

/// Reads a .docx or .txt manuscript and cuts it into chapters of 500 to 2,000 words.
class ManuscriptImport {
  ManuscriptImport._();

  static const minWords = 500, maxWords = 2000, target = 1000;

  /// Returns chapters ({title, body}) or throws a readable message.
  static Future<List<Map<String, String>>?> pick() async {
    final r = await FilePicker.pickFiles(type: FileType.custom, allowedExtensions: ['docx', 'txt']);
    if (r.isEmpty) return null;
    final f = r.first;
    final bytes = await f.readAsBytes();
    if (bytes.length > 8 * 1024 * 1024) throw 'That file is too large. Keep it under 8 MB.';
    final name = f.name.toLowerCase();
    final text = name.endsWith('.docx') ? _docx(bytes) : utf8.decode(bytes, allowMalformed: true);
    final chapters = split(text);
    if (chapters.isEmpty) throw 'No text was found in that file.';
    return chapters;
  }

  static String _docx(List<int> bytes) {
    final arc = ZipDecoder().decodeBytes(bytes);
    final f = arc.findFile('word/document.xml');
    if (f == null) throw 'That does not look like a Word (.docx) file.';
    final xml = utf8.decode(f.content as List<int>, allowMalformed: true);
    final out = <String>[];
    for (final p in xml.split('</w:p>')) {
      final b = StringBuffer();
      for (final m in RegExp(r'<w:t[^>]*>([^<]*)</w:t>|<w:tab/>|<w:br/>').allMatches(p)) {
        b.write(m.group(1) ?? (m.group(0) == '<w:tab/>' ? ' ' : '\n'));
      }
      final line = _unescape(b.toString()).trim();
      if (line.isNotEmpty) out.add(line);
    }
    return out.join('\n\n');
  }

  static String _unescape(String s) => s.replaceAll('&amp;', '&').replaceAll('&lt;', '<').replaceAll('&gt;', '>').replaceAll('&quot;', '"').replaceAll('&apos;', "'");

  static int words(String s) => s.trim().isEmpty ? 0 : s.trim().split(RegExp(r'\s+')).length;

  static final _heading = RegExp(r'^(chapter|ch\.?|part)\s+([0-9]+|[ivxlc]+|one|two|three|four|five|six|seven|eight|nine|ten|eleven|twelve|thirteen|fourteen|fifteen|sixteen|seventeen|eighteen|nineteen|twenty)\b.{0,70}$', caseSensitive: false);

  static List<Map<String, String>> split(String raw) {
    final paras = raw.replaceAll('\r', '').split(RegExp(r'\n\s*\n|\n')).map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
    // 1. sections by "Chapter N" headings when the file has them
    final sections = <(String, List<String>)>[];
    final hasHeadings = paras.where((p) => p.length < 80 && _heading.hasMatch(p)).length >= 2;
    if (hasHeadings) {
      var title = '';
      var cur = <String>[];
      for (final p in paras) {
        if (p.length < 80 && _heading.hasMatch(p)) {
          if (cur.isNotEmpty) sections.add((title, cur));
          title = p;
          cur = [];
        } else {
          cur.add(p);
        }
      }
      if (cur.isNotEmpty) sections.add((title, cur));
    } else {
      sections.add(('', paras));
    }
    // 2. cut long sections into pieces near [target] words
    final pieces = <(String, String)>[];
    for (final (title, ps) in sections) {
      final total = ps.fold<int>(0, (a, p) => a + words(p));
      if (total <= maxWords) {
        pieces.add((title, ps.join('\n\n')));
        continue;
      }
      final n = (total / target).ceil();
      final per = (total / n).ceil();
      var buf = <String>[], count = 0, first = true;
      void flush() {
        if (buf.isEmpty) return;
        pieces.add((first ? title : '', buf.join('\n\n')));
        first = false;
        buf = [];
        count = 0;
      }
      for (var p in ps) {
        var w = words(p);
        while (w > maxWords) {
          // one enormous paragraph: cut by words
          final parts = p.split(RegExp(r'\s+'));
          flush();
          pieces.add((first ? title : '', parts.take(target).join(' ')));
          first = false;
          p = parts.skip(target).join(' ');
          w = words(p);
        }
        if (count + w > maxWords || (count >= per && count >= minWords)) flush();
        buf.add(p);
        count += w;
      }
      flush();
    }
    // 3. fold chapters under 500 words into a neighbour when the result still fits
    final out = <(String, String)>[];
    for (final pc in pieces) {
      if (out.isNotEmpty && (words(pc.$2) < minWords || words(out.last.$2) < minWords) && words(out.last.$2) + words(pc.$2) <= maxWords) {
        out[out.length - 1] = (out.last.$1, '${out.last.$2}\n\n${pc.$2}');
      } else {
        out.add(pc);
      }
    }
    return [for (final c in out) {'title': c.$1, 'body': c.$2}];
  }
}
