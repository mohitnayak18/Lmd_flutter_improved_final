import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../app/responsive.dart';
import '../app/theme.dart';
import '../data/api.dart';
import '../services/format.dart';
import '../state/app_state.dart';
import 'payment.dart';
import 'ui.dart';

/// Travox: the AI travel agent on every main page. Black round button → chat.
/// Sends the chat to POST /app/triplanner; the back end runs the AI with tools (search, rooms, book with payment,
/// my bookings, cancel, edit, day-by-day plans, places, events, group trips, moments) and returns {reply, blocks, state}.
/// Blocks are drawn below the reply: hotels, rates, payment, booking, bookings, plan, trips, moment, links, suggestions.
class TriplannerChat extends ChangeNotifier {
  static final TriplannerChat i = TriplannerChat();
  final List<Map<String, dynamic>> msgs = [];
  bool busy = false;
  void add(Map<String, dynamic> m) { msgs.add(m); notifyListeners(); }

  Future<void> ask(String text, AppState s) async {
    if (text.trim().isEmpty || busy) return;
    msgs.add({'role': 'user', 'content': text.trim()}); busy = true; notifyListeners();
    try {
      final r = await api.triplanner(msgs.map((m) => {'role': m['role'], 'content': m['content']}).toList()) as Map;
      final st = (r['state'] as Map?) ?? {};
      if (st.isNotEmpty) {
        s.update((x) {
          if (st['dates'] != null) { x.checkin = st['dates']['checkin']; x.checkout = st['dates']['checkout']; }
          if (st['rooms'] != null) x.rooms = (st['rooms'] as List).map<Map<String, dynamic>>((r) => {'adults': r['adults'], 'children': List<int>.from(r['children'] ?? [])}).toList();
          if (st['currency'] != null) x.currency = st['currency'];
          if (st['point'] != null) x.point = Map<String, dynamic>.from(st['point']);
          if (st['where'] != null) x.where = Map<String, dynamic>.from(st['where']);
        });
      }
      msgs.add({'role': 'assistant', 'content': '${r['reply'] ?? ''}', 'blocks': r['blocks'] ?? []});
    } catch (e) {
      msgs.add({'role': 'assistant', 'content': 'Travox is busy. Try again in a moment.', 'blocks': []});
    }
    busy = false; notifyListeners();
  }
}

/// Quick questions shown before the first message (same as the design).
const travoxQuick = ['Plan my trip day by day', 'Couple trip to Kashmir, 4 days', 'Top places to see here', 'Festivals and events this month', 'Best stay near me tonight', 'Find a group trip to join', 'Temple trip this weekend', 'Save a moment from today'];

/// The black round Travox button.
class TriplannerButton extends StatelessWidget {
  const TriplannerButton({super.key});
  @override
  Widget build(BuildContext context) => Semantics(label: 'Travox, your travel agent', button: true, child: GestureDetector(
    onTap: () => openTriplanner(context),
    child: Container(width: 56, height: 56, decoration: BoxDecoration(color: C.navy, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 3), boxShadow: [BoxShadow(color: C.navy.withOpacity(.35), blurRadius: 24, offset: const Offset(0, 8))]), child: const Icon(Icons.smart_toy_outlined, color: Colors.white, size: 26)),
  ));
}

void openTriplanner(BuildContext context) {
  if (R.phone(context)) {
    showModalBottomSheet(context: context, isScrollControlled: true, useSafeArea: true, backgroundColor: Colors.white, shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
        builder: (_) => const FractionallySizedBox(heightFactor: .88, child: TriplannerPanel()));
  } else {
    showGeneralDialog(context: context, barrierDismissible: true, barrierLabel: 'Close', barrierColor: Colors.black26, pageBuilder: (_, __, ___) => Align(alignment: Alignment.bottomRight, child: Padding(padding: const EdgeInsets.fromLTRB(24, 24, 32, 100),
        child: Material(elevation: 18, borderRadius: BorderRadius.circular(22), clipBehavior: Clip.antiAlias, child: SizedBox(width: 420, height: (MediaQuery.sizeOf(context).height - 150).clamp(420.0, 700.0), child: const TriplannerPanel())))));
  }
}

class TriplannerPanel extends StatefulWidget {
  const TriplannerPanel({super.key});
  @override
  State<TriplannerPanel> createState() => _TriplannerPanelState();
}

