import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:lmd_app/widgets/discovery.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../app/config.dart';
import '../app/responsive.dart';
import '../app/theme.dart';
import '../data/api.dart';
import '../data/discovery_card.dart';
import '../services/format.dart';
import '../services/location.dart';
import '../state/app_state.dart';
import '../widgets/ending.dart';
import '../widgets/hotel_cards.dart';
import '../widgets/paged.dart';
import '../widgets/shell.dart';
import '../widgets/stay_types.dart';
import '../widgets/ui.dart';

/// Stay types under the search box → nearest-first search of that type.
/// "What kind of travel are you looking for?" → search with the matching filters.
const travelKinds = [
  ('business', 'Business trip', Icons.work_outline_rounded, C.sand, C.amber),
  ('family', 'Family stay', Icons.family_restroom_rounded, C.tealTint, C.teal),
  ('group', 'Group stay', Icons.groups_outlined, C.orangeTint, C.orange),
  ('roadtrip', 'Road trip', Icons.directions_car_outlined, C.greenTint, C.green),
  ('pet', 'With my pets', Icons.pets_outlined, C.greenTint, C.green),
];

/// "What's the last minute plan?" → travel ideas.
const ideaTiles = [('weekend', 'Weekend nearby', '/idea/short'), ('next', 'Next weekend', '/idea/next'), ('long', 'Long weekend', '/idea/long'), ('tonight', 'Tonight, after office', '/near?tonight=1'), ('solo', 'Solo trips', '/idea/solo'), ('couple', 'Couple getaways', '/idea/couple'), ('family', 'Family trips', '/idea/family'), ('spiritual', 'Spiritual getaways', '/idea/spiritual')];

/// "Popular ways to stay" chips.
const waysToStay = [
  ('Couple friendly hotels', Icons.favorite_border_rounded, '/near/couple-friendly'), ('Pet friendly hotels', Icons.pets_outlined, '/near/pet-friendly'),
  ('Family hotels', Icons.groups_outlined, '/near/family'), ('Hotels with pool', Icons.pool_rounded, '/near/pool'),
  ('Hourly hotels', Icons.schedule_rounded, '/near/hourly'), ('5-star hotels', Icons.star_border_rounded, '/near/5-star'),
  ('Villas', Icons.home_outlined, '/search?type=villa'), ('Luxury villas', Icons.workspace_premium_outlined, '/search?type=luxury-villa'),
  ('Resorts', Icons.beach_access_outlined, '/search?type=resort'), ('Camping', Icons.change_history_rounded, '/search?type=camping'),
  ('Homestays', Icons.cottage_outlined, '/search?type=homestay'), ('BnB stays', Icons.coffee_outlined, '/search?type=homestay&filters=bf'),
];

const popularCities = ['Pune', 'Mumbai', 'Goa', 'Bengaluru', 'Delhi', 'Jaipur', 'Lonavala'];
const peopleCircles = [('family', 'Family', Icons.home_outlined), ('friends', 'Friends', Icons.groups_outlined), ('batchmates', 'Batchmates', Icons.work_outline_rounded), ('school', 'School buddies', Icons.star_border_rounded), ('alumni', 'Alumni', Icons.public), ('oldfriends', 'Old buddies', Icons.favorite_border_rounded)];


