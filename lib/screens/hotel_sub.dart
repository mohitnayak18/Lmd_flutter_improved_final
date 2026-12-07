import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../app/responsive.dart';
import '../app/theme.dart';
import '../data/api.dart';
import '../services/format.dart';
import '../state/app_state.dart';
import '../widgets/live_map.dart';
import '../widgets/rate_extras.dart';
import '../widgets/ui.dart';
import 'hotel.dart';

/// Hotel detail pages: room, all photos, all reviews, all amenities, big map.

/// Loads the hotel once and builds a page from it.
class _HotelPage extends StatelessWidget {
  const _HotelPage({required this.id, required this.title, required this.builder});
  final String id, title; final Widget Function(BuildContext, Map) builder;
  @override
  Widget build(BuildContext context) => Scaffold(appBar: topBar(context, title), body: FutureBuilder(future: api.hotel(id), builder: (c, snap) {
    if (snap.hasError) return Empty('Couldn’t load this stay', body: '${snap.error}');
    if (!snap.hasData) return const Center(child: CircularProgressIndicator());
    return MaxWidth(max: 960, child: builder(c, snap.data as Map));
  }));
}

class RoomScreen extends StatelessWidget {
  const RoomScreen({super.key, required this.id, required this.roomId});
  final String id, roomId;
  @override
  Widget build(BuildContext context) => Scaffold(appBar: topBar(context, 'Room details'), body: FutureBuilder(future: Future.wait([api.hotel(id), api.rates(id)]), builder: (c, snap) {
    if (snap.hasError) return Empty('Couldn’t load this room', body: '${snap.error}');
    if (!snap.hasData) return const Center(child: CircularProgressIndicator());
    final h = snap.data![0] as Map;
    final rooms = (snap.data![1]['rooms'] as List?) ?? [];
    final r = rooms.cast<Map>().firstWhere((x) => '${x['roomId']}' == roomId, orElse: () => rooms.isEmpty ? {} : rooms.first as Map);
    if (r.isEmpty) return const Empty('This room just sold out', body: 'Go back to see other rooms.');
    final s = c.watch<AppState>();
    final photos = ((r['photos'] as List?) ?? [null]);
    return MaxWidth(max: 860, child: ListView(padding: const EdgeInsets.all(16), children: [
      SizedBox(height: 240, child: PageView(children: [for (final p in photos) Padding(padding: const EdgeInsets.only(right: 6), child: Photo(p, radius: 18))])),
      const SizedBox(height: 14), Text('${r['name']}', style: display(24)),
      Text('${h['name']}', style: metaStyle(14)),
      const SizedBox(height: 12),
      Wrap(spacing: 8, runSpacing: 8, children: [for (final (i, v) in [(Icons.square_foot, r['size']), (Icons.bed_outlined, r['bed']), (Icons.people_outline, r['maxOccupancy'] == null ? null : 'Up to ${r['maxOccupancy']} guests'), (Icons.landscape_outlined, r['view'])]) if (v != null) Pill('$v', icon: i)]),
      if (r['description'] != null) Padding(padding: const EdgeInsets.only(top: 14), child: Text('${r['description']}', style: const TextStyle(height: 1.5, color: C.ink2))),
      const SizedBox(height: 18), Text('In the room', style: h2(17)), const SizedBox(height: 8),
      Wrap(spacing: 8, runSpacing: 8, children: [for (final a in (r['amenities'] as List?) ?? []) Pill('$a', icon: Icons.check, iconColor: C.green)]),
      const SizedBox(height: 22), Text('All options', style: h2(17)),
      for (final x in r['rates']) CardBox(margin: const EdgeInsets.only(top: 10), padding: const EdgeInsets.all(14), child: Row(children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${x['boardName'] ?? x['name']}', style: const TextStyle(fontWeight: FontWeight.w800)),
          Text(x['refundable'] == true ? 'Free cancellation${x['freeCancelUntil'] != null ? ' till ${x['freeCancelUntil']}' : ''}' : 'Non-refundable', style: TextStyle(fontSize: 12.5, color: x['refundable'] == true ? C.green : C.berryStrong)),
          ...rateExtras(x as Map),
          if (x['payAtHotel'] == true) const Text('Pay at hotel available', style: TextStyle(fontSize: 12.5, color: C.green)),
          const SizedBox(height: 4), Text('${money(toNum(x['price']), x['currency'] ?? s.currency)} / night · ${s.nights} night${s.nights > 1 ? 's' : ''}', style: const TextStyle(fontWeight: FontWeight.w700)),
        ])),
        Btn('Book', small: true, expand: false, onTap: () => startBooking(context, h, r, x as Map)),
      ])),
    ]));
  }));
}

