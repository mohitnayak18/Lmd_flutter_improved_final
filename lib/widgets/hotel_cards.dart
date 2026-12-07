import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../app/theme.dart';
import '../services/format.dart';
import 'ui.dart';

/// Stay cards of the LMD app design:
///  'rail' / 'grid' = deal card (photo 4:3, red "Live deal" corner, heart, name, rating, area · km, Climate impact, price)
///  'list'          = result card (photo on the left, score, tags, price)
/// Partner stays with no live rate come with price null and priceLabel ("Get live deal").

class LiveCorner extends StatelessWidget {
  const LiveCorner({super.key});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(9, 5, 10, 5),
    decoration: const BoxDecoration(color: C.redLive, borderRadius: BorderRadius.only(topLeft: Radius.circular(20), bottomRight: Radius.circular(12))),
    child: Row(mainAxisSize: MainAxisSize.min, children: [
      Container(width: 6, height: 6, decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle)), const SizedBox(width: 5),
      Text('Live deal', style: lato(size: 11, weight: FontWeight.w900, color: Colors.white)),
    ]),
  );
}

String metaLine(Map h) => [h['area'], if (h['distanceKm'] != null) '${h['distanceKm']} km'].where((x) => x != null && '$x'.isNotEmpty).join(' · ');
String ratingLabel(num r) => r >= 9 ? 'Exceptional' : r >= 8.5 ? 'Excellent' : r >= 8 ? 'Very good' : r >= 7 ? 'Good' : 'Rated';

Widget priceText(Map h, {double size = 17, bool allIn = false}) => toNum(h['price']) == null
    ? Text('${h['priceLabel'] ?? 'Get live deal'}', style: lato(size: size, weight: FontWeight.w900))
    : Text.rich(TextSpan(children: [
        TextSpan(text: money(toNum(h['price']), h['currency']), style: lato(size: size, weight: FontWeight.w900)),
        TextSpan(text: allIn ? ' / night · all-in' : ' / night', style: lato(size: 12.5, color: C.meta)),
      ]));

class HotelCard extends StatelessWidget {
  const HotelCard(this.h, {super.key, this.kind = 'grid', this.width});
  final Map h; final String kind; final double? width;
  @override
  Widget build(BuildContext context) => kind == 'list' ? _list(context) : _deal(context);

  void _open(BuildContext context) => context.push('/hotel/${h['hotelId']}');