class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final luxury = Paged((o) => api.nearby({'offset': o, 'stars': '5', 'type': 'hotel'}));
  late final near = Paged((o) => api.nearby({'offset': o}));
  final nearScroll = ScrollController();
  List? ga, ds; List<Map<String, dynamic>> placePreviews = []; List gr = []; Map? upcoming, impact; bool locating = false, moreWays = false;
  String _key = '';

  @override
  void initState() {
    super.initState();
    nearScroll.addListener(() => near.onScroll(nearScroll));
    near.addListener(() { if (mounted) setState(() {}); });
    luxury.addListener(() { if (mounted) setState(() {}); });
    _upcoming();
    _loadPlacePreviews();
  }

  Future<void> _loadPlacePreviews() async {
    try {
      final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
      final paths = manifest.listAssets()
          .where((path) => path.startsWith('assets/images/places/') && path.toLowerCase().endsWith('.jpg') && !path.endsWith('/hotel.jpg'))
          .toList()
        ..sort();
      final places = paths.map((path) {
        final file = path.substring(path.lastIndexOf('/') + 1);
        final slug = file.substring(0, file.lastIndexOf('.'));
        final name = slug == 'newyork'
            ? 'New York'
            : slug.split(RegExp(r'[_-]+')).map((part) => part.isEmpty ? part : '${part[0].toUpperCase()}${part.substring(1)}').join(' ');
        return <String, dynamic>{'name': name, 'photo': 'asset:places/$file', 'preview': true};
      }).toList();
      if (mounted) setState(() => placePreviews = places);
    } catch (_) {
      // The API cards can still render if the asset manifest is unavailable.
    }
  }

  @override
  void dispose() { nearScroll.dispose(); near.dispose(); luxury.dispose(); super.dispose(); }

  /// The guest's next stay (confirmed, check-out today or later).
  void _upcoming() => api.bookings().then((r) {
    final list = (r is List ? r : []).where((b) => b['status'] != 'CANCELLED' && b['status'] != 'FAILED' && '${b['dates']?['checkout'] ?? ''}'.compareTo(todayIso()) >= 0).toList()
      ..sort((a, b) => '${a['dates']?['checkin']}'.compareTo('${b['dates']?['checkin']}'));
    if (mounted) setState(() => upcoming = list.isEmpty ? null : list.first as Map);
  }).catchError((_) {});

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final s = Provider.of<AppState>(context);
    final k = '${s.point}|${s.currency}|${s.checkin}|${s.checkout}|${s.query()['occupancies']}';
    if (k != _key) { _key = k; _load(); }
  }

  int _loadGeneration = 0;
  bool gaError = false, dsError = false, reviewsBusy = true, reviewsError = false;
  Future<void> _load() async {
    final generation = ++_loadGeneration;
    _upcoming();
    setState(() { ga = null; ds = null; gaError = false; dsError = false; reviewsBusy = true; reviewsError = false; });
    await Future.wait<void>([
      if (api.s.point != null) ...[near.reset(), luxury.reset()],
      api.getaways().then<void>((r) { if (mounted && generation == _loadGeneration) setState(() => ga = r is List ? r : []); }).catchError((Object e) { if (mounted && generation == _loadGeneration) setState(() { ga = []; gaError = true; }); }),
      api.destinations().then<void>((r) { if (mounted && generation == _loadGeneration) setState(() => ds = r is List ? r : []); }).catchError((Object e) { if (mounted && generation == _loadGeneration) setState(() { ds = []; dsError = true; }); }),
      api.guestReviews().then<void>((r) { if (mounted && generation == _loadGeneration) setState(() { final items = r is List ? r : r is Map ? (r['items'] ?? r['reviews']) : null; gr = items is List ? items.whereType<Map>().toList() : []; reviewsError = items is! List; reviewsBusy = false; }); }).catchError((Object e) { if (mounted && generation == _loadGeneration) setState(() { reviewsError = true; reviewsBusy = false; }); }),
      api.impact().then<void>((r) { if (r is Map && mounted && generation == _loadGeneration) setState(() => impact = r); }).catchError((Object e) {}),
    ]);
  }

  // Travel Together card -> existing circle keys (confirm 'riders' is valid in your newtrip screen)
  static const _circleFor = {
    'school-reunion': 'school', 'alumni-getaway': 'alumni', 'riding-adventures': 'friends',
    'campus-crew': 'batchmates', 'friends-reunited': 'oldfriends', 'create-your-crew': 'friends',
  };

  // Trip Ideas cards that already have a working screen
  static const _ideaRoute = {
    'weekend-nearby': '/idea/short', 'next-weekend': '/idea/next', 'long-weekend': '/idea/long',
    'couple-escape': '/idea/couple', 'after-office': '/near?tonight=1', 'one-night-away': '/near?tonight=1',
  };

  void _onCard(Map g, Map c) {
    final group = '${g['id']}', card = '${c['id']}';
    if (group == 'travel-together') {
      context.push('/newtrip?circle=${_circleFor[card] ?? 'group'}');
    } else {
      context.push(Uri(path: '/discover', queryParameters: {'group': group, 'card': card}).toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final p = R.pad(context);
    final city = s.where?['city'] ?? 'you';
    final getawayItems = (ga ?? const []).whereType<Map>().toList();
    final destinationItems = ds == null ? <Map>[] : _worldFirst(ds!, s).whereType<Map>().toList();
    return Scaffold(backgroundColor: Colors.white, body: RefreshIndicator(onRefresh: _load, child: ListView(padding: EdgeInsets.zero, children: [
      _hero(context, s),
      MaxWidth(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _resume(context, s, p),
        if (s.point == null && s.locTried) Padding(padding: EdgeInsets.fromLTRB(p, 20, p, 0), child: _locationCard(context, s)),
        SectionHead('Nearby stay deals', top: 14, sub: 'Nearest first, live right now', seeAll: '/near'),
        near.items.isEmpty && near.busy
            ? const SizedBox(height: 4)
            : near.items.isEmpty
                ? Padding(padding: EdgeInsets.symmetric(horizontal: p), child: near.error != null ? Btn('Retry loading stays', ghost: true, onTap: () => near.reset()) : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(s.point == null ? 'Choose a location to find nearby stays.' : 'No available stays found for this search.', style: metaStyle(14)), const SizedBox(height: 8), Btn(s.point == null ? 'Choose location' : 'Explore other stays', ghost: true, onTap: () => context.push(s.point == null ? '/search' : '/near'))]))
                : Rail(controller: nearScroll, height: 320, children: [for (final h in near.items) HotelCard(h, kind: 'rail'), if (near.busy) const SizedBox(width: 12)]),


        const SectionHead('Best luxury deals near you', seeAll: '/near/5-star'),
        _stayRail(luxury),
        const SectionHead('What’s the plan tonight?'),
        Rail(height: 118, gap: 10, children: [for (final (k, l, i, bg, fg) in travelKinds) _PlanTile(label: l, icon: i, bg: bg, fg: fg, onTap: () => context.push('/search?for=$k&title=${Uri.encodeComponent(l)}'))]),

        SectionHead('Weekend getaways', sub: getawayItems.isEmpty ? 'Photo previews from our place library' : 'Short drives from $city', seeAll: '/getaways'),
        ga == null && !gaError
            ? Rail(height: 285, children: List.generate(3, (_) => const Skeleton(width: 220, height: 275, radius: 22)))
            : getawayItems.isNotEmpty
                ? Rail(height: 285, children: [for (final c in getawayItems.take(10)) CityCard(c)])
                : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    if (gaError) Padding(padding: EdgeInsets.fromLTRB(p, 0, p, 10), child: Btn('Retry getaways', ghost: true, onTap: _load)),
                    if (placePreviews.isNotEmpty)
                      Rail(height: 285, children: [for (final c in placePreviews) CityCard(c)])
                    else
                      Padding(padding: EdgeInsets.symmetric(horizontal: p), child: Text('No getaway photos are available yet.', style: metaStyle(14))),
                  ]),

        SectionHead('Popular destinations', sub: destinationItems.isEmpty ? 'Photo previews from our place library' : 'Explore nearby destinations', seeAll: '/destinations', seeLabel: 'All'),
        ds == null && !dsError
            ? Padding(padding: EdgeInsets.symmetric(horizontal: p), child: const Skeleton(height: 176, radius: 20))
            : destinationItems.isNotEmpty
                ? CardGrid(pad: p, cols: R.cols(context, phone: 1, tablet: 2, desktop: 3), children: [for (final c in destinationItems.take(4)) DestCard(c)])
                : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    if (dsError) Padding(padding: EdgeInsets.fromLTRB(p, 0, p, 10), child: Btn('Retry destinations', ghost: true, onTap: _load)),
                    if (placePreviews.isNotEmpty)
                      CardGrid(pad: p, cols: R.cols(context, phone: 1, tablet: 2, desktop: 3), children: [for (final c in placePreviews.take(4)) DestCard(c)])
                    else
                      Padding(padding: EdgeInsets.symmetric(horizontal: p), child: Text('No destination photos are available yet.', style: metaStyle(14))),
                  ]),

        DiscoveryRows(groups: discoveryGroups, onSelect: _onCard, hide: const {'explore', 'trip-ideas', 'chase-the-moment', 'escape-the-everyday'}),

        // purpose
        Padding(padding: EdgeInsets.fromLTRB(p, 30, p, 0), child: Container(padding: const EdgeInsets.fromLTRB(18, 16, 18, 18), decoration: BoxDecoration(color: C.soft, borderRadius: BorderRadius.circular(20)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [Container(width: 36, height: 36, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)), child: const Icon(Icons.eco_outlined, size: 20, color: C.navy)), const SizedBox(width: 8), Text('Purpose in every booking', style: lato(size: 13, weight: FontWeight.w700, color: C.meta))]),
          const SizedBox(height: 10),
          Row(children: [for (final (i, t) in [(Icons.apartment_rounded, 'Existing rooms, no new builds'), (Icons.eco_outlined, 'Lower carbon per stay'), (Icons.groups_outlined, 'Local hosts supported')]) Expanded(child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 4), padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
            child: Column(children: [Icon(i, size: 22, color: C.green), const SizedBox(height: 6), Text(t, textAlign: TextAlign.center, style: lato(size: 12.5, weight: FontWeight.w700, height: 1.25))]),
          ))]),
        ]))),

        ...[
          const SectionHead('Loved by guests', sub: 'Verified reviews after every stay'),
          if (reviewsBusy && gr.isEmpty) const SizedBox(height: 4) else if (reviewsError && gr.isEmpty) Padding(padding: EdgeInsets.symmetric(horizontal: p), child: Btn('Retry reviews', ghost: true, onTap: _load)) else if (gr.isEmpty && impact?['reviewScore'] == null) Padding(padding: EdgeInsets.symmetric(horizontal: p), child: Text('No guest reviews available yet.', style: metaStyle(14))) else Rail(height: 300, gap: 12, children: [
            if (impact?['reviewScore'] != null) _ScoreCard(impact!),
            for (final (i, r) in gr.take(6).indexed) _ReviewCard(r as Map, i),
          ]),
        ],

        const SectionHead('True last minute stays, ', accent: 'all in one place'),
        Padding(padding: EdgeInsets.symmetric(horizontal: p), child: Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: C.soft, borderRadius: BorderRadius.circular(18)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Every nearby stay, live in one app.', style: lato(size: 14.5, weight: FontWeight.w700, height: 1.45)),
          const SizedBox(height: 6),
          Text('Our vision: a world where anyone finds the right stay in minutes, in rooms that already exist, so every trip leaves a lighter footprint.', style: lato(size: 14.5, color: C.ink2, height: 1.45)),
          const SizedBox(height: 10),
          Row(children: [for (final (i, t) in [(Icons.bolt_rounded, 'Confirmed instantly'), (Icons.verified_user_outlined, 'Check-in guaranteed'), (Icons.schedule_rounded, 'Support 24x7')]) Expanded(child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 4), padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
            child: Column(children: [Icon(i, size: 20, color: C.red), const SizedBox(height: 5), Text(t, textAlign: TextAlign.center, style: lato(size: 12, weight: FontWeight.w700, height: 1.25))]),
          ))]),
        ]))),

        // the LMD promise
        Padding(padding: EdgeInsets.fromLTRB(p, 40, p, 0), child: Column(children: [
          const Headline([('The ', false), ('LMD', true), (' promise', false)], size: 22, align: TextAlign.center),
          const SizedBox(height: 18),
          LayoutBuilder(builder: (context, constraints) {
            final items = [(Icons.bolt_rounded, 'Last-minute prices', 'Live prices, no extras'), (Icons.verified_user_outlined, 'Check-in guaranteed', 'Rebook or refund'), (Icons.replay_rounded, 'Refunds, tracked', 'Track every refund'), (Icons.chat_bubble_outline_rounded, 'Real people, 24/7', 'Call, chat or email')];
            final columns = constraints.maxWidth < 520 ? 2 : 4;
            const gap = 12.0;
            final width = (constraints.maxWidth - gap * (columns - 1)) / columns;
            return Wrap(alignment: WrapAlignment.center, spacing: gap, runSpacing: 14, children: [for (final (i, t, sub) in items) SizedBox(width: width, child: Column(children: [
              Container(width: 48, height: 48, decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, border: Border.all(color: const Color(0xFFF3C4CA), width: 1.5)), child: Icon(i, color: C.red, size: 22)),
              const SizedBox(height: 8), Text(t, textAlign: TextAlign.center, style: lato(size: 13, weight: FontWeight.w800, height: 1.2)),
              const SizedBox(height: 3), Text(sub, textAlign: TextAlign.center, style: metaStyle(11)),
            ]))]);
          }),
        ])),

        // impact
        Padding(padding: EdgeInsets.fromLTRB(p, 34, p, 0), child: Container(padding: const EdgeInsets.fromLTRB(18, 20, 18, 18), decoration: BoxDecoration(color: C.soft, borderRadius: BorderRadius.circular(28)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Headline([('Transforming ', false), ('hospitality', true), (', one ', false), ('last minute', true), (' stay at a time.', false)], size: 22),
          const SizedBox(height: 12),
          Row(children: [for (final (v, l) in [('${impact?['nights'] ?? '—'}', 'Nights brought to life'), ('${impact?['travellers'] ?? '—'}', 'Travellers connected'), ('CO₂', 'Lowered every stay')]) Expanded(child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 4), padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [FittedBox(child: Text(v, style: lato(size: 20, weight: FontWeight.w900))), const SizedBox(height: 4), Text(l, style: lato(size: 12.5, color: C.ink2, height: 1.3))]),
          ))]),
        ]))),

        // partner + support
        Padding(padding: EdgeInsets.fromLTRB(p, 30, p, 0), child: Column(children: [
          _DuoTile(icon: Icons.apartment_rounded, title: 'Partner with us', sub: 'Transparent commission per booking, no other charges', red: true, onTap: () => context.push('/partner')),
          const SizedBox(height: 10),
          _DuoTile(icon: Icons.chat_bubble_outline_rounded, title: 'Support, 24x7', sub: Config.supportEmail, onTap: () => context.push('/contact')),
        ])),

        const Ending(),
      ])),
    ])));
  }

  /// Destinations: other countries first when the guest is in India (the design shows world cities).
  List _worldFirst(List l, AppState s) => l.whereType<Map>().where((c) => '${c['country']}'.toLowerCase() == 'india').toList();

  Widget _stayRail(Paged data) => data.items.isEmpty
      ? Padding(padding: const EdgeInsets.symmetric(horizontal: 20), child: data.busy ? const SizedBox(height: 4) : data.error != null ? Btn('Retry loading stays', ghost: true, onTap: () => data.reset()) : Text('No matching live stays for these dates.', style: metaStyle(14)))
      : Rail(height: 320, children: [for (final h in data.items.take(10)) HotelCard(h, kind: 'rail')]);

  void _openIdea(BuildContext context, String to) {
    if (to.startsWith('/near?tonight')) {
      final t = DateTime.now();
      context.read<AppState>().update((x) { x.checkin = iso(t); x.checkout = iso(t.add(const Duration(days: 1))); });
      context.push('/near');
    } else {
      context.push(to);
    }
  }

  Widget _hero(BuildContext context, AppState s) {
    final wide = R.wide(context);
    return Container(color: Colors.white, padding: EdgeInsets.fromLTRB(R.pad(context), MediaQuery.paddingOf(context).top + 12, R.pad(context), 16), child: MaxWidth(max: 1080, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        GestureDetector(onTap: () => context.go('/'), child: const LogoMark(color: C.red)),
        const Spacer(),
        Semantics(label: 'Account, location, currency and language', button: true, child: GestureDetector(onTap: () => context.go('/account'), child: Container(
          width: 42, height: 42, alignment: Alignment.center, decoration: BoxDecoration(color: C.soft, shape: BoxShape.circle, border: Border.all(color: C.border)),
          child: s.user != null ? Text('${(s.user?['firstName'] ?? 'G')}'.isEmpty ? 'G' : '${s.user!['firstName']}'[0].toUpperCase(), style: lato(size: 17, weight: FontWeight.w900, color: C.red)) : const Icon(Icons.person_outline_rounded, color: C.red, size: 21),
        ))),
      ]),
      SizedBox(height: wide ? 22 : 18),
      Text.rich(TextSpan(children: [
        TextSpan(text: 'True ', style: lato(size: wide ? 38 : 27, weight: FontWeight.w900, color: C.ink, height: 1.15, spacing: -.5)),
        TextSpan(text: 'Last Minute Stay', style: lato(size: wide ? 38 : 27, weight: FontWeight.w400, style: FontStyle.italic, color: C.red, height: 1.15)),
        TextSpan(text: ' Deals For You', style: lato(size: wide ? 38 : 27, weight: FontWeight.w900, color: C.ink, height: 1.15, spacing: -.5)),
      ]), textAlign: TextAlign.center),
      SizedBox(height: wide ? 22 : 18),
      const SearchBox(),
      const StayTypes(),
    ])));
  }

  Widget _resume(BuildContext context, AppState s, double p) {
    final items = <Widget>[];
    if (upcoming != null) {
      final b = upcoming!, h = (b['hotel'] as Map?) ?? {}, d = (b['dates'] as Map?) ?? {};
      items.add(Material(color: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: const BorderSide(color: C.red, width: 1.5)), child: InkWell(borderRadius: BorderRadius.circular(18), onTap: () => context.push('/trips/${b['bookingId']}'), child: Padding(padding: const EdgeInsets.all(10), child: Row(children: [
        Photo(h['photo'], width: 58, height: 58, radius: 12), const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Your upcoming stay', style: metaStyle(12)),
          Text('${h['name'] ?? 'Your stay'}', maxLines: 1, overflow: TextOverflow.ellipsis, style: lato(size: 14.5, weight: FontWeight.w700)),
          Text('${fmtShort('${d['checkin'] ?? todayIso()}')} → ${fmtShort('${d['checkout'] ?? todayIso()}')}${h['checkIn'] != null ? ' · Check-in from ${h['checkIn']}' : ''}', maxLines: 1, overflow: TextOverflow.ellipsis, style: metaStyle(12)),
        ])),
        const Icon(Icons.chevron_right_rounded, size: 20),
      ])))));
    }
    if (items.isEmpty) return const SizedBox();
    return Padding(padding: EdgeInsets.fromLTRB(p, 10, p, 0), child: Column(children: [for (final (i, w) in items.indexed) Padding(padding: EdgeInsets.only(top: i == 0 ? 0 : 10), child: w)]));
  }

  Widget _locationCard(BuildContext context, AppState s) => RedCard(margin: EdgeInsets.zero, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
    Row(children: [const Icon(Icons.location_off_outlined, color: C.red), const SizedBox(width: 8), Expanded(child: Text('Turn on location, or pick a city', style: lato(size: 15, weight: FontWeight.w900)))]),
    const SizedBox(height: 4), Text('We use it to show live last minute stays closest to you.', style: metaStyle(13)),
    const SizedBox(height: 12),
    Row(children: [
      Expanded(child: Btn(locating ? 'Locating…' : 'Use my location', small: true, busy: locating, icon: Icons.my_location, onTap: () async { setState(() => locating = true); await locateMe(s); if (mounted) setState(() => locating = false); })),
      const SizedBox(width: 8),
      Expanded(child: Btn('Pick a city', small: true, ghost: true, icon: Icons.search, onTap: () => context.push('/location'))),
    ]),
  ]));
}