class PhotosScreen extends StatelessWidget {
  const PhotosScreen({super.key, required this.id});
  final String id;
  @override
  Widget build(BuildContext context) => _HotelPage(id: id, title: 'All photos', builder: (c, h) {
    final groups = (h['photoGroups'] as Map?) ?? {'All': h['photos'] ?? []};
    final cols = R.cols(c, phone: 2, tablet: 3, desktop: 4);
    return DefaultTabController(length: groups.length, child: Column(children: [
      TabBar(isScrollable: true, tabAlignment: TabAlignment.start, labelColor: C.berryStrong, indicatorColor: C.berry, tabs: [for (final k in groups.keys) Tab(text: '$k (${(groups[k] as List).length})')]),
      Expanded(child: TabBarView(children: [for (final k in groups.keys) GridView.count(padding: const EdgeInsets.all(12), crossAxisCount: cols, mainAxisSpacing: 8, crossAxisSpacing: 8, children: [for (final p in groups[k] as List) GestureDetector(onTap: () => showDialog(context: c, builder: (_) => Dialog(insetPadding: const EdgeInsets.all(12), child: InteractiveViewer(child: Photo(p, radius: 12)))), child: Photo(p, radius: 12))])])),
    ]));
  });
}

class ReviewsScreen extends StatelessWidget {
  const ReviewsScreen({super.key, required this.id});
  final String id;
  @override
  Widget build(BuildContext context) => Scaffold(appBar: topBar(context, 'Guest reviews'), body: FutureBuilder(future: api.reviews(id), builder: (c, snap) {
    if (snap.hasError) return Empty('Couldn’t load reviews', body: '${snap.error}');
    if (!snap.hasData) return const Center(child: CircularProgressIndicator());
    final r = snap.data as Map;
    final items = (r['items'] as List?) ?? [];
    final scores = (r['scores'] as Map?) ?? {};
    return MaxWidth(max: 860, child: ListView(padding: const EdgeInsets.all(16), children: [
      for (final e in scores.entries) Padding(padding: const EdgeInsets.symmetric(vertical: 4), child: Row(children: [SizedBox(width: 120, child: Text('${e.key}', style: metaStyle(13.5))), Expanded(child: ClipRRect(borderRadius: BorderRadius.circular(9), child: LinearProgressIndicator(value: ((toNum(e.value) ?? 0) / 10).toDouble(), minHeight: 8, backgroundColor: C.soft, color: C.green))), const SizedBox(width: 8), Text('${e.value}', style: const TextStyle(fontWeight: FontWeight.w700))])),
      if (r['pros'] != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text('Guests liked: ${(r['pros'] as List).join(', ')}', style: const TextStyle(color: C.green))),
      const SizedBox(height: 10),
      if (items.isEmpty) const Empty('No reviews yet'),
      for (final x in items) CardBox(margin: const EdgeInsets.only(top: 10), padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [CircleAvatar(radius: 16, backgroundColor: C.tint, child: Text('${x['name'] ?? 'G'}'[0], style: const TextStyle(color: C.berryStrong, fontWeight: FontWeight.w800))), const SizedBox(width: 8), Expanded(child: Text('${x['name']} · ${x['type'] ?? ''} · ${x['date'] ?? ''}', style: const TextStyle(fontWeight: FontWeight.w600))), Text('${x['score'] ?? ''}', style: const TextStyle(fontWeight: FontWeight.w800, color: C.green))]),
        if (x['headline'] != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text('${x['headline']}', style: const TextStyle(fontWeight: FontWeight.w700))),
        if (x['pros'] != null) Padding(padding: const EdgeInsets.only(top: 4), child: Text('👍 ${x['pros']}', style: const TextStyle(height: 1.4))),
        if (x['cons'] != null) Padding(padding: const EdgeInsets.only(top: 4), child: Text('👎 ${x['cons']}', style: const TextStyle(height: 1.4, color: C.ink2))),
      ])),
    ]));
  }));
}

class AmenitiesScreen extends StatelessWidget {
  const AmenitiesScreen({super.key, required this.id});
  final String id;
  @override
  Widget build(BuildContext context) => _HotelPage(id: id, title: 'All amenities', builder: (c, h) => ListView(padding: const EdgeInsets.all(16), children: [
    Wrap(spacing: 8, runSpacing: 8, children: [for (final f in (h['facilities'] as List?) ?? []) Pill('$f', icon: Icons.check, iconColor: C.green)]),
    const SizedBox(height: 18),
    for (final e in ((h['facilityGroups'] as Map?) ?? {}).entries) Padding(padding: const EdgeInsets.only(bottom: 14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('${e.key}', style: h2(16)), const SizedBox(height: 4), Text('${e.value}', style: metaStyle(14))])),
  ]));
}

class MapScreen extends StatelessWidget {
  const MapScreen({super.key, required this.id});
  final String id;
  @override
  Widget build(BuildContext context) => _HotelPage(id: id, title: 'Map and directions', builder: (c, h) => Column(children: [
    Expanded(child: h['lat'] == null ? const Empty('Location not available') : LiveMap(hotels: [h], centre: h, zoom: 15, single: true)),
    Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text('${h['name']}', style: h2(17)), Text('${h['address'] ?? ''}', style: metaStyle(14)),
      for (final n in (h['nearby'] as List?) ?? []) Padding(padding: const EdgeInsets.only(top: 8), child: Row(children: [Icon(nearIcon(n['type']), size: 18, color: C.berryStrong), const SizedBox(width: 8), Expanded(child: Text('${n['name']}')), Text('${n['distanceKm']} km', style: metaStyle())])),
      const SizedBox(height: 12),
      Btn('Get directions', icon: Icons.directions, onTap: () => launchUrl(Uri.parse('https://www.google.com/maps/dir/?api=1&destination=${h['lat']},${h['lng']}'), mode: LaunchMode.externalApplication)),
    ])),
  ]));
}
