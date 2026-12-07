import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../app/responsive.dart';
import '../app/theme.dart';
import '../data/api.dart';
import '../services/format.dart';
import '../state/app_state.dart';
import '../widgets/hotel_cards.dart';
import '../widgets/ui.dart';

/// Travel ideas from "What's the last minute plan?": weekend nearby, next weekend, long weekend, solo, couple, family, spiritual.
/// API: GET /app/ideas/:kind → {title, dates:{checkin, checkout}, items:[{name, lat, lng, distanceKm, photo, minPrice}]} or a plain list of places.
/// Tapping a place sets the idea's dates and opens live stays there.
const ideaInfo = {
  'short': ('Weekend', ' nearby', 'Short drives for this weekend', 'weekend'),
  'next': ('Next ', 'weekend', 'Plan ahead, still last minute prices', 'next'),
  'long': ('Long ', 'weekend', '3 to 4 nights, a little further', 'long'),
  'solo': ('Solo ', 'trips', 'Safe, social places to go alone', 'solo'),
  'couple': ('Couple ', 'getaways', 'Quiet, romantic, couple friendly stays', 'couple'),
  'family': ('Family ', 'trips', 'Easy trips with kids and parents', 'family'),
  'spiritual': ('Spiritual ', 'getaways', 'Temples, darshan and peaceful towns', 'spiritual'),
};

/// Weekend dates the app uses when the back end sends only places.
(DateTime, DateTime) ideaDates(String kind) {
  final now = DateTime.now(), today = DateTime(now.year, now.month, now.day);
  var sat = today.add(Duration(days: (DateTime.saturday - today.weekday + 7) % 7));
  if (kind == 'next') sat = sat.add(const Duration(days: 7));
  if (kind == 'long') { final fri = sat.subtract(const Duration(days: 1)); final a = fri.isBefore(today) ? fri.add(const Duration(days: 7)) : fri; return (a, a.add(const Duration(days: 3))); }
  return (sat, sat.add(const Duration(days: 1)));
}

class IdeaScreen extends StatefulWidget {
  const IdeaScreen({super.key, required this.kind});
  final String kind;
  @override
  State<IdeaScreen> createState() => _IdeaScreenState();
}

class _IdeaScreenState extends State<IdeaScreen> {
  List? items; String? title, err; late (DateTime, DateTime) dates = ideaDates(widget.kind);
  @override
  void initState() { super.initState(); load(); }
  Future<void> load() async {
    try {
      final r = await api.ideas(widget.kind);
      if (!mounted) return;
      setState(() {
        if (r is Map) {
          items = (r['items'] as List?) ?? [];
          title = r['title'] as String?;
          final d = r['dates'] as Map?;
          if (d?['checkin'] != null) dates = (DateTime.parse('${d!['checkin']}'), DateTime.parse('${d['checkout'] ?? d['checkin']}'));
        } else {
          items = r is List ? r : [];
        }
      });
    } catch (e) { if (mounted) setState(() { err = '$e'; items = []; }); }
  }

  void open(Map c) {
    context.read<AppState>().update((s) { s.checkin = iso(dates.$1); s.checkout = iso(dates.$2); s.last = {'place': '${c['name']}', 'lat': c['lat'], 'lng': c['lng']}; });
    context.push(Uri(path: '/search', queryParameters: {'place': '${c['name']}', if (c['lat'] != null) 'lat': '${c['lat']}', if (c['lng'] != null) 'lng': '${c['lng']}'}).toString());
  }

  @override
  Widget build(BuildContext context) {
    final info = ideaInfo[widget.kind] ?? ('Travel ', 'ideas', 'Places to go now', 'weekend');
    final nights = dates.$2.difference(dates.$1).inDays;
    return Scaffold(
      appBar: topBar(context, title ?? '${info.$1}${info.$2}'),
      body: MaxWidth(child: ListView(padding: const EdgeInsets.only(bottom: 120), children: [
        Padding(padding: const EdgeInsets.fromLTRB(20, 14, 20, 0), child: Row(children: [
          ClipRRect(borderRadius: BorderRadius.circular(18), child: Image.asset('assets/images/ill/${info.$4}.png', width: 64, height: 64, fit: BoxFit.cover)),
          const SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Headline([(info.$1, false), (info.$2, true)], size: 24),
            Text(info.$3, style: metaStyle(13.5)),
          ])),
        ])),
        Padding(padding: const EdgeInsets.fromLTRB(20, 14, 20, 4), child: CardBox(padding: const EdgeInsets.all(12), radius: 14, color: C.soft, border: C.soft, onTap: () async {
          final d = await showDateRangePicker(context: context, firstDate: DateTime.now(), lastDate: DateTime.now().add(const Duration(days: 365)), initialDateRange: DateTimeRange(start: dates.$1, end: dates.$2));
          if (d != null) setState(() => dates = (d.start, d.end.isAtSameMomentAs(d.start) ? d.start.add(const Duration(days: 1)) : d.end));
        }, child: Row(children: [
          const Icon(Icons.calendar_today_outlined, size: 18, color: C.red), const SizedBox(width: 10),
          Expanded(child: Text('${fmtShort(iso(dates.$1))} → ${fmtShort(iso(dates.$2))} · $nights night${nights == 1 ? '' : 's'}', style: lato(size: 14.5, weight: FontWeight.w800))),
          Text('Change', style: lato(size: 13, weight: FontWeight.w800, color: C.red)),
        ]))),
        const SizedBox(height: 10),
        if (items == null) ...List.generate(3, (_) => const Padding(padding: EdgeInsets.fromLTRB(20, 0, 20, 12), child: Skeleton(height: 176)))
        else if (items!.isEmpty) Empty(err != null ? 'Couldn’t load ideas' : 'No ideas here yet', body: err ?? 'Try nearby stays instead.', action: Btn('Stays near me', small: true, expand: false, onTap: () => context.push('/near')))
        else CardGrid(pad: 20, cols: R.cols(context, phone: 1, tablet: 2, desktop: 3), children: [for (final c in items!) GestureDetector(onTap: () => open(c as Map), child: AbsorbPointer(child: DestCard(c)))]),
      ])),
    );
  }
}
