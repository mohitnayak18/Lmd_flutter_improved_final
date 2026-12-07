import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../app/responsive.dart';
import '../app/theme.dart';
import '../state/app_state.dart';

/// Shared building blocks of the LMD app design.

/// Main button: red, 14 px corners. ghost = white with a grey border. dark = black. outline = red border.
class Btn extends StatelessWidget {
  const Btn(this.label, {super.key, this.onTap, this.icon, this.ghost = false, this.amber = false, this.small = false, this.busy = false, this.expand = true, this.dark = false, this.outline = false, this.leading});
  final String label; final VoidCallback? onTap; final IconData? icon; final bool ghost, amber, small, busy, expand, dark, outline; final Widget? leading;
  @override
  Widget build(BuildContext context) {
    final bg = ghost || outline ? Colors.white : (dark ? C.navy : C.red);
    final fg = ghost ? C.ink : (outline ? C.red : Colors.white);
    final side = ghost ? const BorderSide(color: C.border, width: 1.5) : (outline ? const BorderSide(color: C.red, width: 1.5) : BorderSide.none);
    final r = BorderRadius.circular(small ? 12 : 14);
    final child = Row(mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, children: [
      if (busy) SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: fg))
      else if (leading != null) leading!
      else if (icon != null) Icon(icon, size: small ? 16 : 18, color: fg),
      if (icon != null || busy || leading != null) const SizedBox(width: 8),
      Flexible(child: Text(label, overflow: TextOverflow.ellipsis, style: lato(color: fg, weight: FontWeight.w900, size: small ? 13.5 : 15))),
    ]);
    return Opacity(
      opacity: onTap == null && !busy ? .5 : 1.0,
      child: Material(color: bg, shape: RoundedRectangleBorder(borderRadius: r, side: side), child: InkWell(borderRadius: r, onTap: busy ? null : onTap,
        child: SizedBox(height: small ? 42 : 50, child: Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: child)))),
    );
  }
}

/// Chip. on = selected (black). red = selected in red.
class Pill extends StatelessWidget {
  const Pill(this.label, {super.key, this.on = false, this.onTap, this.icon, this.iconColor, this.bg, this.red = false});
  final String label; final bool on, red; final VoidCallback? onTap; final IconData? icon; final Color? iconColor, bg;
  @override
  Widget build(BuildContext context) {
    final sel = on ? (red ? C.red : C.navy) : null;
    return Material(
      color: sel ?? (bg ?? Colors.white), shape: StadiumBorder(side: BorderSide(color: sel ?? C.border)),
      child: InkWell(customBorder: const StadiumBorder(), onTap: onTap, child: Padding(padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8), child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (icon != null) ...[Icon(icon, size: 15, color: on ? Colors.white : (iconColor ?? C.ink)), const SizedBox(width: 5)],
        Text(label, style: lato(size: 13, weight: FontWeight.w700, color: on ? Colors.white : C.ink)),
      ]))),
    );
  }
}

/// Horizontal row of chips.
class ChipRow extends StatelessWidget {
  const ChipRow({super.key, required this.children, this.pad = 16, this.height = 40});
  final List<Widget> children; final double pad, height;
  @override
  Widget build(BuildContext context) => SizedBox(height: height, child: ListView.separated(scrollDirection: Axis.horizontal, padding: EdgeInsets.symmetric(horizontal: pad), itemCount: children.length, separatorBuilder: (_, __) => const SizedBox(width: 6), itemBuilder: (_, i) => Center(child: children[i])));
}

/// Round icon button (white circle).
class RoundIcon extends StatelessWidget {
  const RoundIcon(this.icon, {super.key, this.onTap, this.size = 40, this.tooltip, this.color = C.ink, this.border = true});
  final IconData icon; final VoidCallback? onTap; final double size; final String? tooltip; final Color color; final bool border;
  @override
  Widget build(BuildContext context) => Tooltip(message: tooltip ?? '', child: Material(color: Colors.white, shape: CircleBorder(side: border ? const BorderSide(color: C.border) : BorderSide.none), child: InkWell(customBorder: const CircleBorder(), onTap: onTap, child: SizedBox(width: size, height: size, child: Icon(icon, size: size * .47, color: color)))));
}

/// Red hero background with rounded bottom (Home).
class Glossy extends StatelessWidget {
  const Glossy({super.key, required this.child, this.radius = 32, this.padding});
  final Widget child; final double radius; final EdgeInsets? padding;
  @override
  Widget build(BuildContext context) => Container(decoration: BoxDecoration(color: C.red, borderRadius: BorderRadius.vertical(bottom: Radius.circular(radius))), padding: padding, child: child);
}

