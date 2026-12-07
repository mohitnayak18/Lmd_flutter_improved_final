import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../app/config.dart';
import '../app/responsive.dart';
import '../app/theme.dart';
import '../data/api.dart';
import '../services/format.dart';
import '../state/app_state.dart';
import '../widgets/hotel_cards.dart';
import '../widgets/ui.dart';

/// Travel together: Join travel (group trips, buddies, riders), one trip, create a trip, and Moments.
/// API (back end team):
///   GET  /app/community/trips?kind=&mine=1      → {items:[trip]} or [trip]
///   GET  /app/community/trips/:id               → trip
///   POST /app/community/trips                   → trip (+ shareUrl)      body {title, kind, dest, a, b, seats, meet, about, circle}
///   POST /app/community/trips/:id/join | leave  → trip
///   POST /app/community/trips/:id/messages      → trip                   body {text}
///   POST /app/community/trips/:id/report        → {ok}                   body {reason}
///   GET/POST /app/moments, DELETE /app/moments/:id
/// Trip: {id, title, kind, dest, km, a, b, seats, members:[name], org, meet, about, photo, circle, q:[{n, t}]}

const tripKinds = [
  ('', 'All', Icons.public), ('buddy', 'Travel buddy', Icons.people_outline_rounded), ('group', 'Group trips', Icons.groups_outlined),
  ('riders', 'Riders and bikers', Icons.two_wheeler_rounded), ('trek', 'Treks', Icons.terrain_rounded), ('weekend', 'Weekend', Icons.weekend_outlined),
  ('long-weekend', 'Long weekend', Icons.calendar_month_outlined), ('spiritual', 'Spiritual', Icons.temple_hindu_outlined), ('solo', 'Solo, open to meet', Icons.person_outline_rounded),
];
const circles = {'family': 'Family', 'friends': 'Friends', 'batchmates': 'Batchmates', 'school': 'School buddies', 'alumni': 'Alumni', 'oldfriends': 'Old buddies'};

String kindLabel(String? k) => tripKinds.firstWhere((x) => x.$1 == k, orElse: () => ('', 'Trip', Icons.public)).$2;
IconData kindIcon(String? k) => tripKinds.firstWhere((x) => x.$1 == k, orElse: () => ('', '', Icons.public)).$3;
String tripDates(Map t) {
  final a = '${t['a'] ?? ''}', b = '${t['b'] ?? ''}';
  if (a.isEmpty) return '';
  return a == b || b.isEmpty ? fmtShort(a) : '${fmtShort(a)} → ${fmtShort(b)}';
}
List members(Map t) => (t['members'] as List?) ?? const [];
bool isMember(Map t, AppState s) { final me = s.user?['firstName']; return me != null && (t['org'] == me || members(t).contains(me) || t['joined'] == true); }
bool isOrganiser(Map t, AppState s) => t['mine'] == true || (s.user?['firstName'] != null && t['org'] == s.user?['firstName']);
List _items(dynamic r) => r is List ? r : (r is Map ? ((r['items'] as List?) ?? const []) : const []);

/// Sign in first for actions that need an account.
bool needSignIn(BuildContext context, String next) {
  if (context.read<AppState>().token != null) return false;
  toast(context, 'Sign in to continue');
  context.push('/signin?next=${Uri.encodeComponent(next)}');
  return true;
}

void shareTrip(Map t) => Share.share('Join my trip "${t['title']}" to ${t['dest']} (${tripDates(t)}) on ${Config.brand}: ${t['shareUrl'] ?? '${Config.siteUrl}/community/${t['id']}'}');

class CommunityScreen extends StatefulWidget {
  const CommunityScreen({super.key, this.kind = ''});
  final String kind;
  @override
  State<CommunityScreen> createState() => _CommunityScreenState();
}

