import 'dart:convert';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/pill_button.dart';
import 'author_api.dart';

/// Full contract reader followed by a drawn signature. The author must scroll to the end before signing.
class ContractSignScreen extends StatefulWidget {
  const ContractSignScreen(this.c, {super.key});
  final Map<String, dynamic> c;
  @override
  State<ContractSignScreen> createState() => _ContractSignScreenState();
}

class _ContractSignScreenState extends State<ContractSignScreen> {
  final _scroll = ScrollController();
  final _name = TextEditingController();
  final _strokes = <List<Offset>>[];
  final _padKey = GlobalKey();
  bool _end = false, _agree = false, _busy = false;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_check);
    WidgetsBinding.instance.addPostFrameCallback((_) => _check());
  }

  void _check() {
    if (!_scroll.hasClients) return;
    final done = _scroll.position.maxScrollExtent <= 8 || _scroll.offset >= _scroll.position.maxScrollExtent - 24;
    if (done != _end) setState(() => _end = done);
  }

  @override
  void dispose() {
    _scroll.dispose();
    _name.dispose();
    super.dispose();
  }

  Future<String?> _png() async {
    final box = _padKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null) return null;
    final size = box.size;
    final rec = ui.PictureRecorder();
    final canvas = Canvas(rec, Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), Paint()..color = Colors.white);
    final p = Paint()
      ..color = const Color(0xFF1A1A2E)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    for (final s in _strokes) {
      if (s.length == 1) {
        canvas.drawCircle(s.first, 1.5, p..style = PaintingStyle.fill);
        p.style = PaintingStyle.stroke;
      } else {
        final path = Path()..moveTo(s.first.dx, s.first.dy);
        for (final o in s.skip(1)) {
          path.lineTo(o.dx, o.dy);
        }
        canvas.drawPath(path, p);
      }
    }
    final img = await rec.endRecording().toImage(size.width.round(), size.height.round());
    final data = await img.toByteData(format: ui.ImageByteFormat.png);
    if (data == null) return null;
    return 'data:image/png;base64,${base64Encode(data.buffer.asUint8List())}';
  }

  Future<void> _sign() async {
    setState(() => _busy = true);
    final sig = await _png();
    final err = await AuthorApi.I.run('contract', {'id': widget.c['id'], 'accept': true, 'name': _name.text.trim(), 'read': true, 'signature': sig});
    if (!mounted) return;
    setState(() => _busy = false);
    if (err != null) {
      toast(context, err);
      return;
    }
    toast(context, 'Contract signed');
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final ready = _end && _agree && _name.text.trim().length >= 3 && _strokes.isNotEmpty && !_busy;
    return Scaffold(
      appBar: AppBar(title: Text('Your contract', style: FrText.display(size: 20)), backgroundColor: Colors.white, elevation: 0),
      body: Column(children: [
        Expanded(
          child: ListView(controller: _scroll, padding: const EdgeInsets.fromLTRB(18, 8, 18, 12), children: [
            Text('${widget.c['title']}', style: FrText.display(size: 24)),
            const SizedBox(height: 4),
            Text(_end ? 'You have reached the end. Sign below.' : 'Read the whole contract. Scroll to the bottom to unlock signing.', style: FrText.body(size: 12.5, color: _end ? const Color(0xFF1B7F4B) : FrColors.plum, weight: FontWeight.w700)),
            const SizedBox(height: 12),
            FrCard(child: SelectableText('${widget.c['terms']}', style: FrText.body(size: 13.5, color: FrColors.ink))),
            const SizedBox(height: 18),
            Opacity(
              opacity: _end ? 1 : .45,
              child: IgnorePointer(
                ignoring: !_end,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  CheckboxListTile(contentPadding: EdgeInsets.zero, controlAffinity: ListTileControlAffinity.leading, value: _agree, onChanged: (v) => setState(() => _agree = v == true), title: Text('I have read the whole contract and I agree to it.', style: FrText.body(size: 13.5, color: FrColors.ink))),
                  const SizedBox(height: 6),
                  TextField(controller: _name, textCapitalization: TextCapitalization.words, onChanged: (_) => setState(() {}), decoration: const InputDecoration(labelText: 'Your full legal name', helperText: 'Same as on your author details.')),
                  const SizedBox(height: 14),
                  Row(children: [
                    Expanded(child: Text('Sign with your finger', style: FrText.body(size: 14, color: FrColors.ink, weight: FontWeight.w800))),
                    TextButton(onPressed: () => setState(_strokes.clear), child: const Text('Clear')),
                  ]),
                  Container(
                    key: _padKey,
                    height: 170,
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: FrColors.line)),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: GestureDetector(
                        onPanStart: (d) => setState(() => _strokes.add([d.localPosition])),
                        onPanUpdate: (d) => setState(() => _strokes.last.add(d.localPosition)),
                        child: CustomPaint(painter: _Pad(_strokes), size: Size.infinite, child: _strokes.isEmpty ? Center(child: Text('Sign here', style: FrText.body(size: 14, color: FrColors.line))) : null),
                      ),
                    ),
                  ),
                ]),
              ),
            ),
          ]),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 6, 18, 12),
            child: Row(children: [
              Expanded(child: PillButton(label: 'Back', style: PillStyle.outline, onPressed: () => Navigator.pop(context))),
              const SizedBox(width: 10),
              Expanded(flex: 2, child: PillButton(label: _busy ? 'Signing...' : 'Sign contract', onPressed: ready ? _sign : null)),
            ]),
          ),
        ),
      ]),
    );
  }
}

class _Pad extends CustomPainter {
  _Pad(this.strokes);
  final List<List<Offset>> strokes;
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = const Color(0xFF1A1A2E)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    for (final s in strokes) {
      if (s.length < 2) continue;
      final path = Path()..moveTo(s.first.dx, s.first.dy);
      for (final o in s.skip(1)) {
        path.lineTo(o.dx, o.dy);
      }
      canvas.drawPath(path, p);
    }
  }

  @override
  bool shouldRepaint(covariant _Pad old) => true;
}
