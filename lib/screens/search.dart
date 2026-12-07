import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../app/responsive.dart';
import '../app/theme.dart';
import '../data/api.dart';
import '../services/format.dart';
import '../services/location.dart';
import '../state/app_state.dart';
import '../widgets/hotel_cards.dart';
import '../widgets/live_map.dart';
import '../widgets/paged.dart';
import '../widgets/ui.dart';
import 'home.dart' show pickPlace;

const stayTypeList = [('all', 'All'), ('hotel', 'Hotels'), ('villa', 'Villas'), ('luxury-villa', 'Luxury villas'), ('resort', 'Resorts'), ('camping', 'Camping'), ('homestay', 'Homestays')];
const quickFilters = [('pah', 'Pay at hotel', Icons.apartment_rounded), ('couple', 'Couple friendly', Icons.favorite_border_rounded), ('bf', 'Breakfast', Icons.coffee_outlined), ('r4', '8+ rating', Icons.star_border_rounded), ('pet', 'Pet friendly', Icons.pets_outlined)];
const ratingFilters = [('r7', '7+ rating'), ('r4', '8+ rating'), ('r9', '9+ rating')];
const mealFilters = [('bf', 'Breakfast'), ('meals', 'Meals included')];
const goodForFilters = [('couple', 'Couple friendly'), ('family', 'Family rooms'), ('pet', 'Pet friendly'), ('business', 'Business travel'), ('access', 'Wheelchair accessible')];
const facilityFilters = [('pool', 'Pool'), ('parking', 'Parking'), ('wifi', 'Free Wi-Fi'), ('spa', 'Spa'), ('gym', 'Gym'), ('jacuzzi', 'Jacuzzi'), ('airport', 'Airport transfer'), ('ev', 'EV charging'), ('laundry', 'Laundry'), ('free', 'Free cancellation'), ('late', 'Late check-in')];

/// "What kind of travel" tiles → filters and sort.
const Map<String, (List<String>, String)> forFilters = {
  'corporate': (['business'], 'rating'), 'business': (['business'], ''), 'roadtrip': (['parking'], ''), 'pet': (['pet'], ''),
  'late': (['late'], ''), 'group': (['family'], ''), 'solo': ([], 'price'), 'couple': (['couple'], ''), 'family': (['family'], ''),
  'pet-friendly': (['pet'], ''), 'special': (['r4'], 'rating'),
};

const nearNeeds = [('best-price', 'Best price near me', Icons.bolt_rounded), ('couple-friendly', 'Couple friendly near me', Icons.favorite_border_rounded), ('hourly', 'Hourly hotels near me', Icons.schedule_rounded), ('pool', 'Hotels with pool near me', Icons.pool_rounded), ('pet-friendly', 'Pet friendly near me', Icons.pets_outlined), ('5-star', '5-star near me', Icons.workspace_premium_outlined), ('family', 'Family hotels near me', Icons.groups_outlined), ('villas', 'Villas near me', Icons.home_outlined)];
const nearPlaces = [('station', 'Railway station'), ('airport', 'Airport'), ('metro', 'Metro'), ('hospital', 'Hospital'), ('landmark', 'Landmarks')];