class _PlanTile extends StatelessWidget {
  const _PlanTile({required this.label, required this.icon, required this.bg, required this.fg, required this.onTap});
  final String label; final IconData icon; final Color bg, fg; final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => SizedBox(width: 132, child: Material(color: bg, borderRadius: BorderRadius.circular(20), child: InkWell(borderRadius: BorderRadius.circular(20), onTap: onTap, child: Padding(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
    Container(width: 46, height: 46, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)), child: Icon(icon, color: fg, size: 26)),
    Text(label, maxLines: 2, style: lato(size: 14.5, weight: FontWeight.w900, height: 1.2)),
  ])))));
}

class _WayChip extends StatelessWidget {
  const _WayChip({required this.label, required this.icon, required this.bg, required this.fg, required this.onTap, this.border = false});
  final String label; final IconData icon; final Color bg, fg; final VoidCallback onTap; final bool border;
  @override
  Widget build(BuildContext context) => Material(color: bg, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: border ? const BorderSide(color: C.border) : BorderSide.none), child: InkWell(borderRadius: BorderRadius.circular(14), onTap: onTap, child: Padding(padding: const EdgeInsets.all(10), child: Row(children: [
    Container(width: 34, height: 34, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10)), child: Icon(icon, size: 20, color: fg)),
    const SizedBox(width: 10),
    Expanded(child: Text(label, maxLines: 2, style: lato(size: 14.5, weight: FontWeight.w700, height: 1.2))),
  ]))));
}