/// Heading with accent parts: Headline([('True ', false), ('Last Minute', true)]). Accent parts are red.
class Headline extends StatelessWidget {
  const Headline(this.parts, {super.key, this.size = 26, this.align = TextAlign.start, this.serifColor = C.red, this.color = C.ink});
  final List<(String, bool)> parts; final double size; final TextAlign align; final Color serifColor, color;
  @override
  Widget build(BuildContext context) => Text.rich(TextSpan(children: [for (final (t, it) in parts) TextSpan(text: t, style: it ? serif(size, color: serifColor) : display(size, color: color))]), textAlign: align);
}

/// Section title with optional subtitle and "See all ›".
class SectionHead extends StatelessWidget {
  const SectionHead(this.title, {super.key, this.sub, this.seeAll, this.seeLabel = 'See all', this.top = 30, this.accent});
  final String title; final String? sub, seeAll, accent; final String seeLabel; final double top;
  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(R.pad(context), top, R.pad(context), 12),
    child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text.rich(TextSpan(children: [TextSpan(text: title, style: h2(R.wide(context) ? 22 : 20)), if (accent != null) TextSpan(text: accent, style: h2(R.wide(context) ? 22 : 20).copyWith(color: C.red))])),
        if (sub != null) Padding(padding: const EdgeInsets.only(top: 2), child: Text(sub!, style: metaStyle(13.5))),
      ])),
      if (seeAll != null) InkWell(onTap: () => context.push(seeAll!), child: Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: Row(children: [Text(seeLabel, style: lato(size: 15, weight: FontWeight.w700, color: C.navy)), const Icon(Icons.chevron_right_rounded, size: 20, color: C.navy)]))),
    ]),
  );
}

/// Photo from the API (URL), a bundled picture (asset:places/hotel.jpg) or a soft placeholder.
class Photo extends StatelessWidget {
  const Photo(this.url, {super.key, this.height, this.radius = 16, this.width, this.fallback});
  final String? url; final double? height, width; final double radius; final String? fallback;
  @override
  Widget build(BuildContext context) {
    final ph = Container(color: C.soft, alignment: Alignment.center, child: const Icon(Icons.apartment_rounded, color: Color(0xFFC4C7D2), size: 30));
    Widget assetImage(String path) => Image.asset(path.startsWith('asset:') ? 'assets/images/${path.substring(6)}' : path, fit: BoxFit.cover, errorBuilder: (_, __, ___) => ph);
    final fallbackImage = fallback == null ? ph : assetImage(fallback!);
    final u = url ?? '';
    final Widget img = u.isEmpty ? fallbackImage : u.startsWith('asset:')
        ? assetImage(u)
        : CachedNetworkImage(imageUrl: u, fit: BoxFit.cover, placeholder: (_, __) => fallbackImage, errorWidget: (_, __, ___) => fallbackImage);
    return ClipRRect(borderRadius: BorderRadius.circular(radius), child: SizedBox(height: height, width: width, child: img));
  }
}

/// Reusable lightweight loading animation; no extra API or dependency.
class TravelLoading extends StatefulWidget {
  const TravelLoading({super.key, this.label = 'Finding best deal…'});
  final String label;
  @override
  State<TravelLoading> createState() => _TravelLoadingState();
}
class _TravelLoadingState extends State<TravelLoading> with SingleTickerProviderStateMixin {
  late final AnimationController _motion = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600));
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.of(context).disableAnimations) { _motion.stop(); } else if (!_motion.isAnimating) { _motion.repeat(); }
  }
  @override
  void dispose() { _motion.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => Semantics(label: widget.label, liveRegion: true, child: ExcludeSemantics(child: Column(mainAxisSize: MainAxisSize.min, children: [
    AnimatedBuilder(animation: _motion, builder: (context, _) {
      final pulse = MediaQuery.of(context).disableAnimations ? 0.0 : Curves.easeInOut.transform(1.0 - (2.0 * _motion.value - 1.0).abs());
      return Transform.translate(offset: Offset(0, -4 * pulse), child: Transform.scale(scale: 1 + 0.12 * pulse, child: const Icon(Icons.hotel_outlined, size: 28, color: Colors.black)));
    }),
    const SizedBox(height: 8), Text(widget.label, textAlign: TextAlign.center, style: metaStyle(12)),
  ])));
}

