import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../app/config.dart';
import '../app/responsive.dart';
import '../app/theme.dart';
import '../data/api.dart';
import '../services/format.dart';
import '../state/app_state.dart';
import '../widgets/triplanner.dart';
import '../widgets/ui.dart';
import 'auth.dart' show GoogleButton;

/// My trips, one booking (manage: edit guest name, cancel with refund steps, directions, share), and login with OTP.
/// Booking status values from the back end: CONFIRMED, PROCESSING, FAILED, CANCELLED.

Widget statusTag(dynamic status) {
  switch ('$status') {
    case 'CANCELLED':
      return Tag('Cancelled', color: C.red, bg: C.redTint);
    case 'FAILED':
      return Tag('Not completed', color: C.berryStrong, bg: C.tint);
    case 'PROCESSING':
      return Tag('In progress', color: C.amber, bg: C.sand);
    default:
      return Tag('Confirmed', color: C.green, bg: C.greenTint);
  }
}

class TripsScreen extends StatefulWidget {
  const TripsScreen({super.key});
  @override
  State<TripsScreen> createState() => _TripsScreenState();
}

class _TripsScreenState extends State<TripsScreen> {
  List? list; String? err; int tab = 0;
  @override
  void initState() { super.initState(); load(); }
  Future<void> load() async { try { final r = await api.bookings(); setState(() => list = r as List); } catch (e) { setState(() { err = '$e'; list = []; }); } }
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final up = (list ?? []).where((b) => b['status'] != 'CANCELLED' && b['status'] != 'FAILED' && '${b['dates']?['checkout'] ?? '9999'}'.compareTo(todayIso()) >= 0).toList();
    final past = (list ?? []).where((b) => !up.contains(b)).toList();
    Widget card(Map b) => CardBox(margin: const EdgeInsets.only(bottom: 12), padding: const EdgeInsets.all(12), onTap: () => context.push('/trips/${b['bookingId']}'), child: Row(children: [
      Photo(b['hotel']?['photo'], height: 72, width: 72, radius: 12), const SizedBox(width: 12),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('${b['hotel']?['name'] ?? 'Your stay'}', style: lato(size: 15, weight: FontWeight.w900)),
        Text('${b['dates'] != null ? '${fmtShort(b['dates']['checkin'])} → ${fmtShort(b['dates']['checkout'])}' : ''} · ${b['bookingId']}', style: metaStyle()),
        const SizedBox(height: 4), statusTag(b['status']),
      ])),
      const Icon(Icons.chevron_right),
    ]));
    final done = past.where((b) => b['status'] != 'CANCELLED' && b['status'] != 'FAILED').toList();
    final cancelled = past.where((b) => b['status'] == 'CANCELLED' || b['status'] == 'FAILED').toList();
    final shown = [up, done, cancelled][tab];
    return Scaffold(appBar: topBar(context, 'Trips', sub: 'Your bookings', onBack: () => context.go('/')), body: RefreshIndicator(onRefresh: load, child: MaxWidth(max: 860, child: ListView(padding: const EdgeInsets.fromLTRB(16, 14, 16, 130), children: [
      if (s.token == null && !(list?.isNotEmpty ?? false)) Padding(padding: const EdgeInsets.only(bottom: 12), child: RedCard(margin: EdgeInsets.zero, child: Row(children: [Expanded(child: Text('Sign in to see bookings from any device.', style: lato(size: 14.5, weight: FontWeight.w700))), const SizedBox(width: 8), GoBtn('Sign in', onTap: () => context.go('/account'))]))),
      Row(children: [for (final (i, l, n) in [(0, 'Upcoming', up.length), (1, 'Completed', done.length), (2, 'Cancelled', cancelled.length)]) Padding(padding: const EdgeInsets.only(right: 6), child: Pill('$l${n > 0 ? ' · $n' : ''}', on: tab == i, onTap: () => setState(() => tab = i)))]),
      const SizedBox(height: 14),
      if (list == null) ...List.generate(3, (_) => const Padding(padding: EdgeInsets.only(bottom: 12), child: Skeleton(height: 96)))
      else if (shown.isEmpty) Empty(tab == 0 ? 'No upcoming trips' : tab == 1 ? 'No completed trips yet' : 'No cancelled trips', icon: Icons.work_outline_rounded, body: err ?? (tab == 0 ? 'Your bookings show here. Find a stay for tonight.' : null), action: tab == 0 ? Btn('Find stays', small: true, expand: false, onTap: () => context.go('/near')) : null)
      else ...[for (final b in shown) card(b as Map)],
    ]))));
  }
}

