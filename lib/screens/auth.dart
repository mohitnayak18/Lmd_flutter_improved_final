import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../app/config.dart';
import '../app/responsive.dart';
import '../app/theme.dart';
import '../data/api.dart';
import '../state/app_state.dart';
import '../widgets/ui.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
/// Sign in · Sign up · OTP verification · Forgot password · Edit profile (phone, tablet, desktop).
/// Back end: /auth/signin, /auth/signup(+/verify), /auth/otp, /auth/verify, /auth/resend, /auth/forgot, /auth/reset, /me.

final _email = RegExp(r'^\S+@\S+\.\S+$'), _phone = RegExp(r'^\+?[0-9 ]{10,15}$');
bool okId(String v) => _email.hasMatch(v.trim()) || _phone.hasMatch(v.trim());
bool okPhone(String v) => _phone.hasMatch(v.trim());
/// Same rule as the back end's registerSchema: upper, lower, digit, special (@$!%*?&), 8+.
bool okPass(String v) => RegExp(r'^(?=.*[a-z])(?=.*[A-Z])(?=.*\d)(?=.*[@$!%*?&])[A-Za-z\d@$!%*?&]{8,}$').hasMatch(v);
const passRule = '8+ characters with upper and lower case, a number and one of @\$!%*?&';
String msg(Object e) => '$e'.replaceFirst('Exception: ', '');

/// Back end shapes: login {user:{…,token}}, verify-otp {data:{…}, token}, /app/auth/verify {token, user}.
void signedIn(BuildContext context, Map r, String hello) {
  final user = Map<String, dynamic>.from(r['user'] ?? r['data'] ?? {});
  final token = r['token'] ?? user['token'];
  if (token == null) { toast(context, 'Could not sign you in. Please try again.'); return; }
  context.read<AppState>().update((s) {
    s.token = '$token';
    s.user = user;
  });
  toast(context, hello);
  final next = GoRouterState.of(context).uri.queryParameters['next'];
  context.go(next != null && next.startsWith('/') ? next : '/trips');
}
String keepNext(BuildContext context, String path) {
  final n = GoRouterState.of(context).uri.queryParameters['next'];
  return n == null ? path : '$path${path.contains('?') ? '&' : '?'}next=${Uri.encodeComponent(n)}';
}

/// White page with back bar, big heading with red accent, then the form (max 480 wide on tablet/desktop).
class AuthShell extends StatelessWidget {
  const AuthShell({super.key, required this.title, required this.accent, this.sub, required this.children});
  final String title, accent; final String? sub; final List<Widget> children;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: topBar(context, ''),
    body: SafeArea(top: false, child: SingleChildScrollView(child: MaxWidth(max: 480, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      PageHead([('$title ', false), (accent, true)], sub: sub),
      Padding(padding: const EdgeInsets.fromLTRB(20, 0, 20, 40), child: AutofillGroup(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children))),
    ])))),
  );
}

/// "Continue with Google": Google account picker inside the app → ID token → POST /auth/customer/google-app.
class GoogleButton extends StatefulWidget {
  const GoogleButton({super.key});
  @override
  State<GoogleButton> createState() => _GoogleButtonState();
}
class _GoogleButtonState extends State<GoogleButton> {
  bool busy = false;

  /// Decode the JWT payload (no signature check) to see aud / iss / email in the log.
  Map<String, dynamic> _jwt(String t) {
    try {
      final p = t.split('.')[1];
      return Map<String, dynamic>.from(jsonDecode(utf8.decode(base64Url.decode(base64Url.normalize(p)))));
    } catch (e) {
      return {'decodeError': '$e'};
    }
  }