class _DuoTile extends StatelessWidget {
  const _DuoTile({required this.icon, required this.title, required this.sub, required this.onTap, this.red = false});
  final IconData icon; final String title, sub; final VoidCallback onTap; final bool red;
  @override
  Widget build(BuildContext context) => Material(color: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: BorderSide(color: red ? C.red : C.border, width: red ? 1.5 : 1)), child: InkWell(borderRadius: BorderRadius.circular(18), onTap: onTap, child: Padding(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14), child: Row(children: [
    Container(width: 44, height: 44, decoration: BoxDecoration(color: C.soft, borderRadius: BorderRadius.circular(12)), child: Icon(icon, size: 19, color: C.navy)),
    const SizedBox(width: 12),
    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: lato(size: 16, weight: FontWeight.w900)), Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: metaStyle(13))])),
    const Icon(Icons.chevron_right_rounded, size: 18, color: C.meta),
  ]))));
}

/// Red score card: overall guest score, category bars, "would book again".
class _ScoreCard extends StatelessWidget {
  const _ScoreCard(this.i);
  final Map i;
  @override
  Widget build(BuildContext context) {
    final scores = (i['reviewScores'] as Map?) ?? {};
    return Container(width: 168, padding: const EdgeInsets.fromLTRB(16, 18, 16, 16), decoration: BoxDecoration(color: C.red, borderRadius: BorderRadius.circular(22)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text.rich(TextSpan(children: [TextSpan(text: '${i['reviewScore']}', style: lato(size: 52, weight: FontWeight.w900, color: Colors.white, height: 1)), TextSpan(text: '/10', style: lato(size: 20, color: Colors.white70))])),
      const Text('★★★★★', style: TextStyle(color: Color(0xFFFFD166), fontSize: 15, letterSpacing: 2)),
      Text('${i['reviewLabel'] ?? 'Very good'}', style: lato(size: 16, weight: FontWeight.w900, color: Colors.white)),
      if (i['reviewCount'] != null) Text('${i['reviewCount']} verified reviews', style: lato(size: 12.5, color: Colors.white)),
      const SizedBox(height: 8),
      for (final e in scores.entries.take(3)) Padding(padding: const EdgeInsets.only(bottom: 4), child: Column(children: [
        Row(children: [Expanded(child: Text('${e.key}', style: lato(size: 12, color: Colors.white))), Text('${e.value}', style: lato(size: 12, weight: FontWeight.w900, color: Colors.white))]),
        const SizedBox(height: 3),
        ClipRRect(borderRadius: BorderRadius.circular(5), child: LinearProgressIndicator(value: ((toNum(e.value) ?? 0) / 10).clamp(0, 1).toDouble(), minHeight: 5, backgroundColor: Colors.white30, color: Colors.white)),
      ])),
      const Spacer(),
      if (i['bookAgain'] != null) Text('${i['bookAgain']}% would book again', style: lato(size: 12, color: Colors.white)),
    ]));
  }
}

