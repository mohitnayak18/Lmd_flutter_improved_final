import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../app/responsive.dart';
import '../app/theme.dart';
import '../data/api.dart';
import '../services/format.dart';
import '../state/app_state.dart';
import '../widgets/payment.dart';
import '../widgets/ui.dart';

/// Checkout: guest details → POST /app/prebook (rate locked) → [FX-Port: accept new price] →
/// payment (PaymentPanel) → POST /app/book (back end verifies payment) → confirmation.
/// The app never decides that a payment succeeded: only /book does.
class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});
  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  late final AppState s = context.read<AppState>();
  late final first = TextEditingController(text: s.user?['firstName'] ?? ''), last = TextEditingController(), email = TextEditingController(text: s.user?['email'] ?? ''), phone = TextEditingController(text: s.user?['phone'] ?? ''), request = TextEditingController();
  Map<String, String?> errors = {};
  Map? pre;
  bool busy = false, booking = false;
  int? left;
  Timer? timer;

  @override
  void dispose() { timer?.cancel(); super.dispose(); }
  Map<String, dynamic> get guest => {'firstName': first.text.trim(), 'lastName': last.text.trim(), 'email': email.text.trim(), 'phone': phone.text.trim(), 'request': request.text.trim()};

  bool validate() {
    final e = <String, String?>{
      'firstName': first.text.trim().isEmpty ? 'Enter the first name' : null,
      'lastName': last.text.trim().isEmpty ? 'Enter the last name' : null,
      'email': RegExp(r'^\S+@\S+\.\S+$').hasMatch(email.text.trim()) ? null : 'Enter a valid email',
      'phone': RegExp(r'^\+?[0-9 ]{8,15}$').hasMatch(phone.text.trim()) ? null : 'Enter a valid mobile number',
    };
    setState(() => errors = e);
    return e.values.every((v) => v == null);
  }

  /// expiresAt is an ISO string from the back end (e.g. 2026-11-21T10:20:00Z).
  int _expiryMs(dynamic v) {
    if (v is num) return v.toInt();
    final d = DateTime.tryParse('$v');
    return (d ?? DateTime.now().add(const Duration(minutes: 10))).millisecondsSinceEpoch;
  }

  void _startTimer(dynamic expiresAt) {
    timer?.cancel();
    final exp = _expiryMs(expiresAt);
    void tick() { if (mounted) setState(() => left = ((exp - DateTime.now().millisecondsSinceEpoch) / 1000).round().clamp(0, 99999)); }
    tick();
    timer = Timer.periodic(const Duration(seconds: 1), (_) => tick());
  }

  Future<void> prebook(Map p) async {
    if (!validate()) return;
    if (s.token == null) { s.update((x) => x.pending = {...p, 'guest': guest}); toast(context, 'Log in to confirm your stay'); context.push('/account?next=/checkout'); return; }
    setState(() => busy = true);
    try {
      final r = await api.prebook({'offerId': p['rate']['offerId'], 'guest': guest}) as Map;
      s.update((x) => x.pending = {...p, 'guest': guest, 'prebook': r});
      setState(() => pre = r);
      _startTimer(r['expiresAt']);
    } on ApiError catch (e) {
      if (mounted) toast(context, e.message);
    } catch (e) { if (mounted) toast(context, '$e'); }
    if (mounted) setState(() => busy = false);
  }

  /// FX-Port: the price changed since the search. /pay and /book answer 409 until the guest accepts.
  Future<void> acceptNewPrice() async {
    setState(() => busy = true);
    try {
      final r = await api.acceptPrice('${pre!['prebookId']}', toNum(pre!['price']) ?? 0) as Map;
      setState(() => pre = {...pre!, 'price': r['price'] ?? pre!['price'], 'priceChanged': false});
    } on ApiError catch (e) {
      if (mounted) toast(context, e.message);
    } catch (e) { if (mounted) toast(context, '$e'); }
    if (mounted) setState(() => busy = false);
  }

  /// Called by PaymentPanel after Cashfree/Nuitee return (a hint) or for pay-at-property.
  Future<void> paid(Map<String, String> params) async {
    final prebookId = params['prebookId'] ?? '${pre?['prebookId']}';
    final method = params['method'] ?? 'cashfree';
    setState(() => booking = true);
    try {
      final b = await api.book(prebookId, method) as Map;
      s.update((x) => x.pending = null);
      if (mounted) context.go('/confirmed/${b['bookingId']}');
    } on ApiError catch (e) {
      if (!mounted) return;
      setState(() => booking = false);
      final msg = e.message.toLowerCase();
      if (e.status == 402) {
        // Payment not confirmed by the payment provider (yet). Do not ask them to pay again.
        _dialog('Payment not received yet', 'We have not received confirmation of your payment. If money was deducted, tap "Check again" in a moment.', retry: () => paid(params));
      } else if (e.status == 409 && msg.contains('payment received')) {
        // Money taken, hotel not confirmed yet. Not a failure, never offer pay-again.
        s.update((x) => x.pending = null);
        toast(context, 'Payment received. We are confirming with the hotel.');
        context.go('/trips');
      } else if (e.status == 409) {
        // Price expired, sold out, or price changed and not accepted.
        _dialog('Please choose again', e.message, onClose: () => setState(() { pre = null; timer?.cancel(); left = null; }));
      } else if (e.status == 404) {
        _dialog('This booking attempt has expired', 'Please select your room again.', onClose: () => context.go('/search'));
      } else {
        _dialog('We couldn’t confirm the booking', '${e.message}\nIf money was deducted it is safe to try again, you will not be charged twice. Reference: $prebookId', retry: () => paid(params));
      }
    } catch (e) {
      if (mounted) {
        setState(() => booking = false);
        _dialog('We couldn’t confirm the booking', 'Check your connection and try again. You will not be charged twice. Reference: $prebookId', retry: () => paid(params));
      }
    }
  }

  void _dialog(String title, String body, {VoidCallback? retry, VoidCallback? onClose}) {
    showDialog(context: context, builder: (dialogCtx) => AlertDialog(title: Text(title), content: Text(body), actions: [
      TextButton(onPressed: () { Navigator.pop(dialogCtx); context.go('/contact'); }, child: const Text('Contact support')),
      if (retry != null) TextButton(onPressed: () { Navigator.pop(dialogCtx); retry(); }, child: const Text('Check again')),
      TextButton(onPressed: () { Navigator.pop(dialogCtx); onClose?.call(); }, child: const Text('Close')),
    ]));
  }

  @override
  Widget build(BuildContext context) {
    final st = context.watch<AppState>();
    final p = st.pending;
    if (p == null) return Scaffold(appBar: topBar(context, 'Checkout'), body: Empty('Nothing to book yet', body: 'Pick a room on any hotel page.', action: Btn('Find stays', small: true, expand: false, onTap: () => context.go('/search'))));
    if (booking) return const Scaffold(body: Empty('Confirming your booking…', body: 'This can take up to a minute. Please don’t close the app.'));
    final rate = p['rate'] as Map;
    // Once the rate is locked, the prebook price is the one that is charged.
    final locked = pre != null && toNum(pre!['price']) != null;
    final total = locked ? toNum(pre!['price'])! : (toNum(rate['price']) ?? 0) * st.nights;
    final cur = locked ? (pre!['currency'] ?? st.currency) : (rate['currency'] ?? st.currency);
    final priceChanged = pre?['priceChanged'] == true;
    final wide = R.wide(context);
    final summary = CardBox(padding: const EdgeInsets.all(12), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Photo(p['hotel']['photo'], height: 84, width: 84, radius: 12), const SizedBox(width: 12),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('${p['hotel']['name']}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
        Text('${p['room']['name']} · ${rate['boardName'] ?? rate['name']}', style: metaStyle()),
        const SizedBox(height: 6), Text('${fmtDate(st.checkin)} → ${fmtDate(st.checkout)}', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
        Text('${st.nights} night${st.nights > 1 ? 's' : ''} · ${st.guestsLabel}', style: metaStyle()),
        const SizedBox(height: 6), Tag(rate['refundable'] == true ? 'Free cancellation till ${rate['freeCancelUntil'] ?? ''}' : 'Non-refundable', color: rate['refundable'] == true ? C.green : C.berryStrong, bg: rate['refundable'] == true ? C.greenTint : C.tint),
      ])),
    ]));
    final form = CardBox(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text('Guest details', style: h2(17)),
      Row(children: [Expanded(child: Field('First name', controller: first, error: errors['firstName'], autofill: const [AutofillHints.givenName])), const SizedBox(width: 10), Expanded(child: Field('Last name', controller: last, error: errors['lastName'], autofill: const [AutofillHints.familyName]))]),
      Field('Email', controller: email, keyboard: TextInputType.emailAddress, hint: 'name@email.com', error: errors['email'], autofill: const [AutofillHints.email]),
      Field('Mobile number', controller: phone, keyboard: TextInputType.phone, hint: '+91 98XXX XXXXX', error: errors['phone'], autofill: const [AutofillHints.telephoneNumber]),
      Field('Special request (optional)', controller: request, hint: 'Late check-in, extra pillow'),
      const SizedBox(height: 8), Text('Booking details come to your email and phone.', style: metaStyle()),
    ]));
    final price = CardBox(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text('Price details', style: h2(17)), const SizedBox(height: 8),
      Row(children: [Expanded(child: Text('${p['room']['name']}, ${st.nights} night${st.nights > 1 ? 's' : ''}', style: const TextStyle(color: C.ink2))), Text(money(total, cur))]),
      const Divider(height: 20),
      Row(children: [const Expanded(child: Text('Total', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16))), Text(money(total, cur), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 20))]),
      const SizedBox(height: 6), Text('True last minute price. Nothing added at payment.', style: metaStyle()),
    ]));

    Widget payBody;
    if (pre == null) {
      payBody = Text('Enter guest details and tap Continue to open the secure payment form.', style: metaStyle(14));
    } else if (left == 0) {
      payBody = Text('The hold has ended. Tap Continue again to lock a new price.', style: metaStyle(14));
    } else if (priceChanged) {
      payBody = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('The hotel’s price changed. The new total is ${money(total, cur)}.', style: const TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 10),
        Btn('Accept new price', busy: busy, onTap: acceptNewPrice),
      ]);
    } else {
      payBody = PaymentPanel(prebook: pre!, guest: guest, onPaid: paid);
    }
    final pay = CardBox(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const Row(children: [Icon(Icons.lock_outline, color: C.green, size: 19), SizedBox(width: 8), Text('Payment', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800))]),
      const SizedBox(height: 10),
      payBody,
    ]));
    final timerBar = left == null ? const SizedBox() : Container(margin: const EdgeInsets.only(bottom: 12), padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: const Color(0xFFFEF3E2), borderRadius: BorderRadius.circular(14)), child: Row(children: [
      Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4), decoration: BoxDecoration(color: C.ink, borderRadius: BorderRadius.circular(8)), child: Text('${left! ~/ 60}:${(left! % 60).toString().padLeft(2, '0')}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800))),
      const SizedBox(width: 10), Expanded(child: Text(left! > 0 ? 'Your room and price are held while you pay.' : 'The hold has ended. Tap Continue again to lock a new price.', style: const TextStyle(fontSize: 13))),
    ]));
    return Scaffold(
      appBar: topBar(context, 'Confirm your stay'),
      body: MaxWidth(max: 1000, child: ListView(padding: const EdgeInsets.all(16), children: [
        timerBar,
        if (wide) Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(flex: 3, child: Column(children: [form, const SizedBox(height: 12), pay])), const SizedBox(width: 16), Expanded(flex: 2, child: Column(children: [summary, const SizedBox(height: 12), price]))])
        else ...[summary, const SizedBox(height: 12), form, const SizedBox(height: 12), price, const SizedBox(height: 12), pay],
        const SizedBox(height: 14),
        Text('By booking you agree to the hotel’s house rules, the cancellation policy and our Terms.', style: metaStyle()),
        const SizedBox(height: 90),
      ])),
      bottomNavigationBar: pre != null && (left ?? 1) > 0 ? null : SafeArea(child: Container(padding: const EdgeInsets.fromLTRB(16, 10, 16, 10), decoration: const BoxDecoration(color: Colors.white, border: Border(top: BorderSide(color: C.border))), child: Row(children: [
        Expanded(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [Text(money(total, cur), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)), Text('Total · secure payment', style: metaStyle(12))])),
        SizedBox(width: 160, child: Btn('Continue', busy: busy, onTap: () { setState(() { pre = null; timer?.cancel(); left = null; }); prebook(p); })),
      ]))),
    );
  }
}