  Future<void> go() async {
    setState(() => busy = true);
    String step = 'init';
    try {

    step = '1-create';
      debugPrint('[GS] 1 serverClientId="${Config.googleWebClientId}" kIsWeb=$kIsWeb');
      final g = GoogleSignIn(
        clientId: kIsWeb ? Config.googleWebClientId : null,
        serverClientId: Config.googleWebClientId.isEmpty ? null : Config.googleWebClientId,
        scopes: const ['email', 'profile'],
      );

      step = '2-signOut';
      try { await g.signOut(); } catch (e) { debugPrint('[GS] 2 signOut ignored: $e'); }

      step = '3-signIn';
      final acc = await g.signIn();
      if (acc == null) {
        debugPrint('[GS] 3 picker closed / cancelled');
        if (mounted) setState(() => busy = false);
        return;
      }
      debugPrint('[GS] 3 OK email=${acc.email} id=${acc.id}');

      step = '4-idToken';
      final auth = await acc.authentication;
      final idToken = auth.idToken;
      debugPrint('[GS] 4 idToken=${idToken == null ? "NULL" : "len ${idToken.length}"} accessToken=${auth.accessToken == null ? "NULL" : "ok"}');
      if (idToken == null) throw Exception('Missing idToken (serverClientId not applied or not a Web client)');
      final pl = _jwt(idToken);
      debugPrint('[GS] 4 jwt aud=${pl['aud']} azp=${pl['azp']} iss=${pl['iss']} email=${pl['email']}');

      step = '5-backend';
      debugPrint('[GS] 5 calling backend google-app');
      final r = await api.google(idToken) as Map;
      debugPrint('[GS] 5 backend response: $r');

      step = '6-signedIn';
      if (mounted) signedIn(context, r, 'Welcome, ${acc.displayName?.split(' ').first ?? 'back'}');
      debugPrint('[GS] 6 DONE');
    } on PlatformException catch (e, st) {
      debugPrint('[GS] FAILED at step $step (PlatformException) code=${e.code} message=${e.message} details=${e.details}\n$st');
      if (mounted) toast(context, '[$step] ${e.code}: ${e.message}');
    } catch (e, st) {
      debugPrint('[GS] FAILED at step $step (${e.runtimeType}) $e\n$st');
      if (mounted) toast(context, '[$step] ${msg(e)}');
    }
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) =>
      Btn('Continue with Google', ghost: true, busy: busy, leading: const GoogleLogo(), onTap: go);
}

class PassField extends StatefulWidget {
  const PassField(this.label, {super.key, required this.controller, this.hint, this.newPass = false});
  final String label; final TextEditingController controller; final String? hint; final bool newPass;
  @override
  State<PassField> createState() => _PassFieldState();
}
class _PassFieldState extends State<PassField> {
  bool show = false;
  @override
  Widget build(BuildContext context) => Padding(padding: const EdgeInsets.only(top: 12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text(widget.label, style: lato(size: 12.5, weight: FontWeight.w700, color: C.meta)), const SizedBox(height: 6),
    TextField(controller: widget.controller, obscureText: !show, autofillHints: [widget.newPass ? AutofillHints.newPassword : AutofillHints.password],
        decoration: InputDecoration(helperText: widget.hint, suffixIcon: IconButton(tooltip: show ? 'Hide password' : 'Show password', icon: Icon(show ? Icons.visibility_off_outlined : Icons.visibility_outlined), onPressed: () => setState(() => show = !show)))),
  ]));
}

Widget errText(String? e) => e == null ? const SizedBox() : Padding(padding: const EdgeInsets.only(top: 8), child: Text(e, style: const TextStyle(color: C.berryStrong, fontSize: 13)));
Widget orLine() => Padding(padding: const EdgeInsets.symmetric(vertical: 16), child: Row(children: [
  const Expanded(child: Divider()), Padding(padding: const EdgeInsets.symmetric(horizontal: 10), child: Text('OR', style: metaStyle(12))), const Expanded(child: Divider()),
]));
Widget linkRow(BuildContext c, String text, String link, String to) => Padding(padding: const EdgeInsets.only(top: 14), child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
  Text(text, style: metaStyle(14)), TextButton(onPressed: () => c.go(keepNext(c, to)), child: Text(link, style: lato(size: 14, color: C.red, weight: FontWeight.w800))),
]));
Widget legal(BuildContext c) => Padding(padding: const EdgeInsets.only(top: 10), child: Wrap(alignment: WrapAlignment.center, crossAxisAlignment: WrapCrossAlignment.center, children: [
  Text('By continuing you agree to our ', style: metaStyle(12)),
  InkWell(onTap: () => c.push('/policy/terms'), child: Text('Terms', style: metaStyle(12).copyWith(color: C.berryStrong))),
  Text(' and ', style: metaStyle(12)),
  InkWell(onTap: () => c.push('/policy/privacy'), child: Text('Privacy policy', style: metaStyle(12).copyWith(color: C.berryStrong))),
]));