/// Guest review card: stay photo, red quote mark, text, stars, guest and stay name.
class _ReviewCard extends StatelessWidget {
  const _ReviewCard(this.r, this.i);
  final Map r; final int i;
  static const _pics = ['hotel', 'matheran', 'istanbul', 'alibaug', 'mahabaleshwar', 'newyork'];
  @override
  Widget build(BuildContext context) {
    final name = '${r['name'] ?? 'Guest'}';
    final score = toNum(r['score']);
    final stars = score == null ? 0 : (score / 2).round().clamp(0, 5);
    return SizedBox(width: 280, child: Material(color: Colors.white, clipBehavior: Clip.antiAlias, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22), side: const BorderSide(color: C.border)), child: InkWell(
      onTap: r['hotelId'] != null ? () => context.push('/hotel/${r['hotelId']}') : null,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Stack(clipBehavior: Clip.none, children: [
          Photo(r['photo'] ?? 'asset:places/${_pics[i % 6]}.jpg', height: 96, radius: 0),
          Positioned(left: 14, bottom: -20, child: Container(width: 40, height: 40, alignment: Alignment.center, decoration: BoxDecoration(color: C.red, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 3)), child: const Text('“', style: TextStyle(color: Colors.white, fontSize: 30, fontFamily: 'Georgia', height: 1.4)))),
        ]),
        Expanded(child: Padding(padding: const EdgeInsets.fromLTRB(16, 26, 16, 14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${r['text'] ?? ''}', maxLines: 3, overflow: TextOverflow.ellipsis, style: lato(size: 15, weight: FontWeight.w700, height: 1.45)),
          const SizedBox(height: 6),
          if (score != null) Text('★' * stars + '☆' * (5 - stars), style: const TextStyle(color: C.star, fontSize: 14, letterSpacing: 2)),
          const Spacer(),
          const Divider(height: 14),
          Row(children: [
            Avatar(name, size: 34, color: C.soft),
            const SizedBox(width: 10),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(name, style: lato(size: 13.5, weight: FontWeight.w900)), Text('Stayed at ${r['hotelName'] ?? r['city'] ?? ''}', maxLines: 1, overflow: TextOverflow.ellipsis, style: metaStyle(12))])),
          ]),
        ]))),
      ]),
    )));
  }
}