class _CommunityScreenState extends State<CommunityScreen> {
  late String kind = widget.kind; bool mine = false;
  List? list; String? err;
  @override
  void initState() { super.initState(); load(); }
  Future<void> load() async {
    setState(() { list = null; err = null; });
    try { final r = await api.trips({if (kind.isNotEmpty) 'kind': kind, if (mine) 'mine': 1}); if (mounted) setState(() => list = _items(r)); }
    catch (e) { if (mounted) setState(() { err = '$e'; list = []; }); }
  }
  @override
  Widget build(BuildContext context) {
    final p = R.pad(context);
    return Scaffold(
      appBar: topBar(context, 'Join travel', sub: 'Travel with people like you'),
      body: RefreshIndicator(onRefresh: load, child: MaxWidth(child: ListView(padding: const EdgeInsets.only(bottom: 130), children: [
        Padding(padding: EdgeInsets.fromLTRB(p, 16, p, 0), child: Row(children: [
          for (final (img, l, k) in [('buddy', 'Travel buddy', 'buddy'), ('group', 'Group trips', 'group'), ('riders', 'Riders', 'riders'), ('plan', 'Create a plan', null)])
            Expanded(child: InkWell(borderRadius: BorderRadius.circular(16), onTap: () { if (k == null) { context.push('/newtrip'); } else { setState(() => kind = k); load(); } }, child: Column(children: [
              Container(decoration: BoxDecoration(borderRadius: BorderRadius.circular(18), border: Border.all(color: kind == k ? C.red : Colors.transparent, width: 2)), child: ClipRRect(borderRadius: BorderRadius.circular(16), child: Image.asset('assets/images/ill/$img.png', width: 56, height: 56, fit: BoxFit.cover))),
              const SizedBox(height: 6), Text(l, textAlign: TextAlign.center, style: lato(size: 12, weight: FontWeight.w800)),
            ]))),
        ])),
        const SizedBox(height: 16),
        ChipRow(children: [
          Pill('My trips', icon: Icons.person_pin_circle_outlined, on: mine, red: true, onTap: () { if (needSignIn(context, '/community')) return; setState(() => mine = !mine); load(); }),
          for (final (k, l, i) in tripKinds) Pill(l, icon: i, on: kind == k, onTap: () { setState(() => kind = k); load(); }),
        ]),
        Padding(padding: EdgeInsets.fromLTRB(p, 16, p, 10), child: Text('${mine ? 'Your trips' : kind.isEmpty ? 'Open trips near you' : kindLabel(kind)} · nearest first', style: lato(size: 13, weight: FontWeight.w800, color: C.meta))),
        if (list == null) ...List.generate(3, (_) => Padding(padding: EdgeInsets.fromLTRB(p, 0, p, 12), child: const Skeleton(height: 220)))
        else if (list!.isEmpty) Empty(err != null ? 'Couldn’t load trips' : 'No open trips here yet', icon: Icons.groups_outlined, body: err ?? 'Start one and invite people. Others nearby can join.', action: Btn('Create a trip', small: true, expand: false, icon: Icons.add_rounded, onTap: () => context.push('/newtrip${kind.isEmpty ? '' : '?kind=$kind'}')))
        else  CardGrid(pad: p, cols: R.cols(context, phone: 1, tablet: 2, desktop: 3), children: [for (final t in list!) TripCard(t as Map, onChanged: load)]),
      ]))),
      floatingActionButton: FloatingActionButton.extended(heroTag: 'newtrip', backgroundColor: C.red, foregroundColor: Colors.white, onPressed: () => context.push('/newtrip${kind.isEmpty ? '' : '?kind=$kind'}'), icon: const Icon(Icons.add_rounded), label: Text('Create a trip', style: lato(size: 14, weight: FontWeight.w900, color: Colors.white))),
    );
  }
}