// ---------------- OTP boxes (sign up, OTP login, forgot password, change mobile) ----------------
class OtpBoxes extends StatefulWidget {
  const OtpBoxes({super.key, required this.to, required this.onDone, required this.onResend, this.busy = false, this.error, this.length = 6});
  final String to; final Future<void> Function(String code) onDone; final Future<void> Function() onResend; final bool busy; final String? error; final int length;
  @override
  State<OtpBoxes> createState() => _OtpBoxesState();
}
class _OtpBoxesState extends State<OtpBoxes> {
  final c = TextEditingController(); final f = FocusNode(); Timer? t; int left = 30;
  @override
  void initState() { super.initState(); _tick(); WidgetsBinding.instance.addPostFrameCallback((_) => f.requestFocus()); }
  void _tick() { left = 30; t?.cancel(); t = Timer.periodic(const Duration(seconds: 1), (x) { if (left <= 1) x.cancel(); if (mounted) setState(() => left--); }); }
  @override
  void dispose() { t?.cancel(); c.dispose(); f.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) {
    final code = c.text;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text.rich(TextSpan(style: metaStyle(14), children: [TextSpan(text: 'Enter the ${widget.length}-digit code sent to '), TextSpan(text: widget.to, style: const TextStyle(fontWeight: FontWeight.w700, color: C.ink))])),
      const SizedBox(height: 14),
      // One hidden field (works with SMS autofill + paste); boxes only show the digits.
      Stack(children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          for (var i = 0; i < widget.length; i++)
            Container(width: 46, height: 54, alignment: Alignment.center,
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(width: 1.5, color: i == code.length && f.hasFocus ? C.berry : (i < code.length ? C.ink : const Color(0xFFC9CED8)))),
                child: Text(i < code.length ? code[i] : '', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800))),
        ]),
        Positioned.fill(child: Opacity(opacity: 0, child: TextField(
          controller: c, focusNode: f, autofocus: true, keyboardType: TextInputType.number, autofillHints: const [AutofillHints.oneTimeCode],
          inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(widget.length)],
          onChanged: (v) { setState(() {}); if (v.length == widget.length) widget.onDone(v); },
        ))),
      ]),
      const SizedBox(height: 16),
      Btn('Verify', busy: widget.busy, onTap: code.length == widget.length ? () => widget.onDone(code) : null),
      errText(widget.error),
      const SizedBox(height: 10),
      Center(child: left > 0
          ? Text('Resend code in 0:${left.toString().padLeft(2, '0')}', style: metaStyle(13))
          : TextButton(onPressed: () async { await widget.onResend(); c.clear(); _tick(); if (context.mounted) toast(context, 'New code sent'); }, child: const Text('Resend code'))),
    ]);
  }
}

// ---------------- Sign in ----------------
class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key});
  @override
  State<SignInScreen> createState() => _SignInState();
}
class _SignInState extends State<SignInScreen> {
  final id = TextEditingController(), pw = TextEditingController(); bool busy = false; String? err;
  Future<void> go() async {
    if (!okId(id.text)) return setState(() => err = 'Enter a valid mobile number or email');
    if (pw.text.isEmpty) return setState(() => err = 'Enter your password');
    setState(() { err = null; busy = true; });
    try { final r = await api.signIn(id.text.trim(), pw.text) as Map; if (mounted) signedIn(context, r, 'Welcome back'); } catch (e) { setState(() => err = msg(e)); }
    if (mounted) setState(() => busy = false);
  }
  @override
  Widget build(BuildContext context) => AuthShell(title: 'Welcome', accent: 'back', sub: 'Sign in to book faster and see your trips.', children: [
    const GoogleButton(),
    orLine(),
    Field('Mobile number or email', controller: id, hint: 'name@email.com', keyboard: TextInputType.emailAddress, autofill: const [AutofillHints.username]),
    PassField('Password', controller: pw),
    Align(alignment: Alignment.centerRight, child: TextButton(onPressed: () => context.push(keepNext(context, '/forgot-password')), child: const Text('Forgot password?'))),
    errText(err), const SizedBox(height: 6),
    Btn('Sign in', busy: busy, onTap: go),
    if (Config.otpLogin) ...[orLine(), Btn('Sign in with OTP', ghost: true, icon: Icons.sms_outlined, onTap: () => context.push(keepNext(context, '/verify')))],
    linkRow(context, 'New here?', 'Create account', '/signup'),
    legal(context),
  ]);
}