/// Results for Search and Near me: search bar kept at the top, quick filters, sort, list or map, endless scroll.
/// Query: place, lat, lng, for, title, type, filters, maxPrice, sort (same as the website).
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key, this.q = const {}, this.near = false, this.need});
  final Map<String, String> q; final bool near; final String? need;
  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  late String sort = widget.q['sort'] ?? forFilters[widget.q['for']]?.$2 ?? '', type = widget.q['type'] ?? 'all';
  late Set<String> filters = {...?forFilters[widget.q['for']]?.$1, ...(widget.q['filters'] ?? '').split(',').where((x) => x.isNotEmpty)};
  String minPrice = '', maxPrice = ''; int maxKm = 0, radius = 20; late Set<int> stars = (widget.q['stars'] ?? '').split(',').map(int.tryParse).whereType<int>().toSet();
  late String maxPriceQ = widget.q['maxPrice'] ?? '';
  bool map = false; String _key = '';
  late final list = Paged((o) {
    final p = <String, dynamic>{'offset': o, if (widget.q['place'] != null && widget.q['lat'] == null) 'q': widget.q['place'], 'sort': sort.isEmpty ? 'distance' : sort, 'type': type, 'filters': filters.join(','), 'maxPrice': maxPrice.isNotEmpty ? maxPrice : maxPriceQ, 'minPrice': minPrice, if (stars.isNotEmpty) 'stars': stars.join(','), if (maxKm > 0) 'maxKm': maxKm, if (widget.near) 'radius': radius, if (widget.q['lat'] != null) 'lat': widget.q['lat'], if (widget.q['lng'] != null) 'lng': widget.q['lng']};
    if (widget.need != null) return api.near(widget.need!, p);
    return widget.near ? api.nearby(p) : api.search(p);
  });
  final scroll = ScrollController();

  @override
  void initState() { super.initState(); list.addListener(() { if (mounted) setState(() {}); }); scroll.addListener(() => list.onScroll(scroll)); }
  @override
  void dispose() { scroll.dispose(); list.dispose(); super.dispose(); }
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final s = Provider.of<AppState>(context);
    final k = '${s.point}|${s.currency}|${s.checkin}|${s.checkout}|${s.rooms}';
    if ((s.point != null || widget.q['lat'] != null || widget.q['place'] != null) && k != _key) { _key = k; list.reset(); }
  }
  void apply() => list.reset();
  void refresh() { if (mounted) setState(() {}); }
  int get count => filters.length + (type != 'all' ? 1 : 0) + (minPrice.isNotEmpty || maxPrice.isNotEmpty ? 1 : 0) + stars.length + (maxKm > 0 ? 1 : 0);

  void openFilters() => showModalBottomSheet(context: context, isScrollControlled: true, useSafeArea: true, backgroundColor: Colors.white, shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))), builder: (_) => _FilterSheet(this));

  String _title(AppState s) {
    if (widget.q['title'] != null) return widget.q['title']!;
    if (list.extra['title'] != null) return '${list.extra['title']}';
    if (widget.near) return 'Hotels near me tonight';
    final t = type == 'all' ? 'stays' : stayTypeList.firstWhere((x) => x.$1 == type, orElse: () => ('', 'stays')).$2.toLowerCase();
    final place = widget.q['place'];
    return 'Last minute $t ${place != null ? 'in $place' : 'near you'} tonight';
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>(), p = R.pad(context);
    final where = [s.where?['area'], s.where?['city']].where((x) => x != null).join(', ');
    final head = Container(color: Colors.white, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Padding(padding: const EdgeInsets.fromLTRB(12, 0, 12, 10), child: _SearchBar(place: widget.q['place'])),
      ChipRow(pad: 12, children: [
        Pill('Filters${count > 0 ? ' · $count' : ''}', icon: Icons.tune_rounded, onTap: openFilters),
        if (widget.near) ...[
          Pill('Within 20 km', on: radius == 20, onTap: () { setState(() => radius = 20); apply(); }),
          Pill('Within 5 km', on: radius == 5, onTap: () { setState(() => radius = 5); apply(); }),
        ],
        for (final (k, l, i) in quickFilters) Pill(l, icon: i, on: filters.contains(k), onTap: () { setState(() => filters.contains(k) ? filters.remove(k) : filters.add(k)); apply(); }),
      ]),
      Padding(padding: const EdgeInsets.fromLTRB(12, 8, 12, 10), child: Row(children: [
        Text('Sort', style: lato(size: 12.5, weight: FontWeight.w700, color: C.meta)), const SizedBox(width: 6),
        Expanded(child: SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: [
          for (final (k, l) in [('', 'Nearest'), ('price', 'Lowest price'), ('rating', 'Top rated')]) Padding(padding: const EdgeInsets.only(right: 6), child: _SortChip(l, on: sort == k, onTap: () { setState(() => sort = k); apply(); })),
        ]))),
        Container(padding: const EdgeInsets.all(3), decoration: BoxDecoration(color: C.soft, borderRadius: BorderRadius.circular(10)), child: Row(children: [
          _Seg('List', on: !map, onTap: () => setState(() => map = false)), _Seg('Map', on: map, onTap: () => setState(() => map = true)),
        ])),
      ])),
      const Divider(height: 1),
    ]));

    final titleBlock = Padding(padding: EdgeInsets.fromLTRB(p, 14, p, 10), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(_title(s), style: lato(size: 19, weight: FontWeight.w900, height: 1.25)),
      const SizedBox(height: 2),
      Text('${list.total} stays · ${sort == 'price' ? 'lowest price first' : sort == 'rating' ? 'top rated first' : 'nearest first'} · all suppliers and partner hotels', style: metaStyle(13)),
    ]));

    Widget body;
    if (list.items.isEmpty && (list.busy || (s.point == null && widget.q['lat'] == null && !s.locTried))) {
      body = ListView(padding: const EdgeInsets.all(16), children: List.generate(4, (_) => const Padding(padding: EdgeInsets.only(bottom: 12), child: Skeleton(height: 150))));
    } else {
      final cols = R.cols(context, phone: 1, tablet: 2, desktop: 3);
      body = RefreshIndicator(onRefresh: () => list.reset(), child: ListView(controller: scroll, padding: const EdgeInsets.only(bottom: 120), children: [
        titleBlock,
        if (map) Container(height: 300, margin: EdgeInsets.fromLTRB(p, 0, p, 14), clipBehavior: Clip.antiAlias, decoration: BoxDecoration(borderRadius: BorderRadius.circular(18), border: Border.all(color: C.border)), child: LiveMap(hotels: list.items, centre: widget.q['lat'] != null ? {'lat': double.parse(widget.q['lat']!), 'lng': double.parse(widget.q['lng']!)} : s.point)),
        if (list.items.isEmpty) Empty(list.error != null ? 'Couldn’t load stays' : 'No live stays match right now', body: list.error ?? 'Try another filter${widget.near ? ' or a wider radius' : ''}.', action: Btn('Clear filters', small: true, ghost: true, expand: false, onTap: () { setState(() { filters.clear(); type = 'all'; minPrice = ''; maxPrice = ''; maxPriceQ = ''; stars.clear(); maxKm = 0; }); apply(); }))
        else CardGrid(pad: p, cols: cols, children: [for (final h in list.items) HotelCard(h, kind: 'list')]),
        if (list.busy && list.items.isNotEmpty) const Padding(padding: EdgeInsets.all(24), child: Center(child: TravelLoading(label: 'Loading more stays…'))),
        if (widget.near) ...[
          Padding(padding: EdgeInsets.fromLTRB(p, 22, p, 8), child: Text('Near me, for every need', style: lato(size: 13, weight: FontWeight.w800, color: C.meta))),
          CardGrid(pad: p, cols: R.wide(context) ? 4 : 2, gap: 8, children: [for (final (k, l, i) in nearNeeds) _NeedTile(l, i, on: widget.need == k, onTap: () => context.push('/near/$k'))]),
          Padding(padding: EdgeInsets.fromLTRB(p, 22, p, 8), child: Text('Near places around you', style: lato(size: 13, weight: FontWeight.w800, color: C.meta))),
          Padding(padding: EdgeInsets.symmetric(horizontal: p), child: Wrap(spacing: 6, runSpacing: 6, children: [for (final (k, l) in nearPlaces) Pill('Hotels near ${l.toLowerCase()}', on: widget.need == k, onTap: () => context.push('/near/$k'))])),
        ],
      ]));
    }
    final canBack = context.canPop() || widget.need != null || widget.q.isNotEmpty;
    return Scaffold(
      appBar: topBar(context, widget.near ? 'Near me' : 'Search', sub: widget.near ? (where.isEmpty ? 'Finding where you are…' : where) : null, onBack: canBack ? null : () => context.go('/'), actions: [
        if (widget.near) TextButton.icon(onPressed: () => Location.locate(s), icon: const Icon(Icons.my_location_rounded, size: 16), label: const Text('Locate')),
      ]),
      body: Column(children: [head, Expanded(child: MaxWidth(child: body))]),
    );
  }
}

