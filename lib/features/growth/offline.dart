import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import '../../core/video_gate.dart';
import '../../core/widgets/common.dart';
import '../../data/models.dart';
import '../../state/app_state.dart';

/// Offline reading. Chapters are saved inside the app's private storage, never in the phone's gallery or downloads folder.
class OfflineStore {
  static Future<File> _file(String id) async {
    final d = Directory('${(await getApplicationSupportDirectory()).path}/offline');
    if (!await d.exists()) await d.create(recursive: true);
    return File('${d.path}/${id.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '')}.json');
  }

  static Future<Map<String, dynamic>?> _load(String id) async {
    try {
      final f = await _file(id);
      if (!await f.exists()) return null;
      return jsonDecode(await f.readAsString()) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  static Future<bool> has(String id) async => (await _load(id)) != null;

  static Future<(String, String)?> chapter(String id, int n) async {
    final m = await _load(id);
    final c = (m?['ch'] as Map?)?['$n'];
    if (c == null) return null;
    return ('${c['t']}', '${c['b']}');
  }

  static Future<void> remove(String id) async {
    final f = await _file(id);
    if (await f.exists()) await f.delete();
  }

  /// Saves every chapter the reader may open. Free readers watch one video first.
  static Future<String?> download(BuildContext context, Book b) async {
    final s = AppState.I;
    final st = await s.api('dl-start', {'bookId': b.id});
    if (st == null) return s.lastError ?? 'Could not start the download.';
    if (st['free'] != true && context.mounted) {
      final ok = await Navigator.of(context).push<bool>(MaterialPageRoute(fullscreenDialog: true, builder: (_) => const VideoAdScreen(seconds: 15, index: 1, total: 1)));
      if (ok != true) return 'Watch the video to the end to download.';
      final d = await s.api('dl-ad-done', {'bookId': b.id, 'from': 1, 'token': st['token']});
      if (d == null) return s.lastError ?? 'The video did not finish.';
    }
    final saved = <String, dynamic>{};
    int? from = 1;
    while (from != null) {
      final r = await s.api('download', {'bookId': b.id, 'from': from});
      if (r == null) return s.lastError ?? 'The download was interrupted.';
      for (final c in (r['chapters'] as List)) {
        saved['${c['n']}'] = {'t': c['title'] ?? '', 'b': c['body'] ?? ''};
      }
      from = (r['next'] as num?)?.toInt();
    }
    if (saved.isEmpty) return 'Nothing to download yet. Unlock chapters first.';
    final f = await _file(b.id);
    await f.writeAsString(jsonEncode({'title': b.title, 'ch': saved}));
    return null;
  }
}

class DownloadButton extends StatefulWidget {
  const DownloadButton({super.key, required this.book});
  final Book book;
  @override
  State<DownloadButton> createState() => _DownloadButtonState();
}

class _DownloadButtonState extends State<DownloadButton> {
  bool? _has;
  bool _busy = false;
  @override
  void initState() {
    super.initState();
    OfflineStore.has(widget.book.id).then((v) => mounted ? setState(() => _has = v) : null);
  }

  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
        onPressed: _busy
            ? null
            : () async {
                if (!gate(context)) return;
                setState(() => _busy = true);
                if (_has == true) {
                  await OfflineStore.remove(widget.book.id);
                  if (mounted) setState(() => _has = false);
                } else {
                  final err = await OfflineStore.download(context, widget.book);
                  if (mounted) {
                    toast(context, err ?? 'Saved for offline reading in the app');
                    _has = err == null;
                  }
                }
                if (mounted) setState(() => _busy = false);
              },
        icon: Icon(_has == true ? Icons.download_done_rounded : Icons.download_rounded, size: 18),
        label: Text(_busy ? 'Saving...' : (_has == true ? 'Saved offline' : 'Download')),
      );
}
