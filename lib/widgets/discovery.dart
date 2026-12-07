import 'package:flutter/material.dart';
import '../app/theme.dart';
import '../services/format.dart';
import 'hotel_cards.dart';
import 'ui.dart';

class DiscoveryRows extends StatelessWidget {
  const DiscoveryRows({super.key, required this.groups, required this.onSelect, this.hide = const {'explore'}});
  final List groups; final Set<String> hide;
  final void Function(Map group, Map card) onSelect;

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
    for (final g in groups.whereType<Map>().where((g) => !hide.contains('${g['id']}'))) ...[
      SectionHead(str(g['title']), sub: g['sub'] == null ? null : str(g['sub'])),
      Rail(height: 136, gap: 10, children: [
        for (final c in ((g['cards'] as List?) ?? const []).whereType<Map>()) _Tile(c, () => onSelect(g, c)),
      ]),
    ],
  ]);
}

class _Tile extends StatelessWidget {
  const _Tile(this.c, this.onTap);
  final Map c; final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => SizedBox(width: 128, child: GestureDetector(onTap: onTap, child: ClipRRect(borderRadius: BorderRadius.circular(18), child: Stack(fit: StackFit.expand, children: [
    Container(color: C.soft),
    if (c['image'] != null) Photo(c['image'], radius: 0),
    const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0x00000000), Color(0xB3000000)], stops: [.4, 1]))),
    Positioned(left: 10, right: 10, bottom: 10, child: Text(str(c['title']), maxLines: 2, overflow: TextOverflow.ellipsis, style: lato(size: 14, weight: FontWeight.w900, color: Colors.white, height: 1.2))),
  ]))));
}