class Skeleton extends StatelessWidget {
  const Skeleton({super.key, this.height = 200, this.width, this.radius = 18, this.label = 'Finding best deal…', this.animated = false});
  final bool animated;
  final double height; final double? width; final double radius; final String label;
  @override
  Widget build(BuildContext context) => Container(height: height, width: width, decoration: BoxDecoration(color: C.soft, borderRadius: BorderRadius.circular(radius)), child: animated ? Center(child: TravelLoading(label: label)) : null);
}

class Empty extends StatelessWidget {
  const Empty(this.title, {super.key, this.body, this.action, this.icon = Icons.search_rounded});
  final String title; final String? body; final Widget? action; final IconData icon;
  @override
  Widget build(BuildContext context) => Padding(padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40), child: Column(children: [
    Container(width: 56, height: 56, decoration: const BoxDecoration(color: C.redTint, shape: BoxShape.circle), child: Icon(icon, color: C.red)),
    const SizedBox(height: 12), Text(title, textAlign: TextAlign.center, style: lato(size: 17, weight: FontWeight.w900)),
    if (body != null) Padding(padding: const EdgeInsets.only(top: 6), child: Text(body!, textAlign: TextAlign.center, style: metaStyle(14))),
    if (action != null) Padding(padding: const EdgeInsets.only(top: 14), child: action),
  ]));
}

/// White card with a light border, 18 px corners. redBorder = the design's highlighted card.
class CardBox extends StatelessWidget {
  const CardBox({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.color = Colors.white, this.border = C.border, this.onTap, this.margin, this.radius = 18, this.borderWidth = 1});
  final Widget child; final EdgeInsets padding; final Color color, border; final VoidCallback? onTap; final EdgeInsets? margin; final double radius, borderWidth;
  @override
  Widget build(BuildContext context) => Padding(padding: margin ?? EdgeInsets.zero, child: Material(color: color, clipBehavior: Clip.antiAlias, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radius), side: BorderSide(color: border, width: borderWidth)), child: InkWell(onTap: onTap, child: Padding(padding: padding, child: child))));
}

class Tag extends StatelessWidget {
  const Tag(this.text, {super.key, this.color = C.green, this.bg = C.greenTint, this.icon});
  final String text; final Color color, bg; final IconData? icon;
  @override
  Widget build(BuildContext context) => Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3), decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(8)), child: Row(mainAxisSize: MainAxisSize.min, children: [
    if (icon != null) ...[Icon(icon, size: 13, color: color), const SizedBox(width: 4)],
    Text(text, style: lato(size: 12, weight: FontWeight.w700, color: color)),
  ]));
}

/// "Climate impact" green tag on stay cards.
class EcoTag extends StatelessWidget {
  const EcoTag({super.key});
  @override
  Widget build(BuildContext context) => Container(padding: const EdgeInsets.fromLTRB(5, 2, 7, 2), decoration: BoxDecoration(color: const Color(0xFFE8F6EE), borderRadius: BorderRadius.circular(99)), child: Row(mainAxisSize: MainAxisSize.min, children: [
    const Icon(Icons.eco_outlined, size: 12, color: C.green), const SizedBox(width: 3), Text('Climate impact', style: lato(size: 10.5, weight: FontWeight.w900, color: C.green)),
  ]));
}

class Stars extends StatelessWidget {
  const Stars({super.key, this.n = 5, this.size = 14});
  final int n; final double size;
  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: List.generate(n, (_) => Icon(Icons.star_rounded, size: size, color: C.star)));
}

/// Heart button that saves a hotel to the wishlist.
class FavButton extends StatelessWidget {
  const FavButton(this.id, {super.key, this.size = 40});
  final String id; final double size;
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final on = s.favs.contains(id);
    return Material(color: Colors.white, shape: const CircleBorder(), child: InkWell(customBorder: const CircleBorder(), onTap: () { final r = s.toggleFav(id); toast(context, r ? 'Saved to your list' : 'Removed'); }, child: SizedBox(width: size, height: size, child: Icon(on ? Icons.favorite_rounded : Icons.favorite_border_rounded, size: size * .5, color: on ? C.hot : C.ink))));
  }
}

void toast(BuildContext context, String msg) => ScaffoldMessenger.of(context)..hideCurrentSnackBar()..showSnackBar(SnackBar(content: Text(msg), duration: const Duration(seconds: 2)));

