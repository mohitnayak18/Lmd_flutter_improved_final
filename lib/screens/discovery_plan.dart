import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../app/theme.dart';
import '../data/api.dart';
import '../data/discovery_card.dart';
import '../services/format.dart';
import '../state/app_state.dart';
import '../widgets/ui.dart';
import '../widgets/hotel_cards.dart';
import 'explore.dart';

class DiscoveryPlanScreen extends StatefulWidget {
  const DiscoveryPlanScreen({super.key, required this.group, required this.card});
  final String group, card;
  @override
  State<DiscoveryPlanScreen> createState() => _DiscoveryPlanState();
}
class _DiscoveryPlanState extends State<DiscoveryPlanScreen> {
  final origin = TextEditingController(), budget = TextEditingController();
  List<Map> destinations = [], suggestions = [], stays = [];
  Map? selected, centre;
  bool busy = false, stayBusy = false; String? error, stayError;
  int guests = 2, generation = 0, stayGeneration = 0, lookupGeneration = 0;
  late final Map card = discoveryGroups.expand((g) => (g['cards'] as List).whereType<Map>()).firstWhere((c) => c['id'] == widget.card, orElse: () => {'title': 'Plan your escape', 'image': 'asset:ill/weekend.png'});
  late (DateTime, DateTime) dates = initialDates();
  (DateTime, DateTime) initialDates() {
    if (widget.card == 'next-weekend') return ideaDates('next');
    if (widget.card == 'long-weekend') return ideaDates('long');
    if (widget.card == 'weekend-nearby') return ideaDates('short');
    final n = DateTime.now(); final d = DateTime(n.year,n.month,n.day);
    return (d,d.add(const Duration(days: 1)));
  }
  @override
  void initState() { super.initState(); WidgetsBinding.instance.addPostFrameCallback((_) { if (!mounted) return; final s = context.read<AppState>(); centre = s.point; origin.text = '${s.where?['city'] ?? ''}'; load(); }); }
  @override
  void dispose() { origin.dispose(); budget.dispose(); super.dispose(); }
  Map<String,dynamic> get params => {'checkin': iso(dates.$1), 'checkout': iso(dates.$2), 'occupancies': '[{"adults":$guests,"children":[]}]', if (centre != null) 'lat': centre!['lat'], if (centre != null) 'lng': centre!['lng']};
  Future<void> lookup(String text) async {
    final n = ++lookupGeneration;
    if (text.trim().length < 2) { setState(() => suggestions = []); return; }
    await Future.delayed(const Duration(milliseconds: 300));
    if (!mounted || n != lookupGeneration) return;
    try { final r = await api.places(text); if (mounted && n == lookupGeneration) setState(() => suggestions = r is List ? r.whereType<Map>().where((x) => x['hotelId'] == null && x['kind'] != 'hotel' && x['lat'] != null && x['lng'] != null).toList() : []); } catch (_) { if (mounted && n == lookupGeneration) setState(() => error = 'Could not load city suggestions. Retry your search.'); }
  }
  Future<void> load() async {
    final n = ++generation; ++stayGeneration;
    setState(() { busy = true; error = null; destinations = []; selected = null; stays = []; stayBusy = false; stayError = null; });
    try {
      final r = await api.get('/app/getaways', params);
      if (r is! List) throw StateError('Invalid destination response');
      final list = r.whereType<Map>().where((x) => '${x['country']}'.toLowerCase() == 'india' && x['lat'] != null && x['lng'] != null).toList();
      if (!mounted || n != generation) return;
      setState(() { destinations = list; busy = false; });
      if (list.isNotEmpty) await loadStays(list.first);
    } catch (e) { if (mounted && n == generation) setState(() { error = '$e'; busy = false; }); }
  }
  Future<void> loadStays(Map place) async {
    final n = ++stayGeneration;
    setState(() { selected = place; stays = []; stayBusy = true; stayError = null; });
    try {
      final r = await api.search({...params, 'lat': place['lat'], 'lng': place['lng'], 'radius': 25, 'sort': 'distance', if (num.tryParse(budget.text) != null) 'maxPrice': budget.text, if (widget.card == 'luxury') 'stars': '5'});
      if (r is! Map || r['items'] is! List) throw StateError('Invalid stay response');
      if (mounted && n == stayGeneration) setState(() { stays = (r['items'] as List).whereType<Map>().toList(); stayBusy = false; });
    } catch (e) { if (mounted && n == stayGeneration) setState(() { stayError = '$e'; stayBusy = false; }); }
  }
  void syncDates() => context.read<AppState>().update((s) { s.checkin = iso(dates.$1); s.checkout = iso(dates.$2); s.rooms = [{'adults': guests, 'children': <int>[]}]; });
  void openStays() { final d = selected; if (d == null) return; syncDates(); context.push(Uri(path: '/search', queryParameters: {'place': '${d['name']}', 'lat': '${d['lat']}', 'lng': '${d['lng']}', if (num.tryParse(budget.text) != null) 'maxPrice': budget.text, if (widget.card == 'luxury') 'stars': '5'}).toString()); }
  @override
  Widget build(BuildContext context) => Scaffold(appBar: topBar(context, '${card['title']}'), body: ListView(padding: const EdgeInsets.fromLTRB(20,12,20,110), children: [
    Photo(card['image'] as String?, height: 170), const SizedBox(height: 12),
    Text('Plan your ${card['title']}', style: lato(size: 24, weight: FontWeight.w900)),
    Text('Choose your dates, people and destination. Explore live stays for your plan.', style: metaStyle(14)),
    Field('Starting city', controller: origin, hint: 'Search an Indian city', onChanged: lookup),
    for (final d in suggestions) ListTile(title: Text('${d['name']}'), onTap: () { ++lookupGeneration; setState(() { centre = d; origin.text = '${d['name']}'; suggestions = []; }); load(); }),
    const SizedBox(height: 12),
    CardBox(onTap: () async { final now = DateTime.now(); final d = await showDateRangePicker(context: context, firstDate: DateTime(now.year,now.month,now.day), lastDate: now.add(const Duration(days: 365)), initialDateRange: DateTimeRange(start: dates.$1,end: dates.$2)); if (d != null && mounted) { setState(() => dates = (d.start,d.end.isAfter(d.start) ? d.end : d.start.add(const Duration(days: 1)))); load(); } }, child: Text('${fmtShort(iso(dates.$1))} – ${fmtShort(iso(dates.$2))}')),
    Row(children: [const Expanded(child: Text('Adults')), IconButton(onPressed: guests > 1 ? () => setState(() => guests--) : null, icon: const Icon(Icons.remove)), Text('$guests'), IconButton(onPressed: guests < 6 ? () => setState(() => guests++) : null, icon: const Icon(Icons.add))]),
    Field('Maximum room price (INR, optional)', controller: budget, keyboard: TextInputType.number), const SizedBox(height: 12),
    Btn('Find destinations', onTap: load, busy: busy),
    const SizedBox(height: 20), Text('Suggested destinations', style: lato(size: 20, weight: FontWeight.w900)),
    if (busy) const Skeleton(height: 150, label: 'Finding destinations…') else if (error != null) Empty('Could not load destinations', body: error, action: Btn('Retry', onTap: load)) else if (destinations.isEmpty) ...[const Text('No destinations returned for this origin. Choose another starting city or search a destination directly.'), Btn('Search a destination', ghost: true, onTap: () => context.push('/search'))] else
    for (final d in destinations) CardBox(margin: const EdgeInsets.only(top: 8), onTap: () => loadStays(d), child: Row(children: [Photo((d['photo'] ?? placeAsset('${d['name']}')) as String?, width: 70,height: 60), const SizedBox(width: 12), Expanded(child: Text('${d['name']} · ${d['distanceKm'] ?? ""} km')), if (selected == d) const Icon(Icons.check_circle, color: C.red)])),
    if (selected != null) ...[const SizedBox(height: 20), Text('Live stays in ${selected!['name']}', style: lato(size: 20,weight: FontWeight.w900)), if (stayBusy) const Skeleton(height: 180, label: 'Checking matching stays…') else if (stayError != null) Empty('Could not load stays', body: stayError, action: Btn('Retry', onTap: () => loadStays(selected!))) else if (stays.isEmpty) const Text('No matching live stays for your dates.') else Rail(height: 320, children: [for (final h in stays.take(10)) GestureDetector(onTap: () { syncDates(); context.push('/hotel/${h['hotelId']}'); }, child: AbsorbPointer(child: HotelCard(h,kind: 'rail')))]), Btn('See all stays', onTap: openStays), const SizedBox(height: 10), Btn('Create this trip', ghost: true, onTap: () { syncDates(); context.push(Uri(path: '/newtrip', queryParameters: {'title': '${card['title']}', 'dest': '${selected!['name']}', 'circle': 'friends'}).toString()); })],
  ]));
}
