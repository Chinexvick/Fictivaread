import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import '../../core/theme.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/fr_logo.dart';
import '../../core/widgets/pill_button.dart';
import '../../state/app_state.dart';
import '../home/home_screen.dart';
import '../onboarding/onboarding_art.dart';
import 'auth_repository.dart';
import 'otp_screen.dart';
import 'setup_flow.dart';

/// After any successful sign-in: load the account, then profile setup for new members or home.
Future<void> finishSignIn(BuildContext context, String email) async {
  await AppState.I.signIn(email);
  if (!context.mounted) return;
  Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => AppState.I.onboarded ? const HomeScreen() : const SetupFlow()), (_) => false);
}

/// The three sign-in choices, used on the last onboarding page and the welcome screen.
class AuthButtons extends StatefulWidget {
  const AuthButtons({super.key, this.onGuest});
  final VoidCallback? onGuest;
  @override
  State<AuthButtons> createState() => _AuthButtonsState();
}

class _AuthButtonsState extends State<AuthButtons> {
  final _repo = AuthRepository.create();
  String? _busy;
  static bool _googleReady = false;

  Future<void> _social(String provider) async {
    if (_busy != null) return;
    setState(() => _busy = provider);
    try {
      final cfg = await _repo.config();
      if (provider == 'google') {
        if (cfg.google == null) throw AuthException('Google sign-in is being switched on. Use your email for now.');
        if (!_googleReady) {
          await GoogleSignIn.instance.initialize(serverClientId: cfg.google);
          _googleReady = true;
        }
        final acct = await GoogleSignIn.instance.authenticate();
        final token = acct.authentication.idToken;
        if (token == null) throw AuthException('Google did not return a sign-in token. Try again.');
        await _repo.social('google', token, name: acct.displayName);
        if (mounted) await finishSignIn(context, acct.email);
      } else {
        if (cfg.apple == null) throw AuthException('Apple sign-in is being switched on. Use your email for now.');
        final c = await SignInWithApple.getAppleIDCredential(
          scopes: [AppleIDAuthorizationScopes.email, AppleIDAuthorizationScopes.fullName],
          webAuthenticationOptions: WebAuthenticationOptions(clientId: cfg.apple!, redirectUri: Uri.parse('$apiBaseUrl/api/auth/apple-callback')),
        );
        if (c.identityToken == null) throw AuthException('Apple did not return a sign-in token. Try again.');
        final name = [c.givenName, c.familyName].whereType<String>().join(' ').trim();
        await _repo.social('apple', c.identityToken!, name: name.isEmpty ? null : name);
        if (mounted) await finishSignIn(context, c.email ?? '');
      }
    } on AuthException catch (e) {
      if (mounted) toast(context, e.message);
    } on GoogleSignInException catch (e) {
      if (mounted && e.code != GoogleSignInExceptionCode.canceled) toast(context, 'Google sign-in could not finish. Try again or use your email.');
    } on SignInWithAppleAuthorizationException catch (e) {
      if (mounted && e.code != AuthorizationErrorCode.canceled) toast(context, 'Apple sign-in could not finish. Try again or use your email.');
    } catch (_) {
      if (mounted) toast(context, 'Sign-in could not finish. Try again or use your email.');
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  Widget _alt(String provider, IconData icon, String label) => Material(
        color: Colors.white,
        shape: const StadiumBorder(side: BorderSide(color: FrColors.line)),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: () => _social(provider),
          child: SizedBox(
            height: 54,
            child: Center(
              child: _busy == provider
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.4))
                  : Row(mainAxisSize: MainAxisSize.min, children: [Icon(icon, size: provider == 'google' ? 30 : 22, color: FrColors.ink), SizedBox(width: provider == 'google' ? 2 : 8), Text(label, style: FrText.body(size: 15, color: FrColors.ink, weight: FontWeight.w700))]),
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => Column(mainAxisSize: MainAxisSize.min, children: [
        PillButton(label: 'Continue with Email', icon: Icons.mail_rounded, onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const EmailAuthScreen()))),
        const SizedBox(height: 10),
        _alt('google', Icons.g_mobiledata_rounded, 'Continue with Google'),
        const SizedBox(height: 10),
        _alt('apple', Icons.apple_rounded, 'Continue with Apple'),
        if (widget.onGuest != null) ...[
          const SizedBox(height: 4),
          TextButton(onPressed: widget.onGuest, child: Text('Browse as guest', style: FrText.body(size: 14, color: FrColors.muted, weight: FontWeight.w700))),
        ],
      ]);
}

/// Welcome screen in the onboarding style: art, headline and the sign-in choices.
class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, stops: [0, .55, 1], colors: [Colors.white, FrColors.lavender, Color(0xFFFFD6EE)])),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 10, 24, 14),
            child: Column(children: [
              Row(children: [
                if (Navigator.of(context).canPop()) IconCircle(Icons.arrow_back_rounded, onTap: () => Navigator.of(context).pop()),
                const Spacer(),
                const FrLogo(size: 22),
              ]),
              const Expanded(child: Center(child: FittedBox(fit: BoxFit.scaleDown, child: ArtJoin()))),
              Text('Your Story\nStarts Here', textAlign: TextAlign.center, style: FrText.display(size: 38)),
              const SizedBox(height: 10),
              Text('Save your library, follow authors, earn ZUBA every day and publish your own books.', textAlign: TextAlign.center, style: FrText.body(size: 14.5)),
              const SizedBox(height: 22),
              const AuthButtons(),
              const SizedBox(height: 14),
              Text('By continuing you agree to our Terms and Privacy Policy.', textAlign: TextAlign.center, style: FrText.body(size: 11.5)),
            ]),
          ),
        ),
      ),
    );
  }
}

