import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../app/responsive.dart';
import '../app/theme.dart';
import 'triplanner.dart';

/// App frame: floating pill bottom bar on phones (selected tab = black pill), side rail with the logo on tablets
/// and computers, and the black Travox button on the main tabs.
class Shell extends StatelessWidget {
  const Shell({super.key, required this.child, required this.location});
  final Widget child; final String location;

  static const tabs = [
    ('/', Icons.home_outlined, 'Home'),
    ('/search', Icons.search_rounded, 'Search'),
    ('/near', Icons.location_on_outlined, 'Near me'),
    ('/trips', Icons.work_outline_rounded, 'Trips'),
    ('/account', Icons.person_outline_rounded, 'Account'),
  ];
  static const _tabPages = ['/', '/search', '/near', '/trips', '/account', '/saved', '/destinations', '/getaways'];

  int get _index {
    if (location == '/') return 0;
    if (location.startsWith('/search') || location.startsWith('/type') || location.startsWith('/plan') || location.startsWith('/city')) return 1;
    if (location.startsWith('/near')) return 2;
    if (location.startsWith('/trips')) return 3;
    if (location.startsWith('/account') || location.startsWith('/saved')) return 4;
    return -1;
  }
  bool get _isTabPage => _tabPages.contains(location) || location.startsWith('/near');

  @override
  Widget build(BuildContext context) {
    if (R.wide(context)) {
      return Scaffold(
        floatingActionButton: _isTabPage ? const TriplannerButton() : null,
        body: Row(children: [
          NavigationRail(
            selectedIndex: _index < 0 ? null : _index, labelType: NavigationRailLabelType.all, backgroundColor: Colors.white, indicatorColor: C.navy,
            leading: Padding(padding: const EdgeInsets.symmetric(vertical: 18), child: GestureDetector(onTap: () => context.go('/'), child: const LogoMark(color: C.red, size: 15))),
            destinations: [for (final t in tabs) NavigationRailDestination(icon: Icon(t.$2), selectedIcon: Icon(t.$2, color: Colors.white), label: Text(t.$3, style: lato(size: 12, weight: FontWeight.w700)))],
            onDestinationSelected: (i) => context.go(tabs[i].$1),
          ),
          const VerticalDivider(width: 1),
          Expanded(child: child),
        ]),
      );
    }
    return Scaffold(
      extendBody: true,
      body: child,
      floatingActionButton: _isTabPage ? Padding(padding: const EdgeInsets.only(bottom: 4), child: const TriplannerButton()) : null,
      bottomNavigationBar: _isTabPage ? SafeArea(top: false, child: Container(
        margin: const EdgeInsets.fromLTRB(12, 0, 12, 10), padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24), border: Border.all(color: C.border), boxShadow: [BoxShadow(color: C.navy.withOpacity(.18), blurRadius: 30, offset: const Offset(0, 8))]),
        child: Row(children: [
          for (var i = 0; i < tabs.length; i++) Expanded(child: _NavItem(icon: tabs[i].$2, label: tabs[i].$3, on: i == _index, onTap: () => context.go(tabs[i].$1))),
        ]),
      )) : null,
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({required this.icon, required this.label, required this.on, required this.onTap});
  final IconData icon; final String label; final bool on; final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Semantics(selected: on, button: true, label: label, child: GestureDetector(
    onTap: onTap, behavior: HitTestBehavior.opaque,
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 200), padding: const EdgeInsets.symmetric(vertical: 7),
      decoration: BoxDecoration(color: on ? C.navy : Colors.transparent, borderRadius: BorderRadius.circular(18)),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 21, color: on ? Colors.white : const Color(0xFF7A7E8F)),
        const SizedBox(height: 2),
        Text(label, maxLines: 1, overflow: TextOverflow.fade, softWrap: false, style: lato(size: 12, weight: FontWeight.w700, color: on ? Colors.white : const Color(0xFF7A7E8F))),
      ]),
    ),
  ));
}

/// The stacked "Last / Minutes / Deal" word mark of the design.
class LogoMark extends StatelessWidget {
  const LogoMark({super.key, this.color = Colors.white, this.size = 17});
  final Color color; final double size;
  @override
  Widget build(BuildContext context) {
    final st = lato(size: size, weight: FontWeight.w900, color: color, height: .82, spacing: -0.04 * size);
    return Semantics(label: 'Last Minutes Deal', child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
      Padding(padding: EdgeInsets.only(left: size * 1.18), child: Text('Last', style: st)),
      Text('Minutes', style: st),
      Padding(padding: EdgeInsets.only(left: size * 1.06), child: Text('Deal', style: st)),
    ]));
  }
}