/// Search bar with red border: place · Nearby · dates · guests · Search deals.
class _SearchBar extends StatelessWidget {
  const _SearchBar({this.place});
  final String? place;
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    Widget tile(IconData i, String l, String v, String route) => Expanded(child: Material(color: C.soft, borderRadius: BorderRadius.circular(12), child: InkWell(borderRadius: BorderRadius.circular(12), onTap: () => context.push(route), child: Padding(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6), child: Row(children: [
      Icon(i, size: 17, color: C.red), const SizedBox(width: 8),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(l, style: metaStyle(11)), Text(v, maxLines: 1, overflow: TextOverflow.ellipsis, style: lato(size: 12.5, weight: FontWeight.w900))])),
    ])))));
    return Container(
      padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: C.red, width: 2)),
      child: Column(children: [
        Material(color: C.soft, borderRadius: BorderRadius.circular(12), child: InkWell(borderRadius: BorderRadius.circular(12), onTap: () => pickPlace(context), child: SizedBox(height: 44, child: Row(children: [
          const SizedBox(width: 12), const Icon(Icons.search_rounded, size: 18, color: C.meta), const SizedBox(width: 8),
          Expanded(child: Text(place ?? 'City, area or hotel', maxLines: 1, overflow: TextOverflow.ellipsis, style: lato(size: 15, color: place == null ? const Color(0xFF8A8D9B) : C.ink, weight: place == null ? FontWeight.w400 : FontWeight.w700))),
          Padding(padding: const EdgeInsets.all(6), child: Material(color: Colors.white, borderRadius: BorderRadius.circular(10), child: InkWell(borderRadius: BorderRadius.circular(10), onTap: () => context.push('/near'), child: Padding(padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6), child: Row(children: [const Icon(Icons.my_location_rounded, size: 15, color: C.red), const SizedBox(width: 4), Text('Nearby', style: lato(size: 12.5, weight: FontWeight.w800, color: C.red))]))))),
        ])))),
        const SizedBox(height: 6),
        Row(children: [tile(Icons.calendar_today_outlined, 'Dates', '${fmtShort(s.checkin)} → ${fmtShort(s.checkout)}', '/calendar'), const SizedBox(width: 6), tile(Icons.people_outline_rounded, 'Guests', s.guestsLabel, '/guests')]),
        const SizedBox(height: 6),
        SizedBox(width: double.infinity, child: Material(color: C.red, borderRadius: BorderRadius.circular(12), child: InkWell(borderRadius: BorderRadius.circular(12), onTap: () => pickPlace(context), child: SizedBox(height: 42, child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [const Icon(Icons.search_rounded, color: Colors.white, size: 17), const SizedBox(width: 6), Text('Search deals', style: lato(size: 14.5, weight: FontWeight.w900, color: Colors.white))]))))),
      ]),
    );
  }
}