/// Form field with a small grey label above it.
class Field extends StatelessWidget {
  const Field(this.label, {super.key, required this.controller, this.hint, this.keyboard, this.error, this.lines = 1, this.autofill, this.obscure = false, this.suffix, this.onChanged, this.maxLength});
  final String label; final TextEditingController controller; final String? hint, error; final TextInputType? keyboard; final int lines; final Iterable<String>? autofill; final bool obscure; final Widget? suffix; final ValueChanged<String>? onChanged; final int? maxLength;
  @override
  Widget build(BuildContext context) => Padding(padding: const EdgeInsets.only(top: 12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    if (label.isNotEmpty) ...[Text(label, style: lato(size: 12.5, weight: FontWeight.w700, color: C.meta)), const SizedBox(height: 5)],
    TextField(controller: controller, keyboardType: keyboard, maxLines: obscure ? 1 : lines, obscureText: obscure, autofillHints: autofill, onChanged: onChanged, maxLength: maxLength, style: lato(size: 15), decoration: InputDecoration(hintText: hint, errorText: error, suffixIcon: suffix, counterText: '')),
  ]));
}

/// Top bar of inner pages: round back button, bold title, small grey subtitle.
PreferredSizeWidget topBar(BuildContext context, String title, {List<Widget>? actions, String? sub, VoidCallback? onBack}) => PreferredSize(
  preferredSize: const Size.fromHeight(60),
  child: SafeArea(bottom: false, child: Container(
    height: 60, padding: const EdgeInsets.symmetric(horizontal: 12), decoration: const BoxDecoration(color: Colors.white, border: Border(bottom: BorderSide(color: C.border))),
    child: Row(children: [
      RoundIcon(Icons.chevron_left_rounded, onTap: onBack ?? () => context.canPop() ? context.pop() : context.go('/')),
      const SizedBox(width: 10),
      Expanded(child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (title.isNotEmpty) Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: lato(size: 16, weight: FontWeight.w900)),
        if (sub != null) Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: metaStyle(12)),
      ])),
      ...?actions,
    ]),
  )),
);

/// Fixed bottom bar (price + button) used on hotel, room, checkout, pickers.
class BottomBar extends StatelessWidget {
  const BottomBar({super.key, this.price, this.sub, this.subColor = C.green, required this.button});
  final String? price, sub; final Color subColor; final Widget button;
  @override
  Widget build(BuildContext context) => SafeArea(top: false, child: Container(
    margin: const EdgeInsets.fromLTRB(12, 0, 12, 10), padding: const EdgeInsets.fromLTRB(16, 10, 10, 10),
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22), border: Border.all(color: C.border), boxShadow: [BoxShadow(color: C.navy.withOpacity(.18), blurRadius: 30, offset: const Offset(0, 8))]),
    child: Row(children: [
      if (price != null || sub != null) Expanded(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (price != null) Text(price!, style: lato(size: 20, weight: FontWeight.w900)),
        if (sub != null) Text(sub!, maxLines: 1, overflow: TextOverflow.ellipsis, style: lato(size: 12, color: subColor)),
      ])),
      if (price == null && sub == null) Expanded(child: button) else button,
    ]),
  ));
}

/// Small red button used in bottom bars ("See rooms", "Select", "Apply").
class GoBtn extends StatelessWidget {
  const GoBtn(this.label, {super.key, this.onTap, this.busy = false, this.white = false});
  final String label; final VoidCallback? onTap; final bool busy, white;
  @override
  Widget build(BuildContext context) => Opacity(opacity: onTap == null && !busy ? .5 : 1, child: Material(color: white ? Colors.white : C.red, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: white ? const BorderSide(color: C.red, width: 1.5) : BorderSide.none), child: InkWell(borderRadius: BorderRadius.circular(14), onTap: busy ? null : onTap, child: Padding(padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13), child: busy ? SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: white ? C.red : Colors.white)) : Text(label, textAlign: TextAlign.center, style: lato(size: 15, weight: FontWeight.w900, color: white ? C.red : Colors.white))))));
}

/// Grey group title + white rounded group of rows (Account page).
class RowGroup extends StatelessWidget {
  const RowGroup(this.title, this.rows, {super.key});
  final String? title; final List<Widget> rows;
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
    if (title != null) Padding(padding: const EdgeInsets.fromLTRB(16, 20, 16, 8), child: Text(title!, style: lato(size: 13, weight: FontWeight.w800, color: C.meta))),
    Container(margin: const EdgeInsets.symmetric(horizontal: 16), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: C.border)), clipBehavior: Clip.antiAlias, child: Column(children: [
      for (var i = 0; i < rows.length; i++) ...[if (i > 0) const Divider(height: 1), rows[i]],
    ])),
  ]);
}

