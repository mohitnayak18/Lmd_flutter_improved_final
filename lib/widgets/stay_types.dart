import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../app/responsive.dart';
import '../app/theme.dart';
import '../data/api.dart';
import '../state/app_state.dart';

/// Stay-type icons directly below the search box (approved design).
/// Only types that have stays near the guest appear (GET /stay-types). Tap → nearest-first search of that type.
class StayTypes extends StatefulWidget {
  const StayTypes({super.key});
  @override
  State<StayTypes> createState() => _StayTypesState();
}

class _StayTypesState extends State<StayTypes> {
  List types = [];
  String key = '';
  static const _look = <String, (IconData, Color, Color)>{
    'hotel': (Icons.apartment_outlined, Color(0xFF2563EB), Color(0xFFE8F0FE)),
    'villa': (Icons.home_outlined, Color(0xFF0F7A47), Color(0xFFE5F5EC)),
    'luxury-villa': (Icons.workspace_premium_outlined, Color(0xFFB45309), Color(0xFFFEF3E2)),
    'resort': (Icons.beach_access_outlined, Color(0xFF0891B2), Color(0xFFE0F7FA)),
    'camping': (Icons.change_history_outlined, Color(0xFF6D28D9), Color(0xFFF1ECFE)),
    'homestay': (Icons.cottage_outlined, Color(0xFFB71D53), Color(0xFFFBE7EE)),
    'bnb': (Icons.coffee_outlined, Color(0xFFB45309), Color(0xFFFEF3E2)),
  };

  void _load(AppState s) {
    final k = '${s.point?['lat']}|${s.point?['lng']}|${s.checkin}';
    if (s.point == null || k == key) return;
    key = k;
    api.stayTypes().then((t) {
      if (mounted) {
        setState(() => types = (t as List?) ?? []);
      }
    }).catchError((_) {});
  }

  @override
  Widget build(BuildContext context) {
    _load(context.watch<AppState>());
    if (types.isEmpty) return const SizedBox();   // nothing near the guest yet: no empty row
    return Padding(
      padding: EdgeInsets.fromLTRB(R.pad(context), 20, R.pad(context), 4),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Text('Browse by stay type', style: h2(R.wide(context) ? 18 : 17)),
        ),
        LayoutBuilder(builder: (context, constraints) {
          final columns = constraints.maxWidth >= 1024 ? types.length.clamp(1, 7).toInt() : constraints.maxWidth >= 600 ? 4 : 3;
          final gap = constraints.maxWidth >= 600 ? 12.0 : 8.0;
          final tileWidth = (constraints.maxWidth - gap * (columns - 1)) / columns;
          return Wrap(spacing: gap, runSpacing: gap, children: [
            for (final raw in types)
              Builder(builder: (context) {
                final t = raw as Map;
                final key = '${t['key']}';
                final (icon, fg, bg) = _look[key] ?? _look['hotel']!;
                return SizedBox(width: tileWidth, child: Semantics(
                  button: true,
                  label: '${t['label']}, ${t['count']} near you',
                  child: Material(
                    color: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: const BorderSide(color: C.border)),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () => context.push('/search?type=${Uri.encodeComponent(key)}'),
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: 8, vertical: R.wide(context) ? 12 : 10),
                        child: Column(mainAxisSize: MainAxisSize.min, children: [
                          Container(width: 44, height: 44, decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(14)), child: Icon(icon, color: fg, size: 22)),
                          const SizedBox(height: 7),
                          Text('${t['label']}', textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis, style: lato(size: 12.5, weight: FontWeight.w700, height: 1.15)),
                        ]),
                      ),
                    ),
                  ),
                ));
              }),
          ]);
        }),
      ]),
    );
  }
}
