import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/theme.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/common.dart';
import 'login_screen.dart';
import 'auth_repository.dart';

class OtpScreen extends StatefulWidget {
  const OtpScreen({super.key, required this.email, required this.repo, this.password, this.mode = 'code'});
  final String email;
  final AuthRepository repo;
  final String? password;
  final String mode;

  @override
  State<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends State<OtpScreen> {
  static const _len = 6;
  final _ctrl = TextEditingController();
  final _focus = FocusNode();
  Timer? _timer;
  int _left = 30;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _startTimer();
    WidgetsBinding.instance.addPostFrameCallback((_) => _focus.requestFocus());
  }

  void _startTimer() {
    _left = 30;
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_left <= 1) t.cancel();
      if (mounted) setState(() => _left--);
    });
  }

  Future<void> _verify() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await widget.repo.verifyOtp(widget.email, _ctrl.text, password: widget.password);
      if (!mounted) return;
      await finishSignIn(context, widget.email);
    } on AuthException catch (e) {
      setState(() {
        _error = e.message;
        _ctrl.clear();
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _resend() async {
    try {
      await widget.repo.requestOtp(widget.email, mode: widget.mode);
      _startTimer();
      if (mounted) {
        toast(context, 'New code sent');
      }
    } on AuthException catch (e) {
      setState(() => _error = e.message);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _ctrl.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final code = _ctrl.text;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Align(alignment: Alignment.centerLeft, child: IconCircle(Icons.arrow_back_rounded, onTap: () => Navigator.of(context).pop())),
              const SizedBox(height: 24),
              Text('Check your\ninbox.', style: FrText.display(size: 42)),
              const SizedBox(height: 10),
              Text.rich(TextSpan(style: FrText.body(size: 15), children: [
                const TextSpan(text: 'We sent a 6-digit code to '),
                TextSpan(text: widget.email, style: FrText.body(size: 15, color: FrColors.ink, weight: FontWeight.w700)),
              ])),
              const SizedBox(height: 32),
              GestureDetector(
                onTap: () => _focus.requestFocus(),
                child: Stack(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        for (var i = 0; i < _len; i++)
                          _Box(char: i < code.length ? code[i] : '', active: i == code.length && _focus.hasFocus, error: _error != null),
                      ],
                    ),
                    // Invisible field capturing input.
                    Positioned.fill(
                      child: Opacity(
                        opacity: 0,
                        child: TextField(
                          controller: _ctrl,
                          focusNode: _focus,
                          keyboardType: TextInputType.number,
                          autofillHints: const [AutofillHints.oneTimeCode],
                          inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(_len)],
                          onChanged: (v) {
                            setState(() => _error = null);
                            if (v.length == _len) _verify();
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 14),
                Text(_error!, style: FrText.body(size: 13, color: const Color(0xFFD7263D), weight: FontWeight.w600)),
              ],
              const SizedBox(height: 28),
              PillButton(
                label: 'Verify',
                style: PillStyle.dark,
                loading: _loading,
                onPressed: code.length == _len ? _verify : null,
              ),
              const SizedBox(height: 16),
              Center(
                child: _left > 0
                    ? Text('Resend code in ${_left}s', style: FrText.body(size: 13.5))
                    : TextButton(
                        onPressed: _resend,
                        child: Text('Resend code',
                            style: FrText.body(size: 14, color: FrColors.ink, weight: FontWeight.w800)),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Box extends StatelessWidget {
  const _Box({required this.char, required this.active, required this.error});
  final String char;
  final bool active;
  final bool error;

  @override
  Widget build(BuildContext context) {
    final border = error ? const Color(0xFFD7263D) : (active ? FrColors.ink : FrColors.line);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      width: 48,
      height: 60,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: border, width: 1.6),
      ),
      child: Text(char, style: FrText.display(size: 26)),
    );
  }
}