/// Search box: place (with suggestions) · Nearby · dates · guests · Search deals (red outline).
class SearchBox extends StatelessWidget {
  const SearchBox({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    Widget field(IconData i, String l, String v, String? v2, String route) => Expanded(child: InkWell(onTap: () => context.push(route), child: Padding(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(padding: const EdgeInsets.only(top: 3), child: Icon(i, size: 19, color: C.navy)), const SizedBox(width: 7),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
        if (v2 == null)
          Text(l, style: metaStyle(13))
        else
          Row(children: [
            Expanded(child: Text(l, maxLines: 1, overflow: TextOverflow.ellipsis, style: metaStyle(13))),
            const SizedBox(width: 4),
            Text(v2, maxLines: 1, overflow: TextOverflow.ellipsis, style: metaStyle(12)),
          ]),
        Text(v, maxLines: 1, overflow: TextOverflow.ellipsis, style: lato(size: 14, weight: FontWeight.w900, height: 1.3)),
      ])),
    ]))));
    return Container(
      constraints: const BoxConstraints(maxWidth: 760),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22), border: Border.all(color: C.border), boxShadow: [BoxShadow(color: C.ink.withOpacity(.08), blurRadius: 28, offset: const Offset(0, 10))]),
      padding: const EdgeInsets.all(8),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        InkWell(onTap: () => pickPlace(context), child: Container(padding: const EdgeInsets.fromLTRB(12, 6, 8, 10), decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: C.border))), child: Row(children: [
          const Icon(Icons.search_rounded, size: 22, color: C.ink), const SizedBox(width: 10),
          Expanded(child: Text('City, area or hotel', style: lato(size: 16, color: const Color(0xFF8A8D9B)))),
          Material(color: C.soft, shape: const StadiumBorder(), child: InkWell(customBorder: const StadiumBorder(), onTap: () => context.push('/near'), child: Padding(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8), child: Row(mainAxisSize: MainAxisSize.min, children: [const Icon(Icons.my_location_rounded, size: 18), const SizedBox(width: 6), Text('Nearby', style: lato(size: 14, weight: FontWeight.w700))])))),
        ]))),
        Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
          field(Icons.calendar_today_outlined, 'Dates', '${fmtShort(s.checkin)} → ${fmtShort(s.checkout)}', '${s.nights} night${s.nights > 1 ? 's' : ''}', '/calendar'),
          Container(width: 1, height: 40, color: C.border),
          field(Icons.people_outline_rounded, 'Guests', s.guestsLabel, null, '/guests'),
        ]),
        Material(color: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: const BorderSide(color: C.red, width: 2)), child: InkWell(borderRadius: BorderRadius.circular(16), onTap: () => context.push('/search'), child: Padding(padding: const EdgeInsets.symmetric(vertical: 12), child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          const Icon(Icons.search_rounded, size: 21), const SizedBox(width: 8), Text('Search deals', style: lato(size: 17, weight: FontWeight.w900)),
        ])))),
      ]),
    );
  }
}

