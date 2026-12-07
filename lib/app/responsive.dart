import 'package:flutter/material.dart';

/// One app for every screen: phone (< 600), tablet (600–1023), large / desktop (1024+). Same pages, wider layouts.
enum ScreenSize { phone, tablet, desktop }

class R {
  static ScreenSize of(BuildContext c) {
    final w = MediaQuery.sizeOf(c).width;
    return w >= 1024 ? ScreenSize.desktop : (w >= 600 ? ScreenSize.tablet : ScreenSize.phone);
  }
  static bool phone(BuildContext c) => of(c) == ScreenSize.phone;
  static bool wide(BuildContext c) => of(c) != ScreenSize.phone;
  static bool desktop(BuildContext c) => of(c) == ScreenSize.desktop;
  /// Columns for card grids.
  static int cols(BuildContext c, {int phone = 1, int tablet = 2, int desktop = 4}) => switch (of(c)) { ScreenSize.phone => phone, ScreenSize.tablet => tablet, ScreenSize.desktop => desktop };
  /// Side padding of page content.
  static double pad(BuildContext c) => switch (of(c)) { ScreenSize.phone => 16, ScreenSize.tablet => 24, ScreenSize.desktop => 32 };
}

/// Centres content and limits its width on large screens (1240 px like the website, 860 for forms).
class MaxWidth extends StatelessWidget {
  const MaxWidth({super.key, required this.child, this.max = 1240});
  final Widget child;
  final double max;
  @override
  Widget build(BuildContext context) => Align(alignment: Alignment.topCenter, child: ConstrainedBox(constraints: BoxConstraints(maxWidth: max), child: child));
}
