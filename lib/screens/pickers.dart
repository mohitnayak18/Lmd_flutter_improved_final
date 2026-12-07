import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../app/responsive.dart';
import '../app/theme.dart';
import '../data/api.dart';
import '../services/format.dart';
import '../services/location.dart';
import '../state/app_state.dart';
import '../widgets/ui.dart';

/// Dates, rooms and guests, currency and language (same as the website pickers).

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});
  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  late DateTime? a = parseIso(context.read<AppState>().checkin), b = parseIso(context.read<AppState>().checkout);
  final today = DateUtils.dateOnly(DateTime.now());

  void tap(DateTime d) => setState(() {
    if (a == null || b != null) { a = d; b = null; }
    else if (!d.isAfter(a!)) { a = d; }
    else { b = d; }
  });
  void quick(int from, int nights) => setState(() { a = today.add(Duration(days: from)); b = a!.add(Duration(days: nights)); });

  @override
  Widget build(BuildContext context) {
    final cols = R.wide(context) ? 2 : 1;
    final months = List.generate(12, (i) => DateTime(today.year, today.month + i));
    final nights = a != null && b != null ? b!.difference(a!).inDays : 0;
    final sat = today.add(Duration(days: (6 - today.weekday % 7 + 7) % 7));
    return Scaffold(
      appBar: topBar(context, 'Select dates'),
      body: MaxWidth(max: 900, child: Column(children: [
        SizedBox(height: 52, child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.fromLTRB(16, 8, 16, 8), children: [
          Pill('Tonight', on: a == today && nights == 1, onTap: () => quick(0, 1)), const SizedBox(width: 8),
          Pill('Tomorrow', onTap: () => quick(1, 1)), const SizedBox(width: 8),
          Pill('This weekend', onTap: () => setState(() { a = sat; b = sat.add(const Duration(days: 1)); })), const SizedBox(width: 8),
          Pill('2 nights', onTap: () => quick(0, 2)),
        ])),
        Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Row(children: [for (final d in ['M', 'T', 'W', 'T', 'F', 'S', 'S']) Expanded(child: Center(child: Text(d, style: metaStyle(12))))])),
        Expanded(child: GridView.builder(padding: const EdgeInsets.all(26), itemCount: months.length, gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: cols, mainAxisExtent: 330, crossAxisSpacing: 24), itemBuilder: (_, i) => _month(months[i]))),
      ])),
      bottomNavigationBar: SafeArea(child: Container(padding: const EdgeInsets.all(14), decoration: const BoxDecoration(border: Border(top: BorderSide(color: C.border))), child: Row(children: [
        Expanded(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(a == null ? 'Pick check-in' : '${DateFormat('EEE, d MMM').format(a!)} → ${b == null ? 'pick check-out' : DateFormat('EEE, d MMM').format(b!)}', style: const TextStyle(fontWeight: FontWeight.w700)),
          if (nights > 0) Text('$nights night${nights > 1 ? 's' : ''}', style: metaStyle()),
        ])),
        SizedBox(width: 130, child: Btn('Done', onTap: a != null && b != null ? () { context.read<AppState>().update((s) { s.checkin = iso(a!); s.checkout = iso(b!); }); context.pop(); } : null)),
      ]))),
    );
  }

  Widget _month(DateTime m) {
    final first = DateTime(m.year, m.month, 1);
    final days = DateUtils.getDaysInMonth(m.year, m.month);
    final lead = (first.weekday + 6) % 7;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Text(DateFormat('MMMM yyyy').format(m), style: h2(16))),
      GridView.count(shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), crossAxisCount: 7, children: [
        for (var i = 0; i < lead; i++) const SizedBox(),
        for (var d = 1; d <= days; d++) _day(DateTime(m.year, m.month, d)),
      ]),
    ]);
  }

  Widget _day(DateTime d) {
    final past = d.isBefore(today);
    final isA = a != null && DateUtils.isSameDay(d, a), isB = b != null && DateUtils.isSameDay(d, b);
    final mid = a != null && b != null && d.isAfter(a!) && d.isBefore(b!);
    return GestureDetector(onTap: past ? null : () => tap(d), child: Container(
      margin: const EdgeInsets.symmetric(vertical: 2), decoration: BoxDecoration(color: isA || isB ? C.berry : (mid ? C.tint : null), borderRadius: BorderRadius.circular(12)),
      alignment: Alignment.center,
      child: Text('${d.day}', style: TextStyle(fontWeight: FontWeight.w600, color: isA || isB ? Colors.white : (past ? const Color(0xFFC0C5CF) : C.ink), decoration: past ? TextDecoration.lineThrough : null)),
    ));
  }
}