/// Find a city by name (GET /places) and open its live stays.
Future<void> openCity(BuildContext context, String name) async {
  try {
    final r = await api.places(name) as List;
    if (!context.mounted) return;
    final c = r.isNotEmpty ? r.first as Map : null;
    _rememberAndGo(context, {'name': name, if (c != null) 'lat': c['lat'], if (c != null) 'lng': c['lng']});
  } catch (_) {
    if (context.mounted) _rememberAndGo(context, {'name': name});
  }
}

void _rememberAndGo(BuildContext context, Map p) {
  context.read<AppState>().update((s) => s.last = {'place': '${p['name']}', 'lat': p['lat'], 'lng': p['lng']});
  context.push(Uri(path: '/search', queryParameters: {'place': '${p['name']}', if (p['lat'] != null) 'lat': '${p['lat']}', if (p['lng'] != null) 'lng': '${p['lng']}'}).toString());
}

/// Place search with live suggestions (GET /places). Before typing: current location and popular cities.
Future<void> pickPlace(BuildContext context) async {
  final picked = await showModalBottomSheet<Map>(context: context, isScrollControlled: true, useSafeArea: true, backgroundColor: Colors.white, shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))), builder: (_) => const _PlaceSheet());
  if (picked != null && context.mounted) {
    if (picked['hotelId'] != null) { context.push('/hotel/${picked['hotelId']}'); return; }
    if (picked['_lookup'] == true) { await openCity(context, '${picked['name']}'); return; }
    _rememberAndGo(context, picked);
  }
}