class _SortChip extends StatelessWidget {
  const _SortChip(this.label, {required this.on, required this.onTap});
  final String label; final bool on; final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Material(color: Colors.white, shape: StadiumBorder(side: BorderSide(color: on ? C.red : C.border)), child: InkWell(customBorder: const StadiumBorder(), onTap: onTap, child: Padding(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5), child: Text(label, style: lato(size: 12, weight: FontWeight.w700, color: on ? C.red : C.ink)))));
}

class _Seg extends StatelessWidget {
  const _Seg(this.label, {required this.on, required this.onTap});
  final String label; final bool on; final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => GestureDetector(onTap: onTap, child: Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5), decoration: BoxDecoration(color: on ? Colors.white : Colors.transparent, borderRadius: BorderRadius.circular(8), boxShadow: on ? [BoxShadow(color: Colors.black.withOpacity(.1), blurRadius: 2, offset: const Offset(0, 1))] : null), child: Text(label, style: lato(size: 12, weight: FontWeight.w700))));
}

class _NeedTile extends StatelessWidget {
  const _NeedTile(this.label, this.icon, {required this.onTap, this.on = false});
  final String label; final IconData icon; final VoidCallback onTap; final bool on;
  @override
  Widget build(BuildContext context) => Material(color: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: BorderSide(color: on ? C.red : C.border)), child: InkWell(borderRadius: BorderRadius.circular(14), onTap: onTap, child: Padding(padding: const EdgeInsets.all(11), child: Row(children: [
    Icon(icon, size: 18, color: C.red), const SizedBox(width: 8), Expanded(child: Text(label, maxLines: 2, style: lato(size: 13, weight: FontWeight.w700))),
  ]))));
}