/// One row: red icon box, label, value and chevron.
class RowLink extends StatelessWidget {
  const RowLink(this.icon, this.label, {super.key, this.value, this.onTap, this.sub, this.trailing});
  final IconData icon; final String label; final String? value, sub; final VoidCallback? onTap; final Widget? trailing;
  @override
  Widget build(BuildContext context) => InkWell(onTap: onTap, child: Padding(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12), child: Row(children: [
    Container(width: 36, height: 36, decoration: BoxDecoration(color: C.redTint, borderRadius: BorderRadius.circular(11)), child: Icon(icon, size: 18, color: C.red)),
    const SizedBox(width: 12),
    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(label, style: lato(size: 15, weight: FontWeight.w700)), if (sub != null) Text(sub!, style: metaStyle(12))])),
    if (value != null) Padding(padding: const EdgeInsets.only(left: 6), child: Text(value!, style: lato(size: 13, weight: FontWeight.w600, color: C.meta))),
    trailing ?? const Icon(Icons.chevron_right_rounded, size: 18, color: C.meta),
  ])));
}

/// Page heading under a top bar: "Welcome *back*".
class PageHead extends StatelessWidget {
  const PageHead(this.parts, {super.key, this.sub, this.size = 26});
  final List<(String, bool)> parts; final String? sub; final double size;
  @override
  Widget build(BuildContext context) => Padding(padding: const EdgeInsets.fromLTRB(20, 6, 20, 14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Headline(parts, size: size),
    if (sub != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(sub!, style: metaStyle(14.5).copyWith(height: 1.5))),
  ]));
}

/// Section block of the hotel/room pages: grey 8 px line on top, title, optional subtitle.
class Block extends StatelessWidget {
  const Block(this.title, {super.key, this.sub, required this.child, this.action, this.blockKey});
  final String title; final String? sub; final Widget child; final Widget? action; final Key? blockKey;
  @override
  Widget build(BuildContext context) => Container(key: blockKey, padding: const EdgeInsets.all(20), decoration: const BoxDecoration(border: Border(top: BorderSide(color: C.soft, width: 8))), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
    Row(children: [Expanded(child: Text(title, style: h2(20))), if (action != null) action!]),
    if (sub != null) Padding(padding: const EdgeInsets.only(top: 2), child: Text(sub!, style: metaStyle(13))),
    const SizedBox(height: 10), child,
  ]));
}

/// Google "G" logo for the Continue with Google button.
class GoogleLogo extends StatelessWidget {
  const GoogleLogo({super.key, this.size = 18});
  final double size;
  @override
  Widget build(BuildContext context) => SizedBox(width: size, height: size, child: CustomPaint(painter: _G()));
}

class _G extends CustomPainter {
  @override
  void paint(Canvas c, Size s) {
    final r = s.width / 2, ctr = Offset(r, r), w = s.width * .2;
    final rect = Rect.fromCircle(center: ctr, radius: r - w / 2);
    Paint p(Color col) => Paint()..color = col..style = PaintingStyle.stroke..strokeWidth = w;
    const pi = 3.14159265;
    c.drawArc(rect, -pi * .25, -pi * .5, false, p(const Color(0xFFEA4335)));
    c.drawArc(rect, -pi * .75, -pi * .55, false, p(const Color(0xFFFBBC05)));
    c.drawArc(rect, pi * .7, -pi * .65, false, p(const Color(0xFF34A853)));
    c.drawArc(rect, pi * .05, pi * .3, false, p(const Color(0xFF4285F4)));
    c.drawLine(Offset(r, r), Offset(s.width - w / 2, r), p(const Color(0xFF4285F4)));
  }
  @override
  bool shouldRepaint(covariant CustomPainter o) => false;
}

/// Big white profile-style header card with a red border (Account, Trips).
class RedCard extends StatelessWidget {
  const RedCard({super.key, required this.child, this.margin = const EdgeInsets.fromLTRB(16, 14, 16, 0), this.padding = const EdgeInsets.all(14)});
  final Widget child; final EdgeInsets margin, padding;
  @override
  Widget build(BuildContext context) => Container(margin: margin, padding: padding, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: C.red, width: 1.5)), child: child);
}

/// Initial-letter avatar.
class Avatar extends StatelessWidget {
  const Avatar(this.name, {super.key, this.size = 48, this.color = C.red});
  final String name; final double size; final Color color;
  @override
  Widget build(BuildContext context) => Container(width: size, height: size, alignment: Alignment.center, decoration: BoxDecoration(color: color, shape: BoxShape.circle), child: Text(name.isEmpty ? 'G' : name.trim()[0].toUpperCase(), style: lato(size: size * .38, weight: FontWeight.w900, color: Colors.white)));
}