class BookingScreen extends StatefulWidget {
  const BookingScreen({super.key, required this.id});
  final String id;
  @override
  State<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends State<BookingScreen> {
  Map? b; String? err; bool busy = false;
  Timer? _poll;
  int _tries = 0;

  @override
  void initState() {
    super.initState();
    api.booking(widget.id).then((r) {
      if (!mounted) return;
      setState(() => b = r);
      if ((r as Map)['status'] == 'PROCESSING') _startPoll();
    }).catchError((e) { if (mounted) setState(() => err = '$e'); });
  }

  @override
  void dispose() { _poll?.cancel(); super.dispose(); }

  /// A booking still PROCESSING (FX-Port) is refreshed every 3 s for about 2 minutes. GET /bookings/:id
  /// also refreshes the supplier status and the voucher.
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

  Future<void> cancel() async {
    final payAtHotel = b?['payAtHotel'] == true;
    final viaPartner = b?['paymentMethod'] == 'nuitee';
    final base = b?['rate']?['refundable'] == true ? 'This rate has free cancellation until ${b?['rate']?['freeCancelUntil'] ?? 'the time shown'}.' : 'This rate is non-refundable. The hotel’s cancellation fee applies.';
    final extra = payAtHotel ? '\nNothing was charged, so there is nothing to refund.' : viaPartner ? '\nAny refund for this card payment is confirmed by our team after cancelling.' : '';
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Cancel this booking?'),
        content: Text('$base$extra'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogCtx, false), child: const Text('Keep booking')),
          TextButton(onPressed: () => Navigator.pop(dialogCtx, true), child: const Text('Cancel booking', style: TextStyle(color: C.berryStrong))),
        ],
      ),
    );
    if (ok != true) return;
    setState(() => busy = true);
    try { final r = await api.cancel(widget.id); setState(() => b = r); if (mounted) toast(context, 'Booking cancelled'); } catch (e) { if (mounted) toast(context, '$e'); }
    if (mounted) setState(() => busy = false);
  }

  Future<void> editName() async {
    final f = TextEditingController(text: b?['guest']?['firstName'] ?? ''), l = TextEditingController(text: b?['guest']?['lastName'] ?? '');
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Edit guest name'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [Field('First name', controller: f), Field('Last name', controller: l)]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogCtx, false), child: const Text('Close')),
          TextButton(onPressed: () => Navigator.pop(dialogCtx, true), child: const Text('Save')),
        ],
      ),
    );
    if (ok != true) return;
    try { final r = await api.amend(widget.id, {'firstName': f.text.trim(), 'lastName': l.text.trim(), 'email': b?['guest']?['email']}); setState(() => b = r); if (mounted) toast(context, 'Guest name updated'); } catch (e) { if (mounted) toast(context, '$e'); }
  }

  @override
  Widget build(BuildContext context) {
    if (err != null) return Scaffold(appBar: topBar(context, 'Booking'), body: Empty('Booking not found', body: err));
    if (b == null) return Scaffold(appBar: topBar(context, 'Booking'), body: const Center(child: CircularProgressIndicator()));
    final x = b!;
    final status = '${x['status']}';
    final cancelled = status == 'CANCELLED';
    final processing = status == 'PROCESSING';
    final payAtHotel = x['payAtHotel'] == true;
    final voucher = x['voucherUrl'] as String?;
    final h = (x['hotel'] as Map?) ?? {};
    final steps = ((x['refund']?['steps'] as List?) ?? []).cast<String>();
    return Scaffold(appBar: topBar(context, 'Booking ${x['bookingId']}'), body: MaxWidth(max: 860, child: ListView(padding: const EdgeInsets.all(16), children: [
      Photo(h['photo'], height: R.wide(context) ? 260 : 180, radius: 18), const SizedBox(height: 12),
      Text('${h['name'] ?? 'Your stay'}', style: display(22)),
      Text([h['area'], h['city']].where((v) => v != null).join(', '), style: metaStyle(14)),
      const SizedBox(height: 10),
      statusTag(status),
      if (processing) ...[const SizedBox(height: 8), Text('We’re confirming with the hotel. Your payment is safe. This page updates by itself.', style: metaStyle(13))],
      if (status == 'FAILED') ...[const SizedBox(height: 8), Text('This booking could not be completed. If you paid online, you will be refunded.', style: metaStyle(13))],
      const SizedBox(height: 14),
      CardBox(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        for (final (l, v) in [
          ('Booking ID', '${x['bookingId']}'),
          ('Dates', x['dates'] == null ? '' : '${fmtDate(x['dates']['checkin'])} → ${fmtDate(x['dates']['checkout'])}'),
          ('Room', '${x['room']?['name'] ?? ''}'),
          ('Guest', '${x['guest']?['firstName'] ?? ''} ${x['guest']?['lastName'] ?? ''}'),
          // Pay at property: no "Paid" label.
          if (payAtHotel) ('Payment', 'Pay at property · ${money(toNum(x['price']), x['currency'])} due at check-in') else ('Paid', money(toNum(x['price']), x['currency'])),
        ])
          Padding(padding: const EdgeInsets.symmetric(vertical: 5), child: Row(children: [SizedBox(width: 100, child: Text(l, style: metaStyle(13.5))), Expanded(child: Text(v, style: const TextStyle(fontWeight: FontWeight.w600)))])),
      ])),
      if (cancelled && payAtHotel) ...[const SizedBox(height: 14), Text('Nothing was charged for this booking.', style: metaStyle(14))],
      if (cancelled && !payAtHotel && steps.isNotEmpty) ...[const SizedBox(height: 14), Text('Refund', style: h2(17)), const SizedBox(height: 8),
        for (final (i, st) in ['Requested', 'Approved', 'Sent to your bank', 'Received'].indexed) Row(children: [Icon(i < steps.length ? Icons.check_circle : Icons.radio_button_unchecked, color: i < steps.length ? C.green : const Color(0xFFC0C5CF)), const SizedBox(width: 8), Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: Text(st, style: TextStyle(fontWeight: i < steps.length ? FontWeight.w700 : FontWeight.w400)))]),
        if (x['refund']?['amount'] != null) Text('Refund amount: ${money(toNum(x['refund']['amount']), x['refund']['currency'] ?? x['currency'])}', style: metaStyle(14)),
      ],
      const SizedBox(height: 16),
      Wrap(spacing: 10, runSpacing: 10, children: [
        if (voucher != null && voucher.isNotEmpty) Pill('Voucher', icon: Icons.description_outlined, onTap: () => launchUrl(Uri.parse(voucher), mode: LaunchMode.externalApplication)),
        if (h['lat'] != null) Pill('Directions', icon: Icons.directions_outlined, onTap: () => launchUrl(Uri.parse('https://www.google.com/maps/dir/?api=1&destination=${h['lat']},${h['lng']}'), mode: LaunchMode.externalApplication)),
        Pill('Share', icon: Icons.ios_share, onTap: () => Share.share('My stay at ${h['name']} · Booking ${x['bookingId']} · ${Config.brand}')),
        Pill('Help with this booking', icon: Icons.support_agent, onTap: () => context.push('/contact')),
        if (status == 'CONFIRMED') Pill('Edit guest name', icon: Icons.edit_outlined, onTap: editName),
      ]),
      const SizedBox(height: 18),
      // Only CONFIRMED bookings can be cancelled.
      if (status == 'CONFIRMED') Btn('Cancel booking', ghost: true, busy: busy, onTap: cancel),
    ])));
  }
}