// ---------------- Sign up (form → OTP) ----------------
class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});
  @override
  State<SignUpScreen> createState() => _SignUpState();
}
class _SignUpState extends State<SignUpScreen> {
  final fn = TextEditingController(), ln = TextEditingController(), ph = TextEditingController(), em = TextEditingController(), pw = TextEditingController();
  bool busy = false, otp = false; String? err; String userId = '';
  Future<void> send() async {
    // Mirrors the back end's registerSchema: names 2+ chars, email required, strong password.
    if (fn.text.trim().length < 2) return setState(() => err = 'Enter your first name');
    if (ln.text.trim().length < 2) return setState(() => err = 'Enter your last name');
    if (!okPhone(ph.text)) return setState(() => err = 'Enter a valid mobile number');
    if (!_email.hasMatch(em.text.trim())) return setState(() => err = 'Enter a valid email');
    if (!okPass(pw.text)) return setState(() => err = 'Password needs $passRule');
    setState(() { err = null; busy = true; });
    try {
      final r = await api.signUp({'firstName': fn.text.trim(), 'lastName': ln.text.trim(), 'phone': ph.text.replaceAll(' ', ''), 'email': em.text.trim(), 'password': pw.text}) as Map;
      userId = '${r['data']?['userId'] ?? ''}';
      setState(() => otp = true);
    } catch (e) { setState(() => err = msg(e)); }
    if (mounted) setState(() => busy = false);
  }
  Future<void> verify(String code) async {
    setState(() { err = null; busy = true; });
    try { final r = await api.verifyCustomerOtp(userId, code) as Map; if (mounted) signedIn(context, r, 'Account created. Welcome!'); } catch (e) { setState(() => err = msg(e)); }
    if (mounted) setState(() => busy = false);
  }
  @override
  Widget build(BuildContext context) {
    if (otp) {
      return AuthShell(title: 'Verify your', accent: 'mobile', children: [
        OtpBoxes(to: ph.text.trim(), busy: busy, error: err, onDone: verify, onResend: () => api.resendCustomerOtp(userId)),
        TextButton(onPressed: () => setState(() => otp = false), child: const Text('Change details')),
      ]);
    }
    final wide = !R.phone(context) || MediaQuery.sizeOf(context).width > 360;
    final names = [Expanded(child: Field('First name', controller: fn, autofill: const [AutofillHints.givenName])), const SizedBox(width: 10), Expanded(child: Field('Last name', controller: ln, autofill: const [AutofillHints.familyName]))];
    return AuthShell(title: 'Create your', accent: 'account', sub: 'Takes 30 seconds.', children: [
      const GoogleButton(),
      orLine(),
      if (wide) Row(crossAxisAlignment: CrossAxisAlignment.start, children: names) else ...[Field('First name', controller: fn), Field('Last name', controller: ln)],
      Field('Mobile number', controller: ph, hint: '+91 98XXX XXXXX', keyboard: TextInputType.phone, autofill: const [AutofillHints.telephoneNumber]),
      Field('Email', controller: em, hint: 'name@email.com', keyboard: TextInputType.emailAddress, autofill: const [AutofillHints.email]),
      PassField('Create password', controller: pw, newPass: true, hint: passRule),
      errText(err), const SizedBox(height: 14),
      Btn('Continue', busy: busy, onTap: send),
      linkRow(context, 'Have an account?', 'Sign in', '/signin'),
      legal(context),
    ]);
  }
}

// ---------------- OTP sign in ----------------
class OtpLoginScreen extends StatefulWidget {
  const OtpLoginScreen({super.key});
  @override
  State<OtpLoginScreen> createState() => _OtpLoginState();
}
class _OtpLoginState extends State<OtpLoginScreen> {
  final to = TextEditingController(); bool sent = false, busy = false; String? err;
  Future<void> start() async {
    if (!okId(to.text)) return setState(() => err = 'Enter a valid email');
    setState(() { err = null; busy = true; });
    try { await api.otpStart(to.text.trim()); setState(() => sent = true); } catch (e) { setState(() => err = msg(e)); }
    if (mounted) setState(() => busy = false);
  }
  Future<void> verify(String code) async {
    setState(() { err = null; busy = true; });
    try { final r = await api.otpVerify(to.text.trim(), code) as Map; if (mounted) signedIn(context, r, 'Welcome!'); } catch (e) { setState(() => err = msg(e)); }
    if (mounted) setState(() => busy = false);
  }
  @override
  Widget build(BuildContext context) => AuthShell(title: 'OTP', accent: 'verification', sub: sent ? null : 'We send a one-time code. No password needed.', children: [
    if (!sent) ...[
      Field('email', controller: to, hint: 'name@email.com', keyboard: TextInputType.emailAddress, autofill: const [AutofillHints.username]),
      errText(err), const SizedBox(height: 14), Btn('Get code', busy: busy, onTap: start),
    ] else ...[
      OtpBoxes(to: to.text.trim(), busy: busy, error: err, onDone: verify, onResend: () => api.otpStart(to.text.trim())),
      TextButton(onPressed: () => setState(() => sent = false), child: const Text('Change number or email')),
    ],
    legal(context),
  ]);
}