/// Filters sheet: sort, price, distance, stay type, stars, guest rating, payment, meals, good for, facilities.
class _FilterSheet extends StatefulWidget {
  const _FilterSheet(this.p);
  final _SearchScreenState p;
  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late final _SearchScreenState p = widget.p;
  late final min = TextEditingController(text: p.minPrice), max = TextEditingController(text: p.maxPrice.isNotEmpty ? p.maxPrice : p.maxPriceQ);
  void up(VoidCallback f) { setState(f); p.refresh(); }
  Widget head(String t) => Padding(padding: const EdgeInsets.only(top: 18, bottom: 8), child: Text(t, style: lato(size: 14, weight: FontWeight.w900)));
  Widget wrap(List<Widget> c) => Wrap(spacing: 6, runSpacing: 6, children: c);
  Widget chips(List<(String, String)> l) => wrap([for (final (k, t) in l) Pill(t, on: p.filters.contains(k), onTap: () => up(() => p.filters.contains(k) ? p.filters.remove(k) : p.filters.add(k)))]);

  @override
  Widget build(BuildContext context) {
    final cur = context.read<AppState>().currency;
    return Padding(padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom), child: SizedBox(height: MediaQuery.sizeOf(context).height * .86, child: Column(children: [
      Padding(padding: const EdgeInsets.fromLTRB(18, 18, 18, 0), child: Row(children: [
        Expanded(child: Text('Filters', style: lato(size: 18, weight: FontWeight.w900))),
        TextButton(onPressed: () => up(() { p.filters.clear(); p.type = 'all'; p.sort = ''; p.stars.clear(); p.maxKm = 0; p.minPrice = ''; p.maxPrice = ''; p.maxPriceQ = ''; min.clear(); max.clear(); }), child: const Text('Clear all')),
      ])),
      Expanded(child: ListView(padding: const EdgeInsets.fromLTRB(18, 0, 18, 18), children: [
        head('Sort by'), wrap([for (final (k, t) in [('', 'Nearest'), ('price', 'Lowest price'), ('rating', 'Top rated')]) Pill(t, on: p.sort == k, onTap: () => up(() => p.sort = k))]),
        head('Price per night ($cur)'),
        Row(children: [Expanded(child: TextField(controller: min, keyboardType: TextInputType.number, decoration: const InputDecoration(hintText: 'Min'))), const SizedBox(width: 8), Expanded(child: TextField(controller: max, keyboardType: TextInputType.number, decoration: const InputDecoration(hintText: 'Max')))]),
        head('Distance from you'), wrap([for (final n in [0, 2, 5, 10, 20, 50]) Pill(n == 0 ? 'Any' : 'Within $n km', on: p.maxKm == n, onTap: () => up(() => p.maxKm = n))]),
        head('Stay type'), wrap([for (final (k, t) in stayTypeList) Pill(t, on: p.type == k, onTap: () => up(() => p.type = k))]),
        head('Star rating'), wrap([for (final n in [3, 4, 5]) Pill('$n ★', on: p.stars.contains(n), onTap: () => up(() => p.stars.contains(n) ? p.stars.remove(n) : p.stars.add(n)))]),
        head('Guest rating'), chips(ratingFilters),
        head('Payment'), chips(const [('pah', 'Pay at hotel')]),
        head('Meals'), chips(mealFilters),
        head('Good for'), chips(goodForFilters),
        head('Facilities'), chips(facilityFilters),
      ])),
      SafeArea(top: false, child: Padding(padding: const EdgeInsets.fromLTRB(18, 6, 18, 12), child: Btn('Show stays', onTap: () { p.minPrice = min.text.trim(); p.maxPrice = max.text.trim(); p.maxPriceQ = ''; p.apply(); Navigator.pop(context); }))),
    ])));
  }
}