class _PlaceSheet extends StatefulWidget {
  const _PlaceSheet();
  @override
  State<_PlaceSheet> createState() => _PlaceSheetState();
}

class _PlaceSheetState extends State<_PlaceSheet> {
  List list = []; String q = ''; int _n = 0;
  void _find(String v) async { setState(() => q = v); final n = ++_n; if (v.trim().length < 2) { setState(() => list = []); return; } await Future.delayed(const Duration(milliseconds: 250)); if (n != _n) return; try { final r = await api.places(v); if (mounted && n == _n) setState(() => list = r as List); } catch (_) {} }
  Widget _row(IconData i, String t, String? sub, VoidCallback onTap) => InkWell(onTap: onTap, child: Padding(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11), child: Row(children: [
    Icon(i, size: 19, color: C.red), const SizedBox(width: 12),
    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(t, style: lato(size: 14.5, weight: FontWeight.w700)), if (sub != null && sub.isNotEmpty) Text(sub, style: metaStyle(12))])),
  ])));
  @override
  Widget build(BuildContext context) => Padding(padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom), child: SizedBox(height: MediaQuery.sizeOf(context).height * .8, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
    Padding(padding: const EdgeInsets.fromLTRB(16, 16, 16, 8), child: TextField(autofocus: true, onChanged: _find, style: lato(size: 16), decoration: const InputDecoration(prefixIcon: Icon(Icons.search_rounded), hintText: 'City, area or hotel'))),
    Expanded(child: ListView(children: [
      if (q.trim().length < 2) ...[
        _row(Icons.my_location_rounded, 'Use my current location', 'Stays around you, nearest first', () { Navigator.pop(context); context.push('/near'); }),
        Padding(padding: const EdgeInsets.fromLTRB(16, 12, 16, 4), child: Text('Popular cities', style: lato(size: 12, weight: FontWeight.w800, color: C.meta))),
        for (final c in popularCities) _row(Icons.location_on_outlined, c, null, () => Navigator.pop(context, {'name': c, '_lookup': true})),
      ] else ...[
        for (final p in list) _row(p['type'] == 'hotel' ? Icons.apartment_rounded : Icons.location_on_outlined, '${p['name']}', '${p['country'] ?? p['city'] ?? ''}', () => Navigator.pop(context, p as Map)),
        if (list.isEmpty) _row(Icons.search_rounded, 'Search “${q.trim()}”', 'Any city, area or hotel in India', () => Navigator.pop(context, {'name': q.trim(), '_lookup': true})),
      ],
    ])),
  ])));
}

/// GPS → /where. Shared by Home and the location screen.
Future<void> locateMe(AppState s) => Location.locate(s);

/// Opens a link outside the app.
Future<void> openUrl(String url) => launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