class _TriplannerPanelState extends State<TriplannerPanel> {
  final input = TextEditingController(); final scroll = ScrollController();
  final chat = TriplannerChat.i;
  @override
  void initState() { super.initState(); chat.addListener(_down); }
  @override
  void dispose() { chat.removeListener(_down); super.dispose(); }
  void _down() { if (mounted) setState(() {}); Future.delayed(const Duration(milliseconds: 80), () { if (scroll.hasClients) scroll.animateTo(scroll.position.maxScrollExtent, duration: const Duration(milliseconds: 250), curve: Curves.easeOut); }); }
  void send([String? t]) { final s = context.read<AppState>(); chat.ask(t ?? input.text, s); input.clear(); }

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Container(padding: const EdgeInsets.fromLTRB(12, 10, 12, 10), decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: C.border))), child: Row(children: [
        RoundIcon(Icons.keyboard_arrow_down_rounded, onTap: () => Navigator.of(context).pop(), tooltip: 'Close'),
        const SizedBox(width: 10),
        Container(width: 38, height: 38, decoration: BoxDecoration(color: C.redTint, borderRadius: BorderRadius.circular(12)), child: const Icon(Icons.auto_awesome, color: C.red, size: 20)),
        const SizedBox(width: 10),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Travox', style: lato(size: 16, weight: FontWeight.w900)), Text('Your trip, start to end', style: metaStyle(12))])),
      ])),
      Expanded(child: ListView(controller: scroll, padding: const EdgeInsets.fromLTRB(14, 12, 14, 12), children: [
        _bubble('Hi, I am Travox. Tell me where and when, and I will find the stay, plan each day, show places to see, find people to travel with, and keep your moments.', false),
        if (chat.msgs.isEmpty) Padding(padding: const EdgeInsets.only(top: 4), child: Wrap(spacing: 6, runSpacing: 6, children: [for (final q in travoxQuick) Pill(q, onTap: () => send(q))])),
        for (final m in chat.msgs) _Msg(m, onAsk: send),
        if (chat.busy) Padding(padding: const EdgeInsets.all(8), child: Row(children: [const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)), const SizedBox(width: 8), Text('Travox is thinking…', style: metaStyle(13))])),
      ])),
      SafeArea(top: false, child: Container(
        margin: const EdgeInsets.fromLTRB(10, 6, 10, 10), padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: C.red, width: 1.5)),
        child: Row(children: [
          Expanded(child: TextField(controller: input, textInputAction: TextInputAction.send, onSubmitted: (_) => send(), style: lato(size: 15), decoration: InputDecoration(hintText: 'Ask Travox anything about your trip', isDense: true, contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12), border: InputBorder.none, enabledBorder: InputBorder.none, focusedBorder: InputBorder.none, filled: false))),
          GestureDetector(onTap: send, child: Container(width: 46, height: 42, decoration: BoxDecoration(color: C.red, borderRadius: BorderRadius.circular(12)), child: const Icon(Icons.arrow_forward_rounded, color: Colors.white, size: 20))),
        ]),
      )),
    ]);
  }
}

Widget _bubble(String text, bool me) => Align(alignment: me ? Alignment.centerRight : Alignment.centerLeft, child: Container(
  constraints: const BoxConstraints(maxWidth: 340), margin: const EdgeInsets.only(bottom: 10), padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
  decoration: BoxDecoration(color: me ? C.navy : C.soft, borderRadius: BorderRadius.circular(18)),
  child: Text(text, style: lato(size: 14.5, height: 1.5, color: me ? Colors.white : C.ink)),
));

class _Msg extends StatelessWidget {
  const _Msg(this.m, {required this.onAsk});
  final Map m; final void Function(String) onAsk;
  @override
  Widget build(BuildContext context) {
    final me = m['role'] == 'user';
    final blocks = (m['blocks'] as List?) ?? const [];
    return Padding(padding: const EdgeInsets.only(bottom: 4), child: Column(crossAxisAlignment: me ? CrossAxisAlignment.end : CrossAxisAlignment.stretch, children: [
      if ('${m['content']}'.isNotEmpty) _bubble('${m['content']}', me),
      for (final b in blocks) _Block(b as Map, onAsk: onAsk),
    ]));
  }
}

class _Block extends StatelessWidget {
  const _Block(this.b, {required this.onAsk});
  final Map b; final void Function(String) onAsk;
  void _go(BuildContext context, String path) { final r = GoRouter.of(context); Navigator.of(context).pop(); r.push(path); }