class GuestsScreen extends StatefulWidget {
  const GuestsScreen({super.key});
  @override
  State<GuestsScreen> createState() => _GuestsScreenState();
}

class _GuestsScreenState extends State<GuestsScreen> {
  late List<Map<String, dynamic>> rooms = context.read<AppState>().rooms.map<Map<String, dynamic>>((r) => {'adults': r['adults'], 'children': List<int>.from(r['children'])}).toList();
  late bool pet = context.read<AppState>().pet;
  Widget step(String l, String sub, int v, int min, int max, void Function(int) on) => Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Row(children: [
    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(l, style: const TextStyle(fontWeight: FontWeight.w700)), Text(sub, style: metaStyle())])),
    IconButton.outlined(onPressed: v > min ? () => setState(() => on(v - 1)) : null, icon: const Icon(Icons.remove)),
    SizedBox(width: 34, child: Center(child: Text('$v', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)))),
    IconButton.outlined(onPressed: v < max ? () => setState(() => on(v + 1)) : null, icon: const Icon(Icons.add)),
  ]));
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: topBar(context, 'Rooms and guests'),
    body: MaxWidth(max: 640, child: ListView(padding: const EdgeInsets.all(16), children: [
      for (var i = 0; i < rooms.length; i++) CardBox(margin: const EdgeInsets.only(bottom: 12), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [Text('Room ${i + 1}', style: h2(16)), const Spacer(), if (rooms.length > 1) TextButton(onPressed: () => setState(() => rooms.removeAt(i)), child: const Text('Remove', style: TextStyle(color: C.berryStrong)))]),
        step('Adults', 'Age 18+', rooms[i]['adults'], 1, 6, (v) => rooms[i]['adults'] = v),
        step('Children', 'Age 0–17', (rooms[i]['children'] as List).length, 0, 4, (v) { final c = rooms[i]['children'] as List<int>; while (c.length < v) { c.add(8); } while (c.length > v) { c.removeLast(); } }),
        for (var j = 0; j < (rooms[i]['children'] as List).length; j++) Padding(padding: const EdgeInsets.only(top: 6), child: Row(children: [Expanded(child: Text('Child ${j + 1} age', style: metaStyle(14))), DropdownButton<int>(value: rooms[i]['children'][j], items: [for (var a = 0; a < 18; a++) DropdownMenuItem(value: a, child: Text('$a'))], onChanged: (v) => setState(() => rooms[i]['children'][j] = v ?? 0))])),
      ])),
      if (rooms.length < 6) Btn('Add a room', ghost: true, icon: Icons.add, onTap: () => setState(() => rooms.add({'adults': 2, 'children': <int>[]}))),
      const SizedBox(height: 12),
      SwitchListTile(value: pet, onChanged: (v) => setState(() => pet = v), title: const Text('Travelling with a pet', style: TextStyle(fontWeight: FontWeight.w700)), activeColor: C.berry),
    ])),
    bottomNavigationBar: SafeArea(child: Padding(padding: const EdgeInsets.all(14), child: Btn('Done', onTap: () { context.read<AppState>().update((s) { s.rooms = rooms; s.pet = pet; }); context.pop(); }))),
  );
}

class LocaleScreen extends StatefulWidget {
  const LocaleScreen({super.key, this.tab = 'currency'});
  final String tab;
  @override
  State<LocaleScreen> createState() => _LocaleScreenState();
}