class TripCard extends StatelessWidget {
  const TripCard(this.t, {super.key, this.onChanged});
  final Map t; final VoidCallback? onChanged;
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final m = members(t), seats = (toNum(t['seats']) ?? 0).toInt(), left = seats - m.length;
    return Material(color: Colors.white, clipBehavior: Clip.antiAlias, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: const BorderSide(color: C.border)), child: InkWell(
      onTap: () => context.push('/community/trip/${t['id']}'),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SizedBox(height: 130, child: Stack(fit: StackFit.expand, children: [
          Photo(t['photo'], radius: 0),
          Positioned(left: 10, top: 10, child: Container(padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(99)), child: Row(mainAxisSize: MainAxisSize.min, children: [Icon(kindIcon(t['kind']), size: 14, color: C.red), const SizedBox(width: 4), Text(kindLabel(t['kind']), style: lato(size: 12, weight: FontWeight.w800))]))),
          if (t['circle'] != null) Positioned(right: 10, top: 10, child: Tag('Private · ${circles[t['circle']] ?? t['circle']}', color: Colors.white, bg: C.navy)),
        ])),
        Padding(padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${t['title']}', maxLines: 2, overflow: TextOverflow.ellipsis, style: lato(size: 15.5, weight: FontWeight.w900, height: 1.25)),
          const SizedBox(height: 4),
          Text([t['dest'], if (t['km'] != null && t['km'] != 0) '${t['km']} km', tripDates(t)].where((x) => x != null && '$x'.isNotEmpty).join(' · '), style: metaStyle(13)),
          const SizedBox(height: 10),
          Row(children: [
            SizedBox(width: 22.0 * m.take(4).length + 10, height: 30, child: Stack(children: [for (final (i, n) in m.take(4).indexed) Positioned(left: i * 22.0, child: Container(decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 2)), child: Avatar('$n', size: 28, color: palette[i % 7].$2)))])),
            Expanded(child: Text('${m.length} joined${seats > 0 ? ' · ${left > 0 ? '$left seats left' : 'Full'}' : ''}', style: lato(size: 12.5, weight: FontWeight.w700, color: left > 0 ? C.green : C.meta))),
            if (isMember(t, s)) const Tag('Joined', icon: Icons.check_rounded)
            else if (left > 0 || seats == 0) GoBtn('Join', onTap: () async {
              if (needSignIn(context, '/community/trip/${t['id']}')) return;
              try { await api.joinTrip('${t['id']}'); if (context.mounted) toast(context, 'You joined ${t['title']}'); onChanged?.call(); } catch (e) { if (context.mounted) toast(context, '$e'); }
            }),
          ]),
        ])),
      ]),
    ));
  }
}

/// One trip: details, who is going, questions (group chat), join / leave, share on WhatsApp, report.
class TripScreen extends StatefulWidget {
  const TripScreen({super.key, required this.id});
  final String id;
  @override
  State<TripScreen> createState() => _TripScreenState();
}