  /// POST /book only needs {prebookId, method}; the back end verifies payment itself.
  /// Statuses follow the payment guide: 402 not paid yet, 409 "payment received" = in progress, other 409 = choose again.
  Future<void> _book(Map<String, String> p) async {
    final chat = TriplannerChat.i;
    try {
      final bk = await api.book('${p['prebookId']}', '${p['method']}') as Map;
      final processing = bk['status'] == 'PROCESSING';
      chat.add({
        'role': 'assistant',
        'content': processing ? 'Payment received. We are confirming with the hotel, this takes a few seconds.' : (bk['status'] == 'FAILED' ? 'The booking could not be completed. If you paid online, you will be refunded.' : 'Booked! Your booking is confirmed.'),
        'blocks': [{'type': 'booking', 'booking': bk}],
      });
    } on ApiError catch (e) {
      final msg = e.message.toLowerCase();
      String text;
      if (e.status == 402) {
        text = 'We have not received confirmation of your payment yet. If money was deducted, wait a moment and open My trips. Please do not pay again.';
      } else if (e.status == 409 && msg.contains('payment received')) {
        text = 'Payment received. We are still confirming with the hotel. Check My trips shortly.';
      } else if (e.status == 409 || e.status == 404) {
        text = '${e.message} Please pick the room again.';
      } else {
        text = '${e.message} If money was deducted you will not be charged twice. Open My trips to check.';
      }
      chat.add({'role': 'assistant', 'content': text, 'blocks': [{'type': 'link', 'label': 'My trips', 'href': '/trips'}]});
    } catch (_) {
      chat.add({'role': 'assistant', 'content': 'Could not reach the server. If money was deducted, open My trips to check before trying again.', 'blocks': [{'type': 'link', 'label': 'My trips', 'href': '/trips'}]});
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.read<AppState>();
    switch (b['type']) {
      case 'hotels':
        return SizedBox(height: 210, child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.only(top: 8), children: [for (final h in (b['items'] as List)) Padding(padding: const EdgeInsets.only(right: 8), child: SizedBox(width: 180, child: CardBox(padding: const EdgeInsets.all(8), onTap: () => _go(context, '/hotel/${h['hotelId']}'), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Photo(h['photo'], height: 90, radius: 10), const SizedBox(height: 6),
          Text('${h['name']}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
          Text('★ ${h['rating'] ?? ''} · ${h['distanceKm'] ?? ''} km', style: metaStyle(11.5)),
          Text(money(toNum(h['price']), h['currency'] ?? s.currency), style: const TextStyle(fontWeight: FontWeight.w800, color: C.red)),
          const Spacer(),
          GestureDetector(onTap: () => onAsk('Show rooms for ${h['name']} (${h['hotelId']})'), child: const Text('See rooms', style: TextStyle(color: C.berryStrong, fontWeight: FontWeight.w700, fontSize: 12.5))),
        ]))))]));
      case 'rates':
        return CardBox(margin: const EdgeInsets.only(top: 8), padding: const EdgeInsets.all(10), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          for (final room in (b['rooms'] as List)) ...[
            Text('${room['name']}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5)),
            for (final r in (room['rates'] as List)) Padding(padding: const EdgeInsets.symmetric(vertical: 5), child: Row(children: [
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('${r['boardName'] ?? r['name']}', style: const TextStyle(fontSize: 13)), Text(r['refundable'] == true ? 'Free cancellation' : 'Non-refundable', style: TextStyle(fontSize: 11.5, color: r['refundable'] == true ? C.green : C.berryStrong))])),
              Text(money(toNum(r['price']), r['currency'] ?? s.currency), style: const TextStyle(fontWeight: FontWeight.w800)), const SizedBox(width: 8),
              Btn('Book', small: true, expand: false, onTap: () => onAsk('Book offer ${r['offerId']} at ${b['hotel']?['name'] ?? ''} (${b['hotel']?['hotelId'] ?? ''})')),
            ])),
            const Divider(),
          ],
        ]));
      case 'payment':
      // onPaid is only a hint from Cashfree/Nuitee (or the pay-at-property tap): /book decides.
        return Padding(padding: const EdgeInsets.only(top: 8), child: PaymentPanel(prebook: b['prebook'] as Map, guest: s.user, onPaid: _book));
      case 'booking':
        final bk = b['booking'] as Map;
        final st = '${bk['status']}';
        final bad = st == 'CANCELLED' || st == 'FAILED';
        final title = st == 'CANCELLED' ? 'Booking cancelled' : st == 'FAILED' ? 'Booking not completed' : st == 'PROCESSING' ? 'Confirming with the hotel' : 'Booking confirmed';
        return CardBox(margin: const EdgeInsets.only(top: 8), color: bad ? C.tint : C.greenTint, border: C.mintLine, padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: TextStyle(fontWeight: FontWeight.w800, color: bad ? C.berryStrong : C.green)),
          Text('Ref ${bk['bookingId']} · ${bk['hotel']?['name'] ?? ''}', style: const TextStyle(fontSize: 13)),
          const SizedBox(height: 8),
          Wrap(spacing: 6, children: [Pill('View booking', onTap: () => _go(context, '/trips/${bk['bookingId']}')), Pill('My trips', onTap: () => _go(context, '/trips'))]),
        ]));
      case 'bookings':
        final items = (b['items'] as List?) ?? [];
        if (items.isEmpty) return Padding(padding: const EdgeInsets.only(top: 6), child: Text('No bookings yet.', style: metaStyle(13)));
        return Column(children: [for (final x in items) CardBox(margin: const EdgeInsets.only(top: 6), padding: const EdgeInsets.all(10), onTap: () => _go(context, '/trips/${x['bookingId']}'), child: Row(children: [Expanded(child: Text('${x['hotel']?['name'] ?? 'Stay'} · ${x['bookingId']}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600))), Text('${x['status']}', style: metaStyle(12))]))]);
      case 'plan':
        // Day by day: {type:'plan', title, days:[{title, text}], note}
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (b['title'] != null) Padding(padding: const EdgeInsets.only(top: 4, bottom: 6), child: Text('${b['title']}', style: lato(size: 15, weight: FontWeight.w900))),
          for (final d in ((b['days'] as List?) ?? [])) Container(margin: const EdgeInsets.only(bottom: 8), padding: const EdgeInsets.all(12), decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), border: Border.all(color: C.border)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${d['title'] ?? ''}', style: lato(size: 14, weight: FontWeight.w900, color: C.red)),
            const SizedBox(height: 4), Text('${d['text'] ?? ''}', style: lato(size: 14, height: 1.5)),
          ])),
          if (b['note'] != null) Text('${b['note']}', style: metaStyle(13)),
        ]);
      case 'trips':
        // Group trips to join: {type:'trips', items:[community trip]}
        return Column(children: [for (final t in ((b['items'] as List?) ?? [])) CardBox(margin: const EdgeInsets.only(top: 8), padding: const EdgeInsets.all(12), onTap: () => _go(context, '/community/trip/${t['id']}'), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${t['title']}', style: lato(size: 14.5, weight: FontWeight.w900)),
          Text('${t['dest'] ?? ''} · ${t['km'] ?? ''} km · ${t['members'] is List ? (t['members'] as List).length : 0} of ${t['seats'] ?? ''} joined', style: metaStyle(12.5)),
        ]))]);
      case 'moment':
        final mo = (b['moment'] as Map?) ?? {};
        return Container(margin: const EdgeInsets.only(top: 6), padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: C.soft, borderRadius: BorderRadius.circular(18)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [const Icon(Icons.star_rounded, size: 16, color: C.red), const SizedBox(width: 4), Expanded(child: Text('${mo['title'] ?? ''}', style: lato(size: 14.5, weight: FontWeight.w900)))]),
          const SizedBox(height: 6), Text('${mo['text'] ?? ''}', style: lato(size: 14.5, height: 1.5)),
          const SizedBox(height: 4), Text('${mo['place'] ?? ''}', style: metaStyle(12)),
        ]));
      case 'link':
        return Padding(padding: const EdgeInsets.only(top: 6), child: Pill('${b['label']}', onTap: () => _go(context, '${b['href']}')));
      case 'suggestions':
        return Padding(padding: const EdgeInsets.only(top: 6), child: Wrap(spacing: 6, runSpacing: 6, children: [for (final t in (b['items'] as List)) Pill('$t', onTap: () => onAsk('$t'))]));
    }
    return const SizedBox();
  }
}