/// Shown right after /book. CONFIRMED, PROCESSING (FX-Port confirms 4-14 s later: polled every 3 s
/// for about 2 minutes) or FAILED (the back end refunds).
class ConfirmedScreen extends StatefulWidget {
  const ConfirmedScreen({super.key, required this.id});
  final String id;
  @override
  State<ConfirmedScreen> createState() => _ConfirmedScreenState();
}

class _ConfirmedScreenState extends State<ConfirmedScreen> {
  Map? b;
  String? err;
  Timer? _poll;
  int _tries = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() { _poll?.cancel(); super.dispose(); }

  Future<void> _load() async {
    try {
      final r = await api.booking(widget.id) as Map;
      if (!mounted) return;
      setState(() => b = r);
      if (r['status'] == 'PROCESSING') _startPoll();
    } catch (e) {
      if (mounted) setState(() => err = '$e');
    }
  }

  void _startPoll() {
    _poll?.cancel();
    _poll = Timer.periodic(const Duration(seconds: 3), (t) async {
      if (++_tries > 40) return t.cancel();
      try {
        final r = await api.booking(widget.id) as Map;
        if (!mounted) return t.cancel();
        setState(() => b = r);
        if (r['status'] != 'PROCESSING') t.cancel();
      } catch (_) {/* keep polling */}
    });
  }