// ---------------- Forgot password (id → OTP → new password) ----------------
class ForgotScreen extends StatefulWidget {
  const ForgotScreen({super.key});
  @override
  State<ForgotScreen> createState() => _ForgotState();
}
class _ForgotState extends State<ForgotScreen> {
  final id = TextEditingController(), pw = TextEditingController(), pw2 = TextEditingController();
  String step = 'id', userId = ''; bool busy = false; String? err;
  Future<void> send() async {
    if (!okId(id.text)) return setState(() => err = 'Enter a valid mobile number or email');
    setState(() { err = null; busy = true; });
    try {
      final r = await api.forgot(id.text.trim()) as Map;
      userId = '${r['data']?['userId'] ?? ''}';
      setState(() => step = 'otp');
    } catch (e) { setState(() => err = msg(e)); }
    if (mounted) setState(() => busy = false);
  }
  // Same order as the website: verify the code, then set the password, then sign in with it.
  Future<void> check(String code) async {
    setState(() { err = null; busy = true; });
    try { await api.verifyCustomerOtp(userId, code); setState(() => step = 'new'); } catch (e) { setState(() => err = msg(e)); }
    if (mounted) setState(() => busy = false);
  }
  Future<void> save() async {
    if (!okPass(pw.text)) return setState(() => err = 'Password needs $passRule');
    if (pw.text != pw2.text) return setState(() => err = 'Passwords do not match');
    setState(() { err = null; busy = true; });
    try {
      await api.reset(userId, pw.text);
      final r = await api.signIn(id.text.trim(), pw.text) as Map;
      if (mounted) signedIn(context, r, 'Password changed');
    } catch (e) { setState(() => err = msg(e)); }
    if (mounted) setState(() => busy = false);
  }
  @override
  Widget build(BuildContext context) {
    if (step == 'otp') {
      return AuthShell(title: 'Check your', accent: 'code', children: [
        OtpBoxes(to: id.text.trim(), busy: busy, error: err, onDone: check, onResend: () => api.resendCustomerOtp(userId)),
      ]);
    }
    if (step == 'new') {
      return AuthShell(title: 'New', accent: 'password', children: [
        PassField('New password', controller: pw, newPass: true, hint: passRule),
        PassField('Confirm new password', controller: pw2, newPass: true),
        errText(err), const SizedBox(height: 14), Btn('Save and sign in', busy: busy, onTap: save),
      ]);
    }
    return AuthShell(title: 'Forgot', accent: 'password?', sub: "Enter your mobile or email. We'll send a code to reset it.", children: [
      Field('email', controller: id, keyboard: TextInputType.emailAddress, autofill: const [AutofillHints.username]),
      errText(err), const SizedBox(height: 14), Btn('Send code', busy: busy, onTap: send),
      linkRow(context, 'Remembered it?', 'Sign in', '/signin'),
    ]);
  }
}