class _TripScreenState extends State<TripScreen> {
  Map? t; String? err; bool busy = false; final msg = TextEditingController();
  @override
  void initState() { super.initState(); load(); }
  Future<void> load() async { try { final r = await api.trip(widget.id); if (mounted) setState(() => t = Map.from(r as Map)); } catch (e) { if (mounted) setState(() => err = '$e'); } }
  Future<void> act(Future<dynamic> Function() f, String done) async {
    if (needSignIn(context, '/community/trip/${widget.id}')) return;
    setState(() => busy = true);
    try { final r = await f(); if (r is Map && r['id'] != null) { t = Map.from(r); } else { await load(); } if (mounted) toast(context, done); }
    catch (e) { if (mounted) toast(context, '$e'); }
    if (mounted) setState(() => busy = false);
    if (t == null && mounted) context.pop();
  }
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    if (t == null) return Scaffold(appBar: topBar(context, 'Trip'), body: err != null ? Empty('Trip not found', body: err) : const Center(child: CircularProgressIndicator()));
    final tt = t!, m = members(tt), seats = (toNum(tt['seats']) ?? 0).toInt(), joined = isMember(tt, s), org = isOrganiser(tt, s);
    final qs = (tt['q'] as List?) ?? const [];
    Widget fact(IconData i, String l, String v) => Padding(padding: const EdgeInsets.only(bottom: 10), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Container(width: 36, height: 36, decoration: BoxDecoration(color: C.redTint, borderRadius: BorderRadius.circular(11)), child: Icon(i, size: 18, color: C.red)), const SizedBox(width: 12),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(l, style: metaStyle(12)), Text(v, style: lato(size: 14.5, weight: FontWeight.w700))])),
    ]));
    return Scaffold(
      appBar: topBar(context, kindLabel(tt['kind']), sub: tt['dest'] == null ? null : '${tt['dest']}', actions: [
        RoundIcon(Icons.ios_share_rounded, onTap: () => shareTrip(tt), tooltip: 'Share'),
        const SizedBox(width: 6),
        PopupMenuButton<String>(icon: const Icon(Icons.more_vert_rounded), onSelected: (_) => _report(), itemBuilder: (_) => const [PopupMenuItem(value: 'report', child: Text('Report this trip'))]),
      ]),
      body: MaxWidth(max: 760, child: ListView(padding: const EdgeInsets.only(bottom: 30), children: [
        Photo(tt['photo'], height: 190, radius: 0),
        Padding(padding: const EdgeInsets.all(20), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (tt['circle'] != null) Padding(padding: const EdgeInsets.only(bottom: 8), child: Tag('Private · ${circles[tt['circle']] ?? tt['circle']} · invite only', color: Colors.white, bg: C.navy)),
          Text('${tt['title']}', style: display(23)),
          const SizedBox(height: 14),
          fact(Icons.place_outlined, 'Where', [tt['dest'], if (tt['km'] != null && tt['km'] != 0) '${tt['km']} km from you'].where((x) => x != null).join(' · ')),
          fact(Icons.calendar_today_outlined, 'When', tripDates(tt)),
          if (tt['meet'] != null) fact(Icons.flag_outlined, 'Meeting point', '${tt['meet']}'),
          fact(Icons.person_outline_rounded, 'Organised by', '${tt['org'] ?? ''}'),
          if ('${tt['about'] ?? ''}'.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: Text('${tt['about']}', style: lato(size: 15, color: C.ink2, height: 1.55))),
        ])),
        Block('Who is going', sub: '${m.length}${seats > 0 ? ' of $seats' : ''} joined', child: Wrap(spacing: 10, runSpacing: 10, children: [
          for (final (i, n) in m.indexed) Column(mainAxisSize: MainAxisSize.min, children: [Avatar('$n', size: 44, color: palette[i % 7].$2), const SizedBox(height: 4), Text('$n', style: lato(size: 12, weight: FontWeight.w700))]),
        ])),
        Block('Questions and chat', sub: joined ? 'Talk to the group' : 'Ask before you join', child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (qs.isEmpty) Text('No questions yet.', style: metaStyle(14)),
          for (final q in qs) Padding(padding: const EdgeInsets.only(bottom: 10), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Avatar('${q['n']}', size: 30, color: C.navy2), const SizedBox(width: 10),
            Expanded(child: Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: C.soft, borderRadius: BorderRadius.circular(14)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('${q['n']}', style: lato(size: 12.5, weight: FontWeight.w900)), Text('${q['t']}', style: lato(size: 14, height: 1.4))]))),
          ])),
          Row(children: [
            Expanded(child: TextField(controller: msg, style: lato(size: 14.5), decoration: const InputDecoration(hintText: 'Write a message'))),
            const SizedBox(width: 8),
            GoBtn('Send', onTap: () { final v = msg.text.trim(); if (v.isEmpty) return; msg.clear(); act(() => api.tripMessage(widget.id, v), 'Sent'); }),
          ]),
        ])),
        Padding(padding: const EdgeInsets.fromLTRB(20, 8, 20, 0), child: Text('Meet in public places, share your trip with family, and report anything that feels wrong.', style: metaStyle(12.5))),
      ])),
      bottomNavigationBar: BottomBar(
        price: joined ? (org ? 'You organise this' : 'You are going') : '${seats > 0 ? '${seats - m.length} seats left' : 'Open trip'}',
        sub: tripDates(tt),
        button: joined
            ? Row(mainAxisSize: MainAxisSize.min, children: [
                GoBtn('Invite', white: true, onTap: () => shareTrip(tt)), const SizedBox(width: 8),
                GoBtn(org ? 'Cancel trip' : 'Leave', busy: busy, onTap: () => act(() => api.leaveTrip(widget.id), org ? 'Trip cancelled' : 'You left the trip')),
              ])
            : GoBtn('Join trip', busy: busy, onTap: seats > 0 && m.length >= seats ? null : () => act(() => api.joinTrip(widget.id), 'You joined. Say hi to the group!')),
      ),
    );
  }

  void _report() async {
    final why = await showModalBottomSheet<String>(context: context, backgroundColor: Colors.white, shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))), builder: (c) => SafeArea(child: Column(mainAxisSize: MainAxisSize.min, children: [
      Padding(padding: const EdgeInsets.all(18), child: Text('Why are you reporting this trip?', style: lato(size: 16, weight: FontWeight.w900))),
      for (final r in ['Spam or fake', 'Unsafe or suspicious', 'Asking for money outside the app', 'Offensive content', 'Something else']) ListTile(title: Text(r), onTap: () => Navigator.pop(c, r)),
    ])));
    if (why != null) act(() => api.reportTrip(widget.id, why), 'Thanks. Our team will review it.');
  }
}