  @override
  Widget build(BuildContext context) {
    final status = '${b?['status'] ?? 'PROCESSING'}';
    final processing = status == 'PROCESSING';
    final failed = status == 'FAILED' || status == 'CANCELLED';
    final payAtHotel = b?['payAtHotel'] == true;
    final voucher = b?['voucherUrl'] as String?;
    final icon = failed ? Icons.error_outline : processing ? Icons.hourglass_top_rounded : Icons.check_rounded;
    final iconColor = failed ? C.berryStrong : processing ? C.ink : C.green;
    final title = failed ? 'Booking not completed' : processing ? 'Confirming with the hotel' : 'Booking confirmed';
    return Scaffold(body: MaxWidth(max: 640, child: ListView(padding: EdgeInsets.fromLTRB(16, MediaQuery.paddingOf(context).top + 24, 16, 24), children: [
      Container(width: 72, height: 72, alignment: Alignment.center, decoration: BoxDecoration(color: failed ? C.tint : C.greenTint, shape: BoxShape.circle), child: Icon(icon, color: iconColor, size: 40)),
      const SizedBox(height: 14), Text(title, textAlign: TextAlign.center, style: display(26)),
      Text('Booking ID ${widget.id}', textAlign: TextAlign.center, style: metaStyle(14)),
      if (processing) ...[const SizedBox(height: 8), Text('Your payment is safe. This usually takes a few seconds. You can also check My trips later.', textAlign: TextAlign.center, style: metaStyle(13)), const SizedBox(height: 8), const Center(child: SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5)))],
      if (failed && status == 'FAILED') ...[const SizedBox(height: 8), Text('If you paid online, you will be refunded.', textAlign: TextAlign.center, style: metaStyle(14))],
      if (err != null && b == null) ...[const SizedBox(height: 8), Text(err!, textAlign: TextAlign.center, style: metaStyle(13))],
      const SizedBox(height: 18),
      if (b != null) CardBox(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('${b!['hotel']?['name'] ?? ''}', style: h2(17)),
        Text('${b!['room']?['name'] ?? ''}', style: metaStyle(14)),
        const Divider(height: 22),
        Text('${fmtDate(b!['dates']?['checkin'] ?? todayIso())} → ${fmtDate(b!['dates']?['checkout'] ?? todayIso())}', style: const TextStyle(fontWeight: FontWeight.w700)),
        if (b!['hotel']?['checkIn'] != null) Text('Check-in from ${b!['hotel']['checkIn']}', style: metaStyle()),
        const SizedBox(height: 6), Text('Guest: ${b!['guest']?['firstName'] ?? ''} ${b!['guest']?['lastName'] ?? ''}', style: metaStyle(14)),
        // Pay at property: no "Paid" label, the guest pays at check-in.
        if (payAtHotel) Text('Pay at property: ${money(toNum(b!['price']), b!['currency'])} due at check-in', style: const TextStyle(fontWeight: FontWeight.w700))
        else Text('Paid: ${money(toNum(b!['price']), b!['currency'])}', style: const TextStyle(fontWeight: FontWeight.w700)),
      ])),
      if (!processing && !failed) ...[
        const SizedBox(height: 14),
        Text('Show your booking ID and a government photo ID at check-in. Details are also on your email and phone.', textAlign: TextAlign.center, style: metaStyle(13)),
      ],
      const SizedBox(height: 18),
      if (voucher != null && voucher.isNotEmpty) ...[Btn('Open voucher', icon: Icons.description_outlined, onTap: () => launchUrl(Uri.parse(voucher), mode: LaunchMode.externalApplication)), const SizedBox(height: 10)],
      if (failed) ...[Btn('Contact support', onTap: () => context.go('/contact')), const SizedBox(height: 10)],
      Btn('View in Trips', ghost: voucher != null || failed, onTap: () => context.go('/trips/${widget.id}')),
      const SizedBox(height: 10),
      Btn('Back to home', ghost: true, onTap: () => context.go('/')),
    ])));
  }
}