enum _Mode { signup, login, reset }

/// Email + password: create an account, log in, or reset a forgotten password.
class EmailAuthScreen extends StatefulWidget {
  const EmailAuthScreen({super.key});
  @override
  State<EmailAuthScreen> createState() => _EmailAuthScreenState();
}

class _EmailAuthScreenState extends State<EmailAuthScreen> {
  final _email = TextEditingController(), _pw = TextEditingController();
  final _repo = AuthRepository.create();
  _Mode _mode = _Mode.signup;
  bool _loading = false, _hide = true;
  String? _error;

  static final _re = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
  String get _mail => _email.text.trim().toLowerCase();
  bool get _valid => _re.hasMatch(_mail) && (_mode == _Mode.login ? _pw.text.isNotEmpty : _pw.text.length >= 8);

  int get _strength {
    final p = _pw.text;
    var s = 0;
    if (p.length >= 8) s++;
    if (p.length >= 12) s++;
    if (RegExp(r'[0-9]').hasMatch(p) && RegExp(r'[A-Za-z]').hasMatch(p)) s++;
    if (RegExp(r'[^A-Za-z0-9]').hasMatch(p)) s++;
    return s;
  }

  Future<void> _run(Future<void> Function() f) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await f();
    } on AuthException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _submit() => _run(() async {
        if (_mode == _Mode.login) {
          await _repo.login(_mail, _pw.text);
          if (mounted) await finishSignIn(context, _mail);
          return;
        }
        await _repo.requestOtp(_mail, mode: _mode == _Mode.signup ? 'signup' : 'reset');
        if (mounted) Navigator.of(context).push(MaterialPageRoute(builder: (_) => OtpScreen(email: _mail, repo: _repo, password: _pw.text, mode: _mode == _Mode.signup ? 'signup' : 'reset')));
      });

  void _codeOnly() {
    if (!_re.hasMatch(_mail)) return setState(() => _error = 'Enter your email first.');
    _run(() async {
      await _repo.requestOtp(_mail);
      if (mounted) Navigator.of(context).push(MaterialPageRoute(builder: (_) => OtpScreen(email: _mail, repo: _repo)));
    });
  }

  @override
  void dispose() {
    _email.dispose();
    _pw.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final (title, sub, cta) = switch (_mode) {
      _Mode.signup => ('Create your\naccount.', 'We will email you a 6-digit code to confirm it is you.', 'Create account'),
      _Mode.login => ('Welcome\nback.', 'Log in to pick up right where you stopped.', 'Log in'),
      _Mode.reset => ('Reset your\npassword.', 'Choose a new password. We will email a code to confirm.', 'Send code'),
    };
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [IconCircle(Icons.arrow_back_rounded, onTap: () => _mode == _Mode.reset ? setState(() => _mode = _Mode.login) : Navigator.of(context).pop()), const Spacer(), const FrLogo(size: 22)]),
            const SizedBox(height: 28),
            Text(title, style: FrText.display(size: 44)),
            const SizedBox(height: 10),
            Text(sub, style: FrText.body(size: 15)),
            const SizedBox(height: 24),
            if (_mode != _Mode.reset)
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(color: FrColors.chip, borderRadius: BorderRadius.circular(30)),
                child: Row(children: [
                  for (final (m, l) in const [(_Mode.signup, 'Sign up'), (_Mode.login, 'Log in')])
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() {
                          _mode = m;
                          _error = null;
                        }),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          height: 42,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(color: _mode == m ? FrColors.ink : Colors.transparent, borderRadius: BorderRadius.circular(26)),
                          child: Text(l, style: FrText.body(size: 14, color: _mode == m ? Colors.white : FrColors.ink, weight: FontWeight.w800)),
                        ),
                      ),
                    ),
                ]),
              ),
            const SizedBox(height: 18),
            TextField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              textInputAction: TextInputAction.next,
              onChanged: (_) => setState(() => _error = null),
              style: FrText.body(size: 15.5, color: FrColors.ink, weight: FontWeight.w600),
              decoration: const InputDecoration(hintText: 'you@example.com', prefixIcon: Icon(Icons.mail_outline_rounded)),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _pw,
              obscureText: _hide,
              autofillHints: [_mode == _Mode.login ? AutofillHints.password : AutofillHints.newPassword],
              textInputAction: TextInputAction.done,
              onChanged: (_) => setState(() => _error = null),
              onSubmitted: (_) => _valid && !_loading ? _submit() : null,
              style: FrText.body(size: 15.5, color: FrColors.ink, weight: FontWeight.w600),
              decoration: InputDecoration(
                hintText: _mode == _Mode.login ? 'Password' : (_mode == _Mode.reset ? 'New password, 8+ characters' : 'Password, 8+ characters'),
                prefixIcon: const Icon(Icons.lock_outline_rounded),
                suffixIcon: IconButton(icon: Icon(_hide ? Icons.visibility_outlined : Icons.visibility_off_outlined, color: FrColors.muted), onPressed: () => setState(() => _hide = !_hide)),
              ),
            ),
            if (_mode != _Mode.login && _pw.text.isNotEmpty) ...[
              const SizedBox(height: 10),
              Row(children: [
                for (var i = 0; i < 4; i++) Expanded(child: Container(height: 4, margin: const EdgeInsets.only(right: 5), decoration: BoxDecoration(color: i < _strength ? (_strength < 2 ? const Color(0xFFD7263D) : _strength < 3 ? const Color(0xFFF2A900) : const Color(0xFF12724A)) : FrColors.line, borderRadius: BorderRadius.circular(4)))),
                const SizedBox(width: 6),
                Text(const ['Too short', 'Weak', 'Okay', 'Strong', 'Very strong'][_strength], style: FrText.body(size: 12, color: FrColors.ink, weight: FontWeight.w700)),
              ]),
            ],
            if (_error != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(_error!, style: FrText.body(size: 13, color: const Color(0xFFD7263D), weight: FontWeight.w600))),
            const SizedBox(height: 20),
            PillButton(label: cta, loading: _loading, onPressed: _valid ? _submit : null),
            const SizedBox(height: 8),
            if (_mode == _Mode.login)
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                TextButton(onPressed: () => setState(() => _mode = _Mode.reset), child: const Text('Forgot password?')),
                TextButton(onPressed: _loading ? null : _codeOnly, child: const Text('Email me a code instead')),
              ]),
            if (_mode == _Mode.signup) Padding(padding: const EdgeInsets.only(top: 10), child: Center(child: Text('By creating an account you agree to our Terms and Privacy Policy.', textAlign: TextAlign.center, style: FrText.body(size: 12)))),
          ]),
        ),
      ),
    );
  }
}