  Widget _deal(BuildContext context) {
    final r = toNum(h['rating']);
    final card = Material(
      color: Colors.white, clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: const BorderSide(color: C.border)),
      child: InkWell(onTap: () => _open(context), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
        AspectRatio(aspectRatio: 4 / 3, child: Stack(fit: StackFit.expand, children: [
          Photo(h['photo'], radius: 0),
          const Positioned(left: 0, top: 0, child: LiveCorner()),
          Positioned(right: 10, top: 10, child: FavButton('${h['hotelId']}', size: 36)),
        ])),
        Padding(padding: const EdgeInsets.fromLTRB(12, 8, 12, 8), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: SizedBox(height: 36, child: Text(str(h['name']), maxLines: 2, overflow: TextOverflow.ellipsis, style: lato(size: 14.5, weight: FontWeight.w700, height: 1.25)))),
            if (r != null) ...[const SizedBox(width: 6), const Icon(Icons.star_rounded, size: 15, color: C.star), Text(' ${str(h['rating'])}', style: lato(size: 13.5, weight: FontWeight.w700))],
          ]),
          const SizedBox(height: 4),
          Wrap(spacing: 4, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [Text(metaLine(h), maxLines: 1, overflow: TextOverflow.ellipsis, style: metaStyle(12.5)), const EcoTag()]),
          const SizedBox(height: 6),
          priceText(h),
          Text('All inclusive', style: metaStyle(12)),
        ])),
      ])),
    );
    return SizedBox(width: kind == 'rail' ? (width ?? 224) : width, child: card);
  }

  Widget _list(BuildContext context) {
    final r = toNum(h['rating']);
    final tags = ((h['tags'] as List?) ?? const []).map((e) => '$e').toList();
    return Material(
      color: Colors.white, clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: const BorderSide(color: C.border)),
      child: InkWell(onTap: () => _open(context), child: IntrinsicHeight(child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SizedBox(width: 118, child: Stack(fit: StackFit.expand, children: [
          ConstrainedBox(constraints: const BoxConstraints(minHeight: 150), child: Photo(h['photo'], radius: 0)),
          Positioned(left: 8, top: 8, child: FavButton('${h['hotelId']}', size: 34)),
        ])),
        const SizedBox(width: 12),
        Expanded(child: Padding(padding: const EdgeInsets.fromLTRB(0, 12, 12, 12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(str(h['name']), maxLines: 2, overflow: TextOverflow.ellipsis, style: lato(size: 15, weight: FontWeight.w900, height: 1.25)),
          const SizedBox(height: 3),
          Text([h['type'], metaLine(h)].where((x) => x != null && '$x'.isNotEmpty).join(' · '), maxLines: 1, overflow: TextOverflow.ellipsis, style: metaStyle(13)),
          if (r != null) Padding(padding: const EdgeInsets.only(top: 5), child: Row(children: [
            Container(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2), decoration: BoxDecoration(color: C.red, borderRadius: BorderRadius.circular(7)), child: Text(str(h['rating']), style: lato(size: 12, weight: FontWeight.w900, color: Colors.white))),
            const SizedBox(width: 6),
            Flexible(child: Text('${h['ratingLabel'] ?? ratingLabel(r)}${h['reviewCount'] != null ? ' (${h['reviewCount']})' : ''}', maxLines: 1, overflow: TextOverflow.ellipsis, style: lato(size: 13, weight: FontWeight.w700))),
          ])),
          if (tags.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: Wrap(spacing: 4, runSpacing: 4, children: [
            for (final t in tags.take(2)) Container(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2), decoration: BoxDecoration(color: t.toLowerCase().contains('free') ? C.greenTint : C.soft, borderRadius: BorderRadius.circular(6)), child: Text(t, style: lato(size: 11.5, weight: FontWeight.w700, color: t.toLowerCase().contains('free') ? C.green : C.ink))),
          ])),
          const Spacer(),
          const SizedBox(height: 8),
          priceText(h, size: 18, allIn: true),
        ]))),
      ]))),
    );
  }
}

/// Weekend getaway poster (photo 4:5, white frame, km chip, name and "from" price).
class CityCard extends StatelessWidget {
  const CityCard(this.c, {super.key, this.width = 220, this.height = 275});
  final Map c; final double? width; final double height;
  @override
  Widget build(BuildContext context) {
    final query = <String, String>{
      'place': '${c['name']}',
      if (c['lat'] != null) 'lat': '${c['lat']}',
      if (c['lng'] != null) 'lng': '${c['lng']}',
    };
    return SizedBox(width: width, height: height, child: GestureDetector(
      onTap: () => context.push(Uri(path: '/search', queryParameters: query).toString()),
      child: Container(clipBehavior: Clip.antiAlias, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: C.border)), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Expanded(child: Photo(placePhoto(c), fallback: placeAsset('${c['name'] ?? ''}'), radius: 0)),
        Padding(padding: const EdgeInsets.all(9), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(str(c['name']), maxLines: 1, overflow: TextOverflow.ellipsis, style: lato(size: 15, weight: FontWeight.w900)),
          if (c['distanceKm'] != null) Text('${c['distanceKm']} km', style: metaStyle(12)),
          Text(c['preview'] == true ? 'Browse this place' : c['minPrice'] == null ? 'Explore stays' : 'From ${money(toNum(c['minPrice']), c['currency'])} / night', maxLines: 1, overflow: TextOverflow.ellipsis, style: metaStyle(12)),
        ])),
      ])),
    ));
  }
}