/// Create a trip: open to people nearby, or private for a circle (family, friends, batchmates…) shared on WhatsApp.
class NewTripScreen extends StatefulWidget {
  const NewTripScreen({super.key, this.kind, this.circle, this.initialTitle, this.initialDestination});
  final String? kind, circle, initialTitle, initialDestination;
  @override
  State<NewTripScreen> createState() => _NewTripScreenState();
}

class _NewTripScreenState extends State<NewTripScreen> {
  late String kind = (widget.kind ?? '').isEmpty ? (widget.circle != null ? 'group' : 'weekend') : widget.kind!;
  late String? circle = widget.circle;
  final title = TextEditingController(), dest = TextEditingController(), meet = TextEditingController(), about = TextEditingController();
  DateTime a = DateTime.now().add(const Duration(days: 5)), b = DateTime.now().add(const Duration(days: 6));
  int seats = 6; bool busy = false; String? err;

  @override
  void initState() { super.initState(); title.text = widget.initialTitle ?? ""; dest.text = widget.initialDestination ?? ""; if (widget.initialDestination != null) { final s = context.read<AppState>(); a = DateTime.tryParse(s.checkin) ?? a; b = DateTime.tryParse(s.checkout) ?? b; seats = s.rooms.fold<int>(0, (n, r) => n + (r['adults'] as int)); } }

  Future<void> create() async {
    if (needSignIn(context, '/newtrip')) return;
    if (title.text.trim().length < 4) return setState(() => err = 'Give your trip a title');
    if (dest.text.trim().length < 2) return setState(() => err = 'Where are you going?');
    setState(() { err = null; busy = true; });
    try {
      final t = await api.createTrip({'title': title.text.trim(), 'kind': kind, 'dest': dest.text.trim(), 'a': iso(a), 'b': iso(b), 'seats': seats, 'meet': meet.text.trim(), 'about': about.text.trim(), if (circle != null) 'circle': circle}) as Map;
      if (!mounted) return;
      toast(context, circle != null ? 'Trip created. Invite your ${circles[circle]?.toLowerCase() ?? 'people'}.' : 'Trip is live. Travellers nearby can join now.');
      shareTrip(t);
      context.pushReplacement('/community/trip/${t['id']}');
    } catch (e) { setState(() => err = '$e'); }
    if (mounted) setState(() => busy = false);
  }