/// Small robot face used for Triplanner (drawn, no image file needed).
class RobotIcon extends StatelessWidget {
  const RobotIcon({super.key, this.size = 30});
  final double size;
  @override
  Widget build(BuildContext context) => CustomPaint(size: Size(size, size), painter: _Robot());
}

class _Robot extends CustomPainter {
  @override
  void paint(Canvas c, Size z) {
    final k = z.width / 32, w = Paint()..color = Colors.white, b = Paint()..color = C.berry;
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(6 * k, 9 * k, 20 * k, 16 * k), Radius.circular(7 * k)), w);
    c.drawCircle(Offset(12.5 * k, 17 * k), 2.3 * k, b);
    c.drawCircle(Offset(19.5 * k, 17 * k), 2.3 * k, b);
    final smile = Path()..moveTo(13 * k, 21.5 * k)..quadraticBezierTo(16 * k, 23.5 * k, 19 * k, 21.5 * k);
    c.drawPath(smile, Paint()..color = C.berry..style = PaintingStyle.stroke..strokeWidth = 1.6 * k..strokeCap = StrokeCap.round);
    c.drawLine(Offset(16 * k, 9 * k), Offset(16 * k, 5.5 * k), Paint()..color = Colors.white..strokeWidth = 1.8 * k..strokeCap = StrokeCap.round);
    c.drawCircle(Offset(16 * k, 4.5 * k), 1.8 * k, Paint()..color = const Color(0xFFFFD3E2));
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(3 * k, 15 * k, 3 * k, 5 * k), Radius.circular(1.5 * k)), w);
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(26 * k, 15 * k, 3 * k, 5 * k), Radius.circular(1.5 * k)), w);
  }
  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}