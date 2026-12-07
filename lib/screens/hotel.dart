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
import '../widgets/ending.dart';
import '../widgets/live_map.dart';
import '../widgets/rate_extras.dart';
import '../widgets/ui.dart';

/// Start a booking: remember hotel, room and rate, then open checkout.
void startBooking(BuildContext context, Map h, Map room, Map rate) {
  context.read<AppState>().update((s) => s.pending = {
    'hotel': {'hotelId': h['hotelId'], 'name': h['name'], 'area': h['area'], 'city': h['city'], 'photo': h['photo'], 'checkIn': h['checkIn'], 'lat': h['lat'], 'lng': h['lng']},
    'room': {'roomId': room['roomId'], 'name': room['name']},
    'rate': Map<String, dynamic>.from(rate),
  });
  context.push('/checkout');
}

IconData nearIcon(String? t) => switch (t) { 'train' => Icons.train_outlined, 'plane' => Icons.flight, 'monument' => Icons.account_balance_outlined, _ => Icons.place_outlined };

class HotelScreen extends StatefulWidget {
  const HotelScreen({super.key, required this.id});
  final String id;
  @override
  State<HotelScreen> createState() => _HotelScreenState();
}

class _HotelScreenState extends State<HotelScreen> {
  Map? h, rv; List? rooms; String? err, ratesError; int rateRequest = 0; String _key = ''; bool more = false;
  final roomsKey = GlobalKey(); final scroll = ScrollController(); int photo = 0;
  static const _ruleLabels = {
    'extrainfo': 'Good to know', 'id': 'ID required', 'couples': 'Couples', 'children': 'Children',
    'pets': 'Pets', 'other': 'Other', 'smoking': 'Smoking', 'parties': 'Parties',
    'checkincheckout': 'Check-in and check-out', 'addfee': 'Additional fees', 'childrenmeal': 'Children’s meals',
    'cot': 'Cots', 'extrabed': 'Extra beds', 'noshow': 'No-show', 'visa': 'Visa',
  };

  String _stripHtml(String s) {
    final t = s
        .replaceAll(RegExp(r'</li>|</p>|<br\s*/?>|</ul>|</ol>', caseSensitive: false), '\n')
        .replaceAll(RegExp(r'<li[^>]*>', caseSensitive: false), '• ')
        .replaceAll(RegExp(r'<[^>]+>'), '')
        .replaceAll('&nbsp;', ' ').replaceAll('&amp;', '&').replaceAll('&#39;', "'")
        .replaceAll('&quot;', '"').replaceAll('&lt;', '<').replaceAll('&gt;', '>');
    return t.split('\n').map((l) => l.trim()).where((l) => l.isNotEmpty).join('\n');
  }

  /// checkInCheckOut -> "Check in check out", day_period -> "Day period"
  String _human(String k) {
    final s = k.replaceAllMapped(RegExp(r'([a-z0-9])([A-Z])'), (m) => '${m[1]} ${m[2]}').replaceAll('_', ' ').trim().toLowerCase();
    return s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
  }

  String _clean(dynamic v) {
    if (v == null || v is Map) return '';
    if (v is List) return v.map(_clean).where((x) => x.isNotEmpty).join('\n');
    final t = _stripHtml('$v');
    return t.isEmpty || t == 'null' || t.toLowerCase() == 'unspecified' ? '' : t;
  }

  void _collect(String key, dynamic v, List<MapEntry<String, String>> out) {
    if (v is Map) { for (final e in v.entries) _collect('${e.key}', e.value, out); return; }
    if (v is List && v.any((x) => x is Map)) { for (final x in v) _collect(key, x, out); return; }
    final t = _clean(v);
    if (t.isEmpty || t.toLowerCase() == 'true' || t.toLowerCase() == 'false') return;
    out.add(MapEntry(_ruleLabels[key.toLowerCase().replaceAll('_', '')] ?? _human(key), t));
  }

  /// House rules can arrive as a map (with nested maps and HTML), a list of lines, or one string.
  List<MapEntry<String, String>> _rules(dynamic p) {
    final out = <MapEntry<String, String>>[];
    if (p is Map) { for (final e in p.entries) _collect('${e.key}', e.value, out); }
    else if (p is List) { for (final v in p) _collect('', v, out); }
    else if (p != null) { _collect('', p, out); }
    return out;
  }

  bool reviewsBusy = true;
  bool reviewsFailed = false;
  Future<void> _loadReviews() async {
    setState(() { reviewsBusy = true; reviewsFailed = false; });
    try {
      final r = await api.reviews(widget.id);
      if (r is! Map && r is! List) throw StateError('Invalid reviews response');
      if (mounted) setState(() { rv = r is Map ? Map.of(r) : {'items': r}; reviewsBusy = false; });
    } catch (_) { if (mounted) setState(() { reviewsBusy = false; reviewsFailed = true; }); }
  }
  @override
  void initState() { super.initState(); api.hotel(widget.id).then((r) { if (mounted) setState(() => h = r); }).catchError((e) { if (mounted) setState(() => err = '$e'); }); _loadReviews(); }
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final s = Provider.of<AppState>(context);
    final k = '${s.currency}|${s.checkin}|${s.checkout}|${s.rooms}';
    if (k != _key) { _key = k; _loadRates(); }
  }
  Future<void> _loadRates() async {
    final request = ++rateRequest;
    setState(() { rooms = null; ratesError = null; });
    try {
      final r = await api.rates(widget.id);
      if (r is! Map || r['rooms'] is! List) throw StateError('Invalid room response');
      if (mounted && request == rateRequest) setState(() => rooms = r['rooms']);
    } catch (e) {
      if (mounted && request == rateRequest) setState(() { rooms = []; ratesError = '$e'; });
    }
  }

  Map? get lowest { Map? best; for (final r in rooms ?? []) { for (final x in r['rates']) { if (best == null || (x['price'] as num) < (best['price'] as num)) best = x; } } return best; }
  void toRooms() => Scrollable.ensureVisible(roomsKey.currentContext!, duration: const Duration(milliseconds: 400));

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>(), wide = R.wide(context), desk = R.desktop(context), p = R.pad(context);
    if (err != null) return Scaffold(appBar: topBar(context, 'Stay'), body: Empty('Couldn’t load this stay', body: err));
    if (h == null) return Scaffold(appBar: topBar(context, ''), body: const Center(child: TravelLoading()));
    final hh = h!;
    final photos = ((hh['photos'] as List?) ?? [hh['photo']]).cast<String?>();
    final lo = lowest;
    final rules = _rules(hh['policies']);

    final gallery = wide
        ? Padding(padding: EdgeInsets.fromLTRB(p, 12, p, 0), child: SizedBox(height: desk ? 420 : 320, child: Row(children: [
            Expanded(flex: 2, child: GestureDetector(onTap: () => context.push('/hotel/${widget.id}/photos'), child: Photo(photos.isNotEmpty ? photos[0] : null, radius: 20))),
            const SizedBox(width: 8),
            Expanded(child: Column(children: [for (final i in [1, 2]) Expanded(child: Padding(padding: EdgeInsets.only(bottom: i == 1 ? 8 : 0), child: GestureDetector(onTap: () => context.push('/hotel/${widget.id}/photos'), child: Photo(photos.length > i ? photos[i] : null, radius: 20))))])),
            const SizedBox(width: 8),
            Expanded(child: Column(children: [for (final i in [3, 4]) Expanded(child: Padding(padding: EdgeInsets.only(bottom: i == 3 ? 8 : 0), child: GestureDetector(onTap: () => context.push('/hotel/${widget.id}/photos'), child: Photo(photos.length > i ? photos[i] : null, radius: 20))))])),
          ])))
        : SizedBox(height: 300, child: Stack(children: [
            PageView.builder(itemCount: photos.isEmpty ? 1 : photos.length, onPageChanged: (i) => setState(() => photo = i), itemBuilder: (_, i) => GestureDetector(onTap: () => context.push('/hotel/${widget.id}/photos'), child: Photo(photos.isEmpty ? null : photos[i], radius: 0))),
            Positioned(left: 12, top: MediaQuery.paddingOf(context).top + 8, child: RoundIcon(Icons.chevron_left_rounded, size: 40, onTap: () => context.canPop() ? context.pop() : context.go('/'))),
            Positioned(right: 12, top: MediaQuery.paddingOf(context).top + 8, child: Row(children: [RoundIcon(Icons.ios_share, size: 40, onTap: _share), const SizedBox(width: 8), FavButton(widget.id, size: 40)])),
            Positioned(right: 12, bottom: 12, child: Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4), decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(99)), child: Text('${photo + 1} / ${hh['photoCount'] ?? photos.length}', style: const TextStyle(color: Colors.white, fontSize: 12)))),
          ]));

    final main = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _title(hh, s),
      _sec('Rooms and prices', key: roomsKey, child: ratesError != null ? Empty('Unable to load rooms', body: ratesError, action: Btn('Retry rooms', onTap: _loadRates)) : rooms == null ? const SizedBox(height: 100, child: Center(child: TravelLoading())) : rooms!.isEmpty ? Text('No rooms left for these dates. Try other dates.', style: metaStyle(14)) : Column(children: [for (final r in rooms!) _room(r as Map, hh, s)])),
      _sec('About this stay', child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('${hh['description'] ?? ''}', maxLines: more ? null : 4, overflow: more ? null : TextOverflow.ellipsis, style: const TextStyle(fontSize: 14.5, height: 1.5, color: C.ink2)),
        TextButton(onPressed: () => setState(() => more = !more), style: TextButton.styleFrom(padding: EdgeInsets.zero), child: Text(more ? 'Show less' : 'Read more', style: lato(size: 14, color: C.red, weight: FontWeight.w800))),
        if (hh['checkIn'] != null) Row(children: [Expanded(child: _fact(Icons.login, 'Check-in', 'From ${hh['checkIn']}')), const SizedBox(width: 8), Expanded(child: _fact(Icons.logout, 'Check-out', 'By ${hh['checkOut'] ?? ''}'))]),
      ])),
      _sec('Amenities', see: '/hotel/${widget.id}/amenities', child: LayoutBuilder(builder: (context, constraints) { final cols = constraints.maxWidth < 300 ? 2 : 3; final width = (constraints.maxWidth - (cols - 1) * 8) / cols; return Wrap(spacing: 8, runSpacing: 8, children: [for (final f in ((hh['facilities'] as List?) ?? []).whereType<String>().take(12)) SizedBox(width: width, child: CardBox(padding: const EdgeInsets.all(8), child: Column(children: [const Icon(Icons.check_circle_outline, color: C.red), const SizedBox(height: 6), Text(f, textAlign: TextAlign.center, style: metaStyle(12))])))]); })),
      _sec('Guest reviews', see: '/hotel/${widget.id}/reviews', child: _reviews(hh)),
      _sec('Location', see: '/hotel/${widget.id}/map', seeLabel: 'Bigger map', child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (hh['lat'] != null) ClipRRect(borderRadius: BorderRadius.circular(16), child: SizedBox(height: 200, child: LiveMap(hotels: [hh], centre: hh, zoom: 14, single: true))),
        const SizedBox(height: 10), Text('${hh['address'] ?? ''}', style: const TextStyle(fontWeight: FontWeight.w600)),
        for (final n in ((hh['nearby'] as List?) ?? [])) Padding(padding: const EdgeInsets.only(top: 8), child: Row(children: [Icon(nearIcon(n['type']), size: 18, color: C.red), const SizedBox(width: 8), Expanded(child: Text('${n['name']}')), Text('${n['distanceKm']} km', style: metaStyle())])),
        const SizedBox(height: 10),
        Btn('Directions', ghost: true, small: true, icon: Icons.directions_outlined, onTap: () => launchUrl(Uri.parse('https://www.google.com/maps/dir/?api=1&destination=${hh['lat']},${hh['lng']}'), mode: LaunchMode.externalApplication)),
      ])),
      if (rules.isNotEmpty) _sec('House rules', child: Column(children: [
        for (final r in rules) ListTile(
          contentPadding: EdgeInsets.zero, dense: true,
          leading: const Icon(Icons.rule, color: C.red),
          title: r.key.isEmpty ? Text(r.value) : Text(r.key, style: const TextStyle(fontWeight: FontWeight.w700)),
          subtitle: r.key.isEmpty ? null : Text(r.value),
        ),
      ])),
      if (hh['info'] is Map) _sec('Property info', child: Column(children: [for (final e in (hh['info'] as Map).entries.where((e) => e.value != null)) Padding(padding: const EdgeInsets.symmetric(vertical: 5), child: Row(children: [Expanded(child: Text('${e.key}', style: metaStyle(14))), Text('${e.value}', style: const TextStyle(fontWeight: FontWeight.w600))]))])),
      if ((hh['faqs'] as List?)?.isNotEmpty == true) _sec('Questions', child: Column(children: [for (final f in hh['faqs']) ExpansionTile(tilePadding: EdgeInsets.zero, title: Text('${f['q']}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5)), children: [Align(alignment: Alignment.centerLeft, child: Padding(padding: const EdgeInsets.only(bottom: 12), child: Text('${f['a']}', style: metaStyle(14))))])])),
      Wrap(spacing: 8, runSpacing: 8, children: [Pill('More stays in ${hh['city'] ?? 'this city'}', onTap: () => context.push(Uri(path: '/search', queryParameters: {'place': '${hh['city']}', if (hh['lat'] != null) 'lat': '${hh['lat']}', if (hh['lng'] != null) 'lng': '${hh['lng']}'}).toString())), Pill('Couple friendly nearby', onTap: () => context.push('/near/couple-friendly'))]),
    ]);

    final side = CardBox(padding: const EdgeInsets.all(18), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text('Lowest price tonight', style: metaStyle()),
      Text.rich(TextSpan(children: [TextSpan(text: lo == null ? '…' : money(toNum(lo['price']), lo['currency'] ?? s.currency), style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800)), TextSpan(text: ' / night', style: metaStyle())])),
      if (lo != null) Text(lo['refundable'] == true ? 'Free cancellation till ${lo['freeCancelUntil'] ?? ''}' : 'Non-refundable', style: TextStyle(fontSize: 13, color: lo['refundable'] == true ? C.green : C.red)),
      const SizedBox(height: 12),
      Row(children: [Expanded(child: _pick('Check-in', fmtShort(s.checkin), '/calendar')), const SizedBox(width: 6), Expanded(child: _pick('Check-out', fmtShort(s.checkout), '/calendar'))]),
      const SizedBox(height: 6), _pick('Guests', s.guestsLabel, '/guests'),
      const SizedBox(height: 12), Btn('See rooms', onTap: toRooms),
      const SizedBox(height: 10),
      for (final (i, t) in [(Icons.verified_user_outlined, 'Check-in guaranteed'), (Icons.bolt, 'Instant confirmation'), (Icons.support_agent, 'Support 24x7')]) Padding(padding: const EdgeInsets.only(top: 6), child: Row(children: [Icon(i, size: 16, color: C.green), const SizedBox(width: 8), Text(t, style: metaStyle(13))])),
    ]));

    return Scaffold(
      appBar: wide ? topBar(context, '${hh['name']}', actions: [IconButton(onPressed: _share, icon: const Icon(Icons.ios_share)), Padding(padding: const EdgeInsets.only(right: 12), child: FavButton(widget.id))]) : null,
      body: ListView(controller: scroll, padding: EdgeInsets.zero, children: [
        MaxWidth(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          gallery,
          Padding(padding: EdgeInsets.symmetric(horizontal: p), child: desk ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: main), const SizedBox(width: 28), SizedBox(width: 340, child: Padding(padding: const EdgeInsets.only(top: 20), child: side))]) : main),
          const Ending(),
        ])),
      ]),
      bottomNavigationBar: desk ? null : BottomBar(
        price: lo == null ? '…' : money(toNum(lo['price']), lo['currency'] ?? s.currency),
        sub: lo == null ? 'per night · ${s.guestsLabel}' : (lo['refundable'] == true ? 'Free cancellation · per night' : 'per night · all-in · ${s.guestsLabel}'),
        button: GoBtn('See rooms', onTap: toRooms),
      ),
    );
  }

  void _share() => Share.share('${h?['name']} on ${Config.brand}: ${Config.siteUrl}/hotel/${widget.id}');

  Widget _title(Map hh, AppState s) => Padding(padding: const EdgeInsets.only(top: 18), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Row(children: [Text('${hh['type'] ?? 'Hotel'}', style: metaStyle(13)), if (hh['stars'] != null) ...[const SizedBox(width: 6), Stars(n: (hh['stars'] as num).toInt(), size: 14)]]),
    const SizedBox(height: 4), Text('${hh['name']}', style: display(R.wide(context) ? 30 : 23)),
    const SizedBox(height: 6),
    InkWell(onTap: () => context.push('/hotel/${widget.id}/reviews'), child: Row(children: [
      Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3), decoration: BoxDecoration(color: C.red, borderRadius: BorderRadius.circular(8)), child: Text('${hh['rating'] ?? '–'}', style: lato(size: 14, weight: FontWeight.w900, color: Colors.white))),
      const SizedBox(width: 8), Text('${hh['ratingLabel'] ?? 'Guest rating'} · ${hh['reviewCount'] ?? 0} reviews', style: const TextStyle(fontWeight: FontWeight.w600, decoration: TextDecoration.underline)),
    ])),
    const SizedBox(height: 6),
    Text([hh['address'] ?? hh['area'], if (hh['distanceKm'] != null) '${hh['distanceKm']} km away'].where((x) => x != null).join(' · '), style: metaStyle(14)),
    if ((hh['tags'] as List?)?.isNotEmpty == true) Padding(padding: const EdgeInsets.only(top: 10), child: Wrap(spacing: 6, runSpacing: 6, children: [for (final t in hh['tags']) Tag('$t')])),
  ]));

  Widget _sec(String t, {required Widget child, Key? key, String? see, String seeLabel = 'See all'}) => Container(key: key, margin: const EdgeInsets.only(top: 22), padding: const EdgeInsets.only(top: 20), decoration: const BoxDecoration(border: Border(top: BorderSide(color: C.soft, width: 8))), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
    Row(children: [Expanded(child: Text(t, style: h2(20))), if (see != null) InkWell(onTap: () => context.push(see), child: Row(children: [Text(seeLabel, style: lato(size: 14, weight: FontWeight.w700, color: C.navy)), const Icon(Icons.chevron_right_rounded, size: 18, color: C.navy)]))]),
    const SizedBox(height: 12), child,
  ]));

  Widget _fact(IconData i, String l, String v) => Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: C.soft, borderRadius: BorderRadius.circular(14)), child: Row(children: [Icon(i, size: 18, color: C.red), const SizedBox(width: 8), Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(l, style: metaStyle(12)), Text(v, style: const TextStyle(fontWeight: FontWeight.w700))])]));
  Widget _pick(String l, String v, String route) => InkWell(onTap: () => context.push(route), child: Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: C.soft, borderRadius: BorderRadius.circular(12)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(l, style: metaStyle(12)), Text(v, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700))])));

  Widget _room(Map r, Map hh, AppState s) => CardBox(margin: const EdgeInsets.only(bottom: 14), padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
    Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Photo(((r['photos'] as List?) ?? []).isNotEmpty ? r['photos'][0] : null, height: 84, width: 104, radius: 12),
      const SizedBox(width: 12),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (r['recommended'] == true) const Padding(padding: EdgeInsets.only(bottom: 4), child: Tag('Best value', color: C.red, bg: C.redTint)),
        Text('${r['name']}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5)),
        Text([r['size'], r['bed'], if (r['maxOccupancy'] != null) 'Up to ${r['maxOccupancy']} guests'].where((x) => x != null).join(' · '), style: metaStyle()),
        TextButton(onPressed: () => context.push('/hotel/${widget.id}/room/${r['roomId']}'), style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(0, 30)), child: Text('Room details', style: lato(size: 13.5, color: C.red, weight: FontWeight.w800))),
      ])),
    ]),
    const Divider(height: 20),
    for (final x in r['rates']) Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: Row(children: [
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('${x['boardName'] ?? x['name']}', style: const TextStyle(fontWeight: FontWeight.w700)),
        Text(x['refundable'] == true ? 'Free cancellation${x['freeCancelUntil'] != null ? ' till ${x['freeCancelUntil']}' : ''}' : 'Non-refundable', style: TextStyle(fontSize: 12.5, color: x['refundable'] == true ? C.green : C.red)),
        ...rateExtras(x as Map),
        if (x['payAtHotel'] == true) const Text('Pay at hotel available', style: TextStyle(fontSize: 12.5, color: C.green)),
      ])),
      Column(crossAxisAlignment: CrossAxisAlignment.end, children: [Text(money(toNum(x['price']), x['currency'] ?? s.currency), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)), Text('per night', style: metaStyle(11.5))]),
      const SizedBox(width: 10),
      GoBtn('Select', onTap: () => startBooking(context, hh, r, x as Map)),
    ])),
  ]));

  Widget _reviews(Map hh) {
    if (reviewsBusy) return const Text('Loading guest reviews…');
    if (reviewsFailed) return Btn('Retry reviews', ghost: true, onTap: _loadReviews);
    final scores = ((rv?['scores'] ?? hh['scores']) as Map?) ?? {};
    final raw = rv?['items'] ?? rv?['reviews'];
    final items = raw is List ? raw.whereType<Map>().toList() : <Map>[];
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      for (final e in scores.entries) Padding(padding: const EdgeInsets.symmetric(vertical: 4), child: Row(children: [SizedBox(width: 110, child: Text('${e.key}', style: metaStyle(13))), Expanded(child: ClipRRect(borderRadius: BorderRadius.circular(9), child: LinearProgressIndicator(value: ((toNum(e.value) ?? 0) / 10).toDouble(), minHeight: 7, backgroundColor: C.soft, color: C.green))), const SizedBox(width: 8), Text('${e.value}', style: const TextStyle(fontWeight: FontWeight.w700))])),
      const SizedBox(height: 8),
      for (final r in items.take(2)) CardBox(margin: const EdgeInsets.only(top: 8), padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(
            child: Text.rich(
              TextSpan(children: [
                TextSpan(
                  text: '${r['name'] ?? ''}',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                TextSpan(
                  text: ' · ${r['type'] ?? ''} · ${r['date'] ?? ''}',
                  style: metaStyle(),
                ),
              ]),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '${r['score'] ?? ''}',
            style: const TextStyle(fontWeight: FontWeight.w800, color: C.green),
          ),
        ]),
        if (r['pros'] != null) Padding(padding: const EdgeInsets.only(top: 6), child: Text('${r['pros']}', style: const TextStyle(height: 1.4))),
      ])),
    ]);
  }
}