class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key});
  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  final to = TextEditingController(), code = TextEditingController(); bool sent = false, busy = false; String? err;
  Future<void> start() async {
    final v = to.text.trim();
    if (!RegExp(r'^\S+@\S+\.\S+$').hasMatch(v) && !RegExp(r'^\+?[0-9 ]{8,15}$').hasMatch(v)) { setState(() => err = 'Enter a valid mobile number or email'); return; }
    setState(() { err = null; busy = true; });
    try { await api.otpStart(v); setState(() => sent = true); } catch (e) { setState(() => err = '$e'); }
    setState(() => busy = false);
  }
  Future<void> verify() async {
    if (!RegExp(r'^\d{4,6}$').hasMatch(code.text.trim())) { setState(() => err = 'Enter the code we sent'); return; }
    setState(() { err = null; busy = true; });
    try { final r = await api.otpVerify(to.text.trim(), code.text.trim()) as Map; if (!mounted) return; context.read<AppState>().update((s) { s.token = r['token']; s.user = Map<String, dynamic>.from(r['user'] ?? {}); }); toast(context, 'Welcome!'); final nx = GoRouterState.of(context).uri.queryParameters['next']; context.go(nx != null && nx.startsWith('/') ? nx : '/trips'); } catch (e) { setState(() => err = '$e'); }
    if (mounted) setState(() => busy = false);
  }
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final signed = s.token != null;
    final name = '${s.user?['firstName'] ?? ''} ${s.user?['lastName'] ?? ''}'.trim();
    final where = [s.where?['area'], s.where?['city']].where((x) => x != null).join(', ');
    return Scaffold(
      appBar: topBar(context, 'Account', onBack: () => context.go('/')),
      body: MaxWidth(max: 640, child: ListView(padding: const EdgeInsets.only(bottom: 130), children: [
        RedCard(child: signed
          ? InkWell(onTap: () => context.push('/profile'), child: Row(children: [
              Avatar(name.isEmpty ? 'G' : name, size: 54),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(name.isEmpty ? 'Guest' : name, style: lato(size: 18, weight: FontWeight.w900)),
                Text('${s.user?['email'] ?? s.user?['contact'] ?? ''}', maxLines: 1, overflow: TextOverflow.ellipsis, style: metaStyle(13)),
                Text('Edit profile', style: lato(size: 13, weight: FontWeight.w800, color: C.red)),
              ])),
              const Icon(Icons.chevron_right_rounded, color: C.meta),
            ]))
          : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                Container(width: 54, height: 54, decoration: const BoxDecoration(color: C.redTint, shape: BoxShape.circle), child: const Icon(Icons.person_outline_rounded, color: C.red)),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Sign in or create account', style: lato(size: 17, weight: FontWeight.w900)),
                  Text('See your trips, saved stays and moments.', style: metaStyle(13)),
                ])),
              ]),
              const SizedBox(height: 14),
              const GoogleButton(),
              const SizedBox(height: 8),
              Row(children: [
                Expanded(child: Btn('Sign in', small: true, onTap: () => context.push('/signin'))),
                const SizedBox(width: 8),
                Expanded(child: Btn('Create account', small: true, ghost: true, onTap: () => context.push('/signup'))),
              ]),
              if (Config.otpLogin) TextButton(onPressed: () => context.push('/verify'), child: const Text('Sign in with OTP')),
            ])),
        RowGroup('Your travel', [
          RowLink(Icons.work_outline_rounded, 'Trips', onTap: () => context.go('/trips')),
          RowLink(Icons.favorite_border_rounded, 'Saved stays', value: s.favs.isEmpty ? null : '${s.favs.length}', onTap: () => context.push('/saved')),
          RowLink(Icons.groups_outlined, 'Join travel', sub: 'Group trips, buddies, riders', onTap: () => context.push('/community')),
          RowLink(Icons.star_border_rounded, 'Moments', onTap: () => context.push('/moments')),
          RowLink(Icons.smart_toy_outlined, 'Travox, your travel agent', onTap: () => openTriplanner(context)),
        ]),
        RowGroup('Preferences', [
          RowLink(Icons.location_on_outlined, 'Location', value: where.isEmpty ? 'Set' : where, onTap: () => context.push('/location')),
          RowLink(Icons.payments_outlined, 'Currency', value: s.currency, onTap: () => context.push('/locale?tab=currency')),
          RowLink(Icons.translate_rounded, 'Language', value: s.lang.toUpperCase(), onTap: () => context.push('/locale?tab=language')),
        ]),
        RowGroup('Help and company', [
          RowLink(Icons.help_outline_rounded, 'Help center', onTap: () => context.push('/help')),
          RowLink(Icons.chat_bubble_outline_rounded, 'Contact us', sub: 'Support 24x7', onTap: () => context.push('/contact')),
          RowLink(Icons.apartment_rounded, 'Partner with us', onTap: () => context.push('/partner')),
          RowLink(Icons.info_outline_rounded, 'About us', onTap: () => context.push('/about')),
          RowLink(Icons.eco_outlined, 'Our mission', onTap: () => context.push('/mission')),
          RowLink(Icons.policy_outlined, 'Terms, privacy and cancellation', onTap: () => context.push('/policy/terms')),
        ]),
        if (signed) Padding(padding: const EdgeInsets.fromLTRB(16, 20, 16, 0), child: Btn('Log out', ghost: true, icon: Icons.logout_rounded, onTap: () { api.logout().catchError((_) {}); s.update((x) { x.token = null; x.user = null; }); toast(context, 'Logged out'); })),
      ])),
    );
  }
}