  Future<void> pick(bool start) async {
    final d = await showDateRangePicker(context: context, firstDate: DateTime.now(), lastDate: DateTime.now().add(const Duration(days: 365)), initialDateRange: DateTimeRange(start: a, end: b));
    if (d != null) setState(() { a = d.start; b = d.end; });
  }

  @override
  Widget build(BuildContext context) {
    final f = DateFormat('EEE, d MMM');
    return Scaffold(
      appBar: topBar(context, 'Create a trip'),
      body: MaxWidth(max: 640, child: ListView(padding: const EdgeInsets.fromLTRB(20, 0, 20, 30), children: [
        PageHead(const [('Plan it, ', false), ('travel together', true)], sub: circle != null ? 'Private trip for your ${circles[circle]?.toLowerCase()}. Only people with the link can join.' : 'Open to travellers near you, or keep it private for your people.', size: 24),
        Text('Who can join', style: lato(size: 12.5, weight: FontWeight.w700, color: C.meta)), const SizedBox(height: 6),
        Wrap(spacing: 6, runSpacing: 6, children: [
          Pill('Anyone nearby', icon: Icons.public, on: circle == null, onTap: () => setState(() => circle = null)),
          for (final e in circles.entries) Pill(e.value, on: circle == e.key, onTap: () => setState(() => circle = e.key)),
        ]),
        const SizedBox(height: 14),
        Text('Type of trip', style: lato(size: 12.5, weight: FontWeight.w700, color: C.meta)), const SizedBox(height: 6),
        Wrap(spacing: 6, runSpacing: 6, children: [for (final (k, l, i) in tripKinds.skip(1)) Pill(l, icon: i, on: kind == k, onTap: () => setState(() => kind = k))]),
        Field('Trip title', controller: title, hint: 'Sunrise trek at Rajmachi', maxLength: 80),
        Field('Destination', controller: dest, hint: 'City or place'),
        Padding(padding: const EdgeInsets.only(top: 12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Dates', style: lato(size: 12.5, weight: FontWeight.w700, color: C.meta)), const SizedBox(height: 5),
          CardBox(padding: const EdgeInsets.all(14), radius: 12, onTap: () => pick(true), child: Row(children: [const Icon(Icons.calendar_today_outlined, size: 18, color: C.red), const SizedBox(width: 10), Text('${f.format(a)} → ${f.format(b)}', style: lato(size: 15, weight: FontWeight.w700))])),
        ])),
        Padding(padding: const EdgeInsets.only(top: 12), child: Row(children: [
          Expanded(child: Text('People (including you)', style: lato(size: 14.5, weight: FontWeight.w700))),
          RoundIcon(Icons.remove_rounded, size: 36, onTap: seats > 2 ? () => setState(() => seats--) : null),
          SizedBox(width: 40, child: Text('$seats', textAlign: TextAlign.center, style: lato(size: 17, weight: FontWeight.w900))),
          RoundIcon(Icons.add_rounded, size: 36, onTap: seats < 50 ? () => setState(() => seats++) : null),
        ])),
        Field('Meeting point', controller: meet, hint: 'Pune station, 6 am'),
        Field('About the trip', controller: about, lines: 4, hint: 'Plan, budget, what to carry, who it suits', maxLength: 600),
        if (err != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(err!, style: lato(size: 13, color: C.red))),
        const SizedBox(height: 16),
        Btn(circle != null ? 'Create and invite on WhatsApp' : 'Create trip', busy: busy, onTap: create),
        const SizedBox(height: 8),
        Text('Stays for the group can be booked on LMD once people join.', textAlign: TextAlign.center, style: metaStyle(12.5)),
      ])),
    );
  }
}

/// Moments: short travel memories (title, text, place, date). Travox can save them too.
class MomentsScreen extends StatefulWidget {
  const MomentsScreen({super.key});
  @override
  State<MomentsScreen> createState() => _MomentsScreenState();
}

