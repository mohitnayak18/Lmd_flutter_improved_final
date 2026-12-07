import 'package:flutter/material.dart';
import '../app/config.dart';
import '../app/responsive.dart';
import '../app/theme.dart';

/// Ending of the main screens: big "True last minute deals." with the tagline (no website footer links in the app).
class Ending extends StatelessWidget {
  const Ending({super.key});
  @override
  Widget build(BuildContext context) {
    final p = R.pad(context);
    final size = (MediaQuery.sizeOf(context).width * .15).clamp(52.0, 104.0);
    final st = lato(size: size, weight: FontWeight.w900, height: .92, spacing: -.035 * size);
    return Container(
      margin: const EdgeInsets.only(top: 44), padding: EdgeInsets.fromLTRB(p, 32, p, 130),
      decoration: const BoxDecoration(border: Border(top: BorderSide(color: C.border))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text.rich(TextSpan(children: [TextSpan(text: 'True\n', style: st), TextSpan(text: 'last minute\n', style: st.copyWith(color: C.red)), TextSpan(text: 'deals.', style: st)])),
        const SizedBox(height: 14),
        Text('Your nearby last minute stays, true deals together.', style: lato(size: 16, color: C.meta)),
        Container(margin: const EdgeInsets.only(top: 24), padding: const EdgeInsets.only(top: 16), decoration: const BoxDecoration(border: Border(top: BorderSide(color: C.border))),
          child: Text('© ${DateTime.now().year} ${Config.brand} · ${Config.company}', style: metaStyle(13))),
      ]),
    );
  }
}
