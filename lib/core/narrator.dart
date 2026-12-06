import 'dart:async';
import 'dart:convert';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import '../state/app_state.dart';
import 'theme.dart';

/// One narration voice offered by the server.
class NarrationVoice {
  const NarrationVoice(this.i, this.name, this.tag);
  final int i;
  final String name, tag;
  bool get male => tag.toLowerCase().startsWith('male');
}

/// Plays a chapter part by part from the server, fetching the next part while one plays.
class Narrator {
  final _player = AudioPlayer();
  bool _stop = false;

  Future<void> stop() async {
    _stop = true;
    await _player.stop();
  }

  void dispose() {
    _stop = true;
    _player.dispose();
  }

  /// Returns null on success, or a readable error (the caller then falls back to the phone's own voice).
  Future<String?> play(dynamic book, int ch, int voice, {void Function()? onStart}) async {
    _stop = false;
    var part = 0;
    Future<Map<String, dynamic>?> fetch(int p) => AppState.I.ttsPart(book, ch, voice, p);
    var next = fetch(0);
    while (!_stop) {
      final d = await next;
      if (_stop) return null;
      if (d == null) return AppState.I.lastError ?? 'The narrator is unavailable right now.';
      if (d['done'] == true || d['audio'] == null) return null;
      final total = ((d['parts'] ?? 1) as num).toInt();
      if (part + 1 < total) next = fetch(part + 1);
      final done = Completer<void>();
      final sub = _player.onPlayerComplete.listen((_) => done.isCompleted ? null : done.complete());
      onStart?.call();
      await _player.play(BytesSource(base64Decode(d['audio'] as String)));
      await done.future.timeout(const Duration(minutes: 8), onTimeout: () {});
      await sub.cancel();
      part++;
      if (part >= total) return null;
    }
    return null;
  }
}

/// Bottom sheet where the reader chooses who reads to them.
Future<int?> pickVoice(BuildContext context) async {
  final s = AppState.I;
  final voices = await s.ttsVoices();
  if (!context.mounted) return null;
  var sel = voices.any((v) => v.i == s.voice) ? s.voice : voices.first.i;
  return showModalBottomSheet<int>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, set) => Padding(
        padding: EdgeInsets.fromLTRB(22, 8, 22, 22 + MediaQuery.of(ctx).padding.bottom),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Choose a narrator', style: FrText.display(size: 24)),
          const SizedBox(height: 4),
          Text('Pick the voice that suits you. You can change it any time.', style: FrText.body(size: 12.5)),
          const SizedBox(height: 12),
          for (final v in voices)
            InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => set(() => sel = v.i),
              child: Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), border: Border.all(color: sel == v.i ? FrColors.plum : FrColors.line, width: sel == v.i ? 2 : 1), color: sel == v.i ? FrColors.chip : Colors.white),
                child: Row(children: [
                  CircleAvatar(radius: 20, backgroundColor: FrColors.plum.withValues(alpha: .1), child: Icon(v.male ? Icons.man_rounded : Icons.woman_rounded, color: FrColors.plum)),
                  const SizedBox(width: 12),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(v.name, style: FrText.body(size: 15, color: FrColors.ink, weight: FontWeight.w800)), Text(v.tag, style: FrText.body(size: 12))])),
                  if (sel == v.i) const Icon(Icons.check_circle_rounded, color: FrColors.plum),
                ]),
              ),
            ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: FrColors.plum, padding: const EdgeInsets.symmetric(vertical: 15), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30))),
              onPressed: () {
                s.setVoice(sel);
                Navigator.pop(ctx, sel);
              },
              icon: const Icon(Icons.headphones_rounded),
              label: Text('Listen with ${voices.firstWhere((v) => v.i == sel).name}', style: FrText.body(size: 15, color: Colors.white, weight: FontWeight.w800)),
            ),
          ),
        ]),
      ),
    ),
  );
}