class _MomentsScreenState extends State<MomentsScreen> {
  List? list; String? err;
  @override
  void initState() { super.initState(); WidgetsBinding.instance.addPostFrameCallback((_) { if (needSignIn(context, '/moments')) { setState(() => list = []); } else { load(); } }); }
  Future<void> load() async { try { final r = await api.moments(); if (mounted) setState(() => list = _items(r)); } catch (e) { if (mounted) setState(() { err = '$e'; list = []; }); } }

  Future<void> add() async {
    final s = context.read<AppState>();
    final t = TextEditingController(), x = TextEditingController(), pl = TextEditingController(text: '${s.where?['city'] ?? ''}');
    final ok = await showModalBottomSheet<bool>(context: context, isScrollControlled: true, useSafeArea: true, backgroundColor: Colors.white, shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))), builder: (c) => Padding(
      padding: EdgeInsets.fromLTRB(20, 18, 20, MediaQuery.viewInsetsOf(c).bottom + 20),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('Save a moment', style: lato(size: 18, weight: FontWeight.w900)),
        Field('Title', controller: t, hint: 'Sunset at Dal Lake'),
        Field('What happened', controller: x, lines: 4, hint: 'Write a few lines to remember it'),
        Field('Place', controller: pl),
        const SizedBox(height: 16),
        Btn('Save moment', onTap: () { if (x.text.trim().isEmpty) return toast(c, 'Write your moment'); Navigator.pop(c, true); }),
      ]),
    ));
    if (ok != true) return;
    try { await api.addMoment({'title': t.text.trim().isEmpty ? 'A moment' : t.text.trim(), 'text': x.text.trim(), 'place': pl.text.trim(), 'date': todayIso()}); if (mounted) toast(context, 'Moment saved'); load(); }
    catch (e) { if (mounted) toast(context, '$e'); }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: topBar(context, 'Moments', sub: 'Your travel memories'),
    floatingActionButton: FloatingActionButton.extended(heroTag: 'moment', backgroundColor: C.red, foregroundColor: Colors.white, onPressed: add, icon: const Icon(Icons.add_rounded), label: Text('Add moment', style: lato(size: 14, weight: FontWeight.w900, color: Colors.white))),
    body: MaxWidth(max: 760, child: RefreshIndicator(onRefresh: load, child: ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 120), children: [
      if (list == null) ...List.generate(3, (_) => const Padding(padding: EdgeInsets.only(bottom: 12), child: Skeleton(height: 110)))
      else if (list!.isEmpty) Empty('No moments yet', icon: Icons.star_border_rounded, body: err ?? 'Save the best parts of your trips here, or ask Travox to save one for you.')
      else for (final m in list!) Dismissible(
        key: ValueKey('${m['id']}'), direction: DismissDirection.endToStart,
        background: Container(alignment: Alignment.centerRight, padding: const EdgeInsets.only(right: 20), margin: const EdgeInsets.only(bottom: 12), decoration: BoxDecoration(color: C.redTint, borderRadius: BorderRadius.circular(18)), child: const Icon(Icons.delete_outline_rounded, color: C.red)),
        onDismissed: (_) { api.deleteMoment('${m['id']}').catchError((_) {}); setState(() => list!.remove(m)); toast(context, 'Moment deleted'); },
        child: CardBox(margin: const EdgeInsets.only(bottom: 12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [const Icon(Icons.star_rounded, size: 18, color: C.red), const SizedBox(width: 6), Expanded(child: Text('${m['title'] ?? 'A moment'}', style: lato(size: 16, weight: FontWeight.w900)))]),
          const SizedBox(height: 6), Text('${m['text'] ?? ''}', style: lato(size: 14.5, height: 1.5, color: C.ink2)),
          const SizedBox(height: 8), Text([m['place'], if (m['date'] != null) fmtShort('${m['date']}')].where((x) => x != null && '$x'.isNotEmpty).join(' · '), style: metaStyle(12.5)),
        ])),
      ),
    ]))),
  );
}