class _LocaleScreenState extends State<LocaleScreen> {
  List cur = []; String q = '';
  static const langs = [('en', 'English'), ('hi', 'हिन्दी'), ('mr', 'मराठी'), ('ar', 'العربية'), ('fr', 'Français'), ('de', 'Deutsch'), ('es', 'Español'), ('th', 'ไทย'), ('id', 'Bahasa Indonesia'), ('ja', '日本語')];
  @override
  void initState() {
    super.initState();
    api.currencies().then((r) { Fx.load(r); if (mounted) setState(() => cur = r as List); }).catchError((_) {});
    api.languages().then((r) { if (mounted && r is List && r.isNotEmpty) setState(() => allLangs = [for (final l in r) ('${l['code']}', '${l['native']}')]); }).catchError((_) {});
  }
  List<(String, String)> allLangs = langs;
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return DefaultTabController(length: 2, initialIndex: widget.tab == 'language' ? 1 : 0, child: Scaffold(
      appBar: AppBar(title: const Text('Currency and language'), leading: IconButton(icon: const Icon(Icons.arrow_back_rounded), onPressed: () => context.canPop() ? context.pop() : context.go('/')), bottom: const TabBar(labelColor: C.berryStrong, indicatorColor: C.berry, tabs: [Tab(text: 'Currency'), Tab(text: 'Language')])),
      body: MaxWidth(max: 640, child: TabBarView(children: [
        Column(children: [
          Padding(padding: const EdgeInsets.all(16), child: TextField(onChanged: (v) => setState(() => q = v.toLowerCase()), decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Search currency'))),
          Expanded(child: ListView(children: [for (final c in cur.where((c) => '${c['code']} ${c['name']}'.toLowerCase().contains(q))) RadioListTile<String>(value: '${c['code']}', groupValue: s.currency, activeColor: C.berry, title: Text('${c['code']}', style: const TextStyle(fontWeight: FontWeight.w700)), subtitle: Text('${c['name']}${c['symbol'] != null ? ' · ${c['symbol']}' : ''}'), onChanged: (v) { s.update((x) => x.currency = v!); context.pop(); })])),
        ]),
        ListView(children: [for (final (code, name) in allLangs) RadioListTile<String>(value: code, groupValue: s.lang, activeColor: C.berry, title: Text(name), onChanged: (v) { s.update((x) => x.lang = v!); context.pop(); })]),
      ])),
    ));
  }
}

/// Location (from Account and Home): use GPS, or set any city as "my location" (GET /places → point; GET /where → area, city).
class LocationScreen extends StatefulWidget {
  const LocationScreen({super.key});
  @override
  State<LocationScreen> createState() => _LocationScreenState();
}

class _LocationScreenState extends State<LocationScreen> {
  List list = []; bool busy = false; int _n = 0;
  void _find(String v) async {
    final n = ++_n;
    if (v.trim().length < 2) { setState(() => list = []); return; }
    await Future.delayed(const Duration(milliseconds: 250));
    if (n != _n) return;
    try { final r = await api.places(v); if (mounted && n == _n) setState(() => list = (r as List).where((p) => p['type'] != 'hotel').toList()); } catch (_) {}
  }
  Future<void> _set(Map p) async {
    final s = context.read<AppState>();
    s.update((x) { x.point = {'lat': p['lat'], 'lng': p['lng']}; x.where = {'city': p['name'], 'country': p['country'], 'lat': p['lat'], 'lng': p['lng']}; });
    try { final w = await api.where() as Map<String, dynamic>; s.update((x) => x.where = w); } catch (_) {}
    if (mounted) { toast(context, 'Location set to ${p['name']}'); context.pop(); }
  }
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final now = [s.where?['area'], s.where?['city']].where((x) => x != null).join(', ');
    return Scaffold(
      appBar: topBar(context, 'Location', sub: now.isEmpty ? null : 'Now: $now'),
      body: MaxWidth(max: 560, child: ListView(padding: const EdgeInsets.all(16), children: [
        Btn(busy ? 'Locating…' : 'Use my current location', icon: Icons.my_location_rounded, busy: busy, onTap: () async { setState(() => busy = true); await Location.locate(s); if (mounted) { setState(() => busy = false); context.pop(); } }),
        const SizedBox(height: 18),
        Text('Or set a city', style: lato(size: 13, weight: FontWeight.w800, color: C.meta)),
        const SizedBox(height: 8),
        TextField(onChanged: _find, style: lato(size: 15), decoration: const InputDecoration(prefixIcon: Icon(Icons.search_rounded), hintText: 'City or area')),
        const SizedBox(height: 8),
        for (final p in list) ListTile(contentPadding: EdgeInsets.zero, leading: const Icon(Icons.location_on_outlined, color: C.red), title: Text('${p['name']}', style: lato(size: 15, weight: FontWeight.w700)), subtitle: Text('${p['country'] ?? ''}', style: metaStyle(12)), onTap: () => _set(p as Map)),
      ])),
    );
  }
}