// ---------------- Edit profile ----------------
class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});
  @override
  State<EditProfileScreen> createState() => _EditProfileState();
}
class _EditProfileState extends State<EditProfileScreen> {
  final fn = TextEditingController(), ln = TextEditingController(), em = TextEditingController(), ph = TextEditingController(), cur = TextEditingController(), npw = TextEditingController();
  Map? me; bool busy = false, phoneOtp = false, pwOpen = false; String? err;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final s = context.read<AppState>();
      if (s.token == null) { context.go('/signin?next=/profile'); return; }
      Map u; try { u = await api.me() as Map; } catch (_) { u = s.user ?? {}; }
      if (!mounted) return;
      setState(() { me = u; fn.text = '${u['firstName'] ?? ''}'; ln.text = '${u['lastName'] ?? ''}'; em.text = '${u['email'] ?? ''}'; ph.text = '${u['phone'] ?? ''}'; });
    });
  }
  void _apply(Map u) { me = u; context.read<AppState>().update((s) => s.user = Map<String, dynamic>.from(u)); }
  Future<void> save() async {
    if (fn.text.trim().isEmpty) return setState(() => err = 'First name is required');
    setState(() { err = null; busy = true; });
    try { final u = await api.updateMe({'firstName': fn.text.trim(), 'lastName': ln.text.trim(), 'email': em.text.trim()}) as Map; _apply(u); if (mounted) toast(context, 'Profile saved'); } catch (e) { setState(() => err = msg(e)); }
    if (mounted) setState(() => busy = false);
  }
  @override
  Widget build(BuildContext context) {
    if (me == null) return Scaffold(appBar: topBar(context, 'Edit profile'), body: const Center(child: CircularProgressIndicator()));
    final initials = '${fn.text.isNotEmpty ? fn.text[0] : ''}${ln.text.isNotEmpty ? ln.text[0] : ''}'.toUpperCase();
    final section = (List<Widget> c) => Padding(padding: const EdgeInsets.only(top: 12), child: CardBox(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: c)));
    return Scaffold(
      appBar: topBar(context, 'Edit profile'),
      body: MaxWidth(max: 560, child: ListView(padding: EdgeInsets.fromLTRB(R.pad(context), 8, R.pad(context), 110), children: [
        Center(child: Container(width: 84, height: 84, alignment: Alignment.center, decoration: const BoxDecoration(shape: BoxShape.circle, color: C.red),
            child: Text(initials.isEmpty ? 'G' : initials, style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w800)))),
        Padding(padding: const EdgeInsets.only(top: 8), child: Center(child: Text('${me!['contact'] ?? ''}', style: metaStyle()))),
        section([
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: Field('First name', controller: fn, autofill: const [AutofillHints.givenName])), const SizedBox(width: 10), Expanded(child: Field('Last name', controller: ln, autofill: const [AutofillHints.familyName]))]),
          Field('Email', controller: em, keyboard: TextInputType.emailAddress, autofill: const [AutofillHints.email]),
          errText(err), const SizedBox(height: 14), Btn('Save changes', busy: busy, onTap: save),
        ]),
        section([
          Text('Mobile number', style: display(17)),
          if (phoneOtp) Padding(padding: const EdgeInsets.only(top: 10), child: OtpBoxes(to: ph.text.trim(),
              onDone: (c) async { try { final u = await api.phoneVerify(ph.text.trim(), c) as Map; setState(() { _apply(u); phoneOtp = false; }); if (context.mounted) toast(context, 'Mobile updated'); } catch (e) { if (context.mounted) toast(context, msg(e)); } },
              onResend: () => api.phoneStart(ph.text.trim())))
          else ...[
            Field('Mobile', controller: ph, keyboard: TextInputType.phone, autofill: const [AutofillHints.telephoneNumber]),
            const SizedBox(height: 12),
            Btn('Verify new number', ghost: true, onTap: () async {
              if (!okPhone(ph.text) || ph.text.trim() == '${me!['phone']}') return toast(context, 'Enter a new mobile number');
              try { await api.phoneStart(ph.text.trim()); setState(() => phoneOtp = true); } catch (e) { if (context.mounted) toast(context, msg(e)); }
            }),
          ],
        ]),
        section([
          Align(alignment: Alignment.centerLeft, child: TextButton(onPressed: () => setState(() => pwOpen = !pwOpen), child: Text(pwOpen ? 'Cancel' : 'Change password'))),
          if (pwOpen) ...[
            PassField('Current password (empty if never set)', controller: cur),
            PassField('New password', controller: npw, newPass: true, hint: passRule),
            const SizedBox(height: 12),
            Btn('Update password', onTap: () async {
              if (!okPass(npw.text)) return toast(context, 'Password needs $passRule');
              try { await api.changePassword(cur.text, npw.text); setState(() { pwOpen = false; cur.clear(); npw.clear(); }); if (context.mounted) toast(context, 'Password changed'); } catch (e) { if (context.mounted) toast(context, msg(e)); }
            }),
          ],
        ]),
        const SizedBox(height: 16),
        Btn('Log out', ghost: true, icon: Icons.logout, onTap: () { api.logout().catchError((_) {}); context.read<AppState>().update((s) { s.token = null; s.user = null; }); toast(context, 'Logged out'); context.go('/'); }),
      ])),
    );
  }
}