/// Wide destination card (photo, name, km · country, price chip).
class DestCard extends StatelessWidget {
  const DestCard(this.c, {super.key, this.height = 176});
  final Map c; final double height;
  @override
  Widget build(BuildContext context) {
    final query = <String, String>{
      'place': '${c['name']}',
      if (c['lat'] != null) 'lat': '${c['lat']}',
      if (c['lng'] != null) 'lng': '${c['lng']}',
    };
    final subtitle = [
      if (c['distanceKm'] != null) '${c['distanceKm']} km',
      if (c['country'] != null && '${c['country']}'.isNotEmpty) '${c['country']}',
    ].join(' · ');
    return SizedBox(height: height, child: GestureDetector(
    onTap: () => context.push(Uri(path: '/search', queryParameters: query).toString()),
    child: ClipRRect(borderRadius: BorderRadius.circular(20), child: Stack(fit: StackFit.expand, children: [
      Photo(placePhoto(c), fallback: placeAsset('${c['name'] ?? ''}'), radius: 0),
      const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0x00000000), Color(0xB3000000)], stops: [.35, 1]))),
      Positioned(left: 14, right: 120, bottom: 12, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(str(c['name']), maxLines: 1, overflow: TextOverflow.ellipsis, style: lato(size: 22, weight: FontWeight.w900, color: Colors.white)),
        if (subtitle.isNotEmpty) Text(subtitle, style: lato(size: 13, color: Colors.white.withOpacity(.85))),
      ])),
      if (c['minPrice'] != null) Positioned(right: 12, bottom: 14, child: Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(99)), child: Text.rich(TextSpan(children: [TextSpan(text: 'from ', style: lato(size: 12.5, weight: FontWeight.w800)), TextSpan(text: money(toNum(c['minPrice']), c['currency']), style: lato(size: 12.5, weight: FontWeight.w900))])))),
    ])),
    ));
  }
}

/// Bundled photos used when a place has no photo from the API.
const _placePics = {'matheran': 'matheran', 'mahabaleshwar': 'mahabaleshwar', 'alibaug': 'alibaug', 'istanbul': 'istanbul', 'new york': 'newyork'};
const _placeFallbacks = ['hotel', 'matheran', 'mahabaleshwar', 'alibaug', 'istanbul', 'newyork'];

String? placePhoto(Map place) {
  final photo = place['photo'];
  if (photo is String && photo.trim().isNotEmpty) return photo;
  return placeAsset('${place['name'] ?? ''}');
}

String? placeAsset(String name) {
  final normalized = name.toLowerCase().trim();
  final known = _placePics[normalized];
  if (known != null) return 'asset:places/$known.jpg';

  final hash = normalized.codeUnits.fold<int>(0, (sum, unit) => sum + unit);
  final fallback = _placeFallbacks[hash % _placeFallbacks.length];
  return 'asset:places/$fallback.jpg';
}

/// Horizontal swipe row.
class Rail extends StatelessWidget {
  const Rail({
    super.key,
    required this.children,
    this.height = 350,
    this.controller,
    this.gap = 14,
    this.pad = 16,
  });

  final List<Widget> children;
  final double height, gap, pad;
  final ScrollController? controller;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: height,
    child: ListView.separated(
      controller: controller,
      scrollDirection: Axis.horizontal,
      padding: EdgeInsets.symmetric(horizontal: pad, vertical: 2),
      itemCount: children.length,
      separatorBuilder: (_, __) => SizedBox(width: gap),
      itemBuilder: (_, i) => children[i],
    ),
  );
}

/// Grid that wraps cards in N columns.
class CardGrid extends StatelessWidget {
  const CardGrid({super.key, required this.children, required this.cols, this.pad = 16, this.gap = 12});
  final List<Widget> children; final int cols; final double pad, gap;
  @override
  Widget build(BuildContext context) => Padding(padding: EdgeInsets.symmetric(horizontal: pad), child: LayoutBuilder(builder: (_, c) {
    final w = (c.maxWidth - gap * (cols - 1)) / cols;
    return Wrap(spacing: gap, runSpacing: gap, children: [for (final ch in children) SizedBox(width: w, child: ch)]);
  }));
}
