import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/theme.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/pill_button.dart';
import 'author_api.dart';

/// Full contract reader followed by a signature: typed name, drawn on screen, or an uploaded image. The author must scroll to the end before signing.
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
  int _mode = 0; // 0 = type my name, 1 = draw, 2 = upload
  Uint8List? _upload;

  @override
  void initState() {
    super.initState();
  }

  void _onEnd() {
    if (!_end && mounted) setState(() => _end = true);
  }

  @override
  void dispose() {
    _scroll.dispose();
    _name.dispose();
    super.dispose();
  }

  Future<String?> _typedPng() async {
    const w = 560.0, h = 170.0;
    final rec = ui.PictureRecorder();
    final canvas = Canvas(rec, const Rect.fromLTWH(0, 0, w, h));
    canvas.drawRect(const Rect.fromLTWH(0, 0, w, h), Paint()..color = Colors.white);
    var size = 64.0;
    late TextPainter tp;
    do {
      tp = TextPainter(text: TextSpan(text: _name.text.trim(), style: TextStyle(fontSize: size, fontStyle: FontStyle.italic, fontFamily: 'serif', color: const Color(0xFF1A1A2E))), textDirection: TextDirection.ltr)..layout();
      size -= 4;
    } while (tp.width > w - 40 && size > 16);
    tp.paint(canvas, Offset(20, (h - tp.height) / 2));
    final img = await rec.endRecording().toImage(w.round(), h.round());
    final data = await img.toByteData(format: ui.ImageByteFormat.png);
    if (data == null) return null;
    return 'data:image/png;base64,${base64Encode(data.buffer.asUint8List())}';
  }

  Future<String?> _uploadPng() async {
    final bytes = _upload;
    if (bytes == null) return null;
    final codec = await ui.instantiateImageCodec(bytes, targetWidth: 560);
    final src = (await codec.getNextFrame()).image;
    const w = 560.0, h = 170.0;
    final double k0 = (w / src.width) < (h / src.height) ? (w / src.width) : (h / src.height);
    final double k = k0 > 1 ? 1.0 : k0;
    final double dw = src.width * k, dh = src.height * k;
    final rec = ui.PictureRecorder();
    final canvas = Canvas(rec, const Rect.fromLTWH(0, 0, w, h));
    canvas.drawRect(const Rect.fromLTWH(0, 0, w, h), Paint()..color = Colors.white);
    canvas.drawImageRect(src, Rect.fromLTWH(0, 0, src.width.toDouble(), src.height.toDouble()), Rect.fromLTWH((w - dw) / 2, (h - dh) / 2, dw, dh), Paint()..filterQuality = FilterQuality.medium);
    final img = await rec.endRecording().toImage(w.round(), h.round());
    final data = await img.toByteData(format: ui.ImageByteFormat.png);
    if (data == null) return null;
    return 'data:image/png;base64,${base64Encode(data.buffer.asUint8List())}';
  }

  Future<void> _pickUpload() async {
    final f = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 900, imageQuality: 85);
    if (f == null) return;
    final b = await f.readAsBytes();
    if (!mounted) return;
    setState(() => _upload = b);
  }

  Future<String?> _png() async {
    if (_mode == 0) return _typedPng();
    if (_mode == 2) return _uploadPng();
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
    final ready = _end && _agree && _name.text.trim().length >= 3 && (_mode == 0 || (_mode == 1 && _strokes.isNotEmpty) || (_mode == 2 && _upload != null)) && !_busy;
    return Scaffold(
      appBar: AppBar(title: Text('Your contract', style: FrText.display(size: 20)), backgroundColor: Colors.white, elevation: 0),
      body: Column(children: [
        Expanded(
          child: ListView(controller: _scroll, padding: const EdgeInsets.fromLTRB(18, 8, 18, 12), children: [
            Text('${widget.c['title']}', style: FrText.display(size: 24)),
            const SizedBox(height: 4),
            Text(_end ? 'You have reached the end. Sign below.' : 'Read the whole contract. Scroll to the bottom to unlock signing.', style: FrText.body(size: 12.5, color: _end ? const Color(0xFF1B7F4B) : FrColors.plum, weight: FontWeight.w700)),
            const SizedBox(height: 12),
            ContractDoc(id: widget.c['id'], onEnd: _onEnd, height: MediaQuery.of(context).size.height * .62),
            const SizedBox(height: 6),
            ContractPdfButton(id: widget.c['id']),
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
                  Text('How do you want to sign?', style: FrText.body(size: 14, color: FrColors.ink, weight: FontWeight.w800)),
                  const SizedBox(height: 8),
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    for (final e in const [[0, 'Type my name'], [1, 'Draw on screen'], [2, 'Upload signature']])
                      ChoiceChip(label: Text(e[1] as String), selected: _mode == e[0], onSelected: (_) => setState(() => _mode = e[0] as int)),
                  ]),
                  const SizedBox(height: 10),
                  if (_mode == 0)
                    Container(
                      height: 120,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: FrColors.line)),
                      child: Text(_name.text.trim().isEmpty ? 'Your typed name becomes your signature' : _name.text.trim(), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: _name.text.trim().isEmpty ? 14 : 36, fontStyle: FontStyle.italic, fontFamily: 'serif', color: _name.text.trim().isEmpty ? FrColors.line : const Color(0xFF1A1A2E))),
                    ),
                  if (_mode == 1) ...[
                    Row(children: [
                      Expanded(child: Text('Sign with your finger', style: FrText.body(size: 13, color: FrColors.ink))),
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
                  ],
                  if (_mode == 2)
                    Container(
                      height: 170,
                      width: double.infinity,
                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: FrColors.line)),
                      child: _upload == null
                          ? Center(child: OutlinedButton.icon(onPressed: _pickUpload, icon: const Icon(Icons.upload_rounded), label: const Text('Choose a picture of your signature')))
                          : Stack(children: [
                              Positioned.fill(child: Padding(padding: const EdgeInsets.all(8), child: Image.memory(_upload!, fit: BoxFit.contain))),
                              Positioned(right: 4, top: 4, child: TextButton(onPressed: () => setState(() => _upload = null), child: const Text('Remove'))),
                            ]),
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


/// The contract shown as a styled document (cover page, contents, clauses, signature page), the same one that is emailed as a PDF.
class ContractDoc extends StatefulWidget {
  const ContractDoc({super.key, required this.id, this.onEnd, this.height = 480});
  final dynamic id;
  final VoidCallback? onEnd;
  final double height;
  @override
  State<ContractDoc> createState() => _ContractDocState();
}

class _ContractDocState extends State<ContractDoc> {
  WebViewController? _wc;
  String? _err;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final r = await AuthorApi.I.post('contract-html', {'id': widget.id});
    if (!mounted) return;
    if (r == null) {
      setState(() => _err = AuthorApi.I.error ?? 'Could not load the contract.');
      return;
    }
    const js = "(function(){var s=false;function c(){if(s)return;var e=document.documentElement;if(window.scrollY+window.innerHeight>=e.scrollHeight-60){s=true;FR.postMessage('end');}}window.addEventListener('scroll',c);setTimeout(c,500);})();";
    late final WebViewController wc;
    wc = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0xFFEEEEEE))
      ..addJavaScriptChannel('FR', onMessageReceived: (m) {
        if (m.message == 'end') widget.onEnd?.call();
      })
      ..setNavigationDelegate(NavigationDelegate(onPageFinished: (_) {
        wc.runJavaScript("var b=document.querySelector('.bar');if(b)b.style.display='none';");
        wc.runJavaScript(js);
      }))
      ..loadHtmlString('${r['html']}');
    setState(() => _wc = wc);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: widget.height,
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFFE6D3DA))),
      clipBehavior: Clip.antiAlias,
      child: _err != null
          ? Center(child: Padding(padding: const EdgeInsets.all(16), child: Text(_err!, textAlign: TextAlign.center)))
          : _wc == null
              ? const Center(child: CircularProgressIndicator())
              : WebViewWidget(controller: _wc!, gestureRecognizers: {Factory<OneSequenceGestureRecognizer>(() => EagerGestureRecognizer())}),
    );
  }
}

/// Downloads the contract as a real PDF and opens the share sheet (save, email, WhatsApp).
class ContractPdfButton extends StatefulWidget {
  const ContractPdfButton({super.key, required this.id});
  final dynamic id;
  @override
  State<ContractPdfButton> createState() => _ContractPdfButtonState();
}

class _ContractPdfButtonState extends State<ContractPdfButton> {
  bool _busy = false;

  Future<void> _go() async {
    setState(() => _busy = true);
    final r = await AuthorApi.I.post('contract-pdf', {'id': widget.id});
    if (r == null) {
      if (mounted) toast(context, AuthorApi.I.error ?? 'Could not make the PDF.');
    } else {
      final dir = await getTemporaryDirectory();
      final f = File('${dir.path}/${r['name']}');
      await f.writeAsBytes(base64Decode('${r['pdf']}'));
      await SharePlus.instance.share(ShareParams(files: [XFile(f.path, mimeType: 'application/pdf')], subject: '${r['name']}'));
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    return Align(alignment: Alignment.centerLeft, child: TextButton.icon(onPressed: _busy ? null : _go, icon: const Icon(Icons.picture_as_pdf_outlined, size: 18), label: Text(_busy ? 'Preparing PDF...' : 'Download PDF')));
  }
}
