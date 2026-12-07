import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../app/config.dart';
import '../app/responsive.dart';
import '../app/theme.dart';
import '../data/api.dart';
import '../widgets/ending.dart';
import '../widgets/hotel_cards.dart';
import '../widgets/ui.dart';

/// Mission, About, Partner with us, Help, Contact, Booking guide, Policies, Getaways / Destinations lists.

Widget _page(BuildContext context, String title, List<Widget> children, {bool ending = true, double max = 960}) => Scaffold(
  appBar: topBar(context, title),
  body: ListView(children: [MaxWidth(max: max, child: Padding(padding: EdgeInsets.all(R.pad(context)), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children))), if (ending) const MaxWidth(child: Ending())]),
);

Widget _tiles(BuildContext context, List<(IconData, String, String)> items, {Color c = C.berryStrong, Color bg = C.tint}) => LayoutBuilder(builder: (_, box) {
  final n = R.cols(context, phone: 2, tablet: 3, desktop: 3);
  final w = (box.maxWidth - 10 * (n - 1)) / n;
  return Wrap(spacing: 10, runSpacing: 10, children: [for (final (i, t, d) in items) SizedBox(width: w, child: CardBox(padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Container(width: 36, height: 36, decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(11)), child: Icon(i, size: 19, color: c)), const SizedBox(height: 8),
    Text(t, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)), const SizedBox(height: 2), Text(d, style: metaStyle(12.5)),
  ])))]);
});

class MissionScreen extends StatelessWidget {
  const MissionScreen({super.key});
  static const vision = [('2027', 'Every major city', 'True last minute stays live in every major city on every continent.'), ('2028', 'Partners on the mission', 'Every partner hotel tracks the nights it brings to life with LMD.'), ('2029', 'Climate on every booking', 'Each stay shows its carbon impact, right on the confirmation.'), ('2030', 'The way the world books tonight', 'LMD becomes the first place travellers open when plans change.'), ('2031', 'Sustainable hospitality, at global scale', 'A world where every night of hospitality finds its purpose.')];
  @override
  Widget build(BuildContext context) => _page(context, 'Our mission', [
    Container(padding: const EdgeInsets.all(20), decoration: BoxDecoration(gradient: G.mint, borderRadius: BorderRadius.circular(24), border: Border.all(color: C.mintLine)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Headline(const [('Transforming ', false), ('hospitality', true), (' by connecting ', false), ('last minute', true), (' stays.', false)], size: R.wide(context) ? 34 : 27, serifColor: C.green),
      const SizedBox(height: 12), Text('Every night, hotels hold availability that travellers nearby are searching for. Last Minutes Deal connects the two, in real time, on one specialised platform.', style: metaStyle(15)),
    ])),
    const SizedBox(height: 24), Text('How we connect travellers with nearby true stays', style: h2()), const SizedBox(height: 10),
    for (final (i, t, d) in [(Icons.apartment, 'Hotels share tonight’s rooms', 'Hotels, resorts and homestays put their last minute availability live on LMD.'), (Icons.my_location, 'We match nearby travellers', 'Our platform reads where you are and what you need, then shows true live deals around you first.'), (Icons.bed_outlined, 'The room becomes a stay', 'You book in seconds. Tonight’s availability becomes a real stay.')])
      ListTile(contentPadding: EdgeInsets.zero, leading: CircleAvatar(backgroundColor: C.mint, child: Icon(i, color: C.green)), title: Text(t, style: const TextStyle(fontWeight: FontWeight.w800)), subtitle: Text(d)),
    const SizedBox(height: 18), Text('Climate impact', style: h2()), const SizedBox(height: 10),
    _tiles(context, const [(Icons.eco_outlined, 'CO₂', 'Carbon impact, lowered'), (Icons.bolt, 'Energy', 'Already running, put to use'), (Icons.apartment, '0', 'New buildings needed')], c: C.green, bg: C.mint),
    const SizedBox(height: 22),
    Container(padding: const EdgeInsets.fromLTRB(18, 20, 18, 8), decoration: BoxDecoration(gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [C.tint, Color(0xFFFFF7FA), Colors.white]), borderRadius: BorderRadius.circular(24), border: Border.all(color: C.line)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Our 5-year vision', style: h2(22)), const SizedBox(height: 14),
      for (final (i, (y, t, d)) in vision.indexed) IntrinsicHeight(child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Column(children: [Container(width: 14, height: 14, margin: const EdgeInsets.only(top: 3), decoration: BoxDecoration(color: i == vision.length - 1 ? C.berry : Colors.white, shape: BoxShape.circle, border: Border.all(color: C.berry, width: 3))), if (i < vision.length - 1) Expanded(child: Container(width: 2, color: C.line))]),
        const SizedBox(width: 12),
        Expanded(child: Padding(padding: const EdgeInsets.only(bottom: 16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(y, style: const TextStyle(color: C.berryStrong, fontWeight: FontWeight.w900)), Text(t, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)), Text(d, style: metaStyle(13.5))]))),
      ])),
    ])),
  ]);
}

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});
  @override
  Widget build(BuildContext context) => _page(context, 'About us', [
    Headline(const [('The platform built for ', false), ('true last minute', true), (' stays.', false)], size: R.wide(context) ? 34 : 27, serifColor: C.berry),
    const SizedBox(height: 12), Text('Last Minutes Deal connects travellers with nearby last minute stays the moment they need them, and turns tonight’s availability into nights well spent. Hotels, villas, resorts and homestays, live worldwide, by ${Config.company}.', style: metaStyle(15)),
    const SizedBox(height: 18),
    _tiles(context, const [(Icons.bolt, 'Real-time rooms', 'Live availability and prices'), (Icons.verified_user_outlined, 'Verified partners', 'Every stay checked'), (Icons.my_location, 'Nearby first', 'Deals around you, wherever you are'), (Icons.sell_outlined, 'True last minute prices', 'What you see is what you pay'), (Icons.eco_outlined, 'Sustainable stays', 'Every night finds purpose'), (Icons.support_agent, '24x7 support', 'Real people, any time')]),
  ]);
}

class PartnerScreen extends StatefulWidget {
  const PartnerScreen({super.key});
  @override
  State<PartnerScreen> createState() => _PartnerScreenState();
}

class _PartnerScreenState extends State<PartnerScreen> {
  final f = {for (final k in ['property', 'city', 'rooms', 'name', 'phone', 'email']) k: TextEditingController()};
  String type = 'Hotel'; bool busy = false, ok = false; String? err;
  Future<void> submit() async {
    if (f['property']!.text.isEmpty || f['city']!.text.isEmpty || f['name']!.text.isEmpty || !RegExp(r'^\+?[0-9 ]{8,15}$').hasMatch(f['phone']!.text.trim())) { setState(() => err = 'Fill in property, city, your name and a valid mobile number'); return; }
    setState(() { err = null; busy = true; });
    try { await api.partnerLead({for (final e in f.entries) e.key: e.value.text.trim(), 'type': type}); setState(() => ok = true); } catch (e) { setState(() => err = '$e'); }
    setState(() => busy = false);
  }
  @override
  Widget build(BuildContext context) => Scaffold(body: ListView(children: [
    Container(decoration: const BoxDecoration(gradient: G.sand), padding: EdgeInsets.fromLTRB(R.pad(context), MediaQuery.paddingOf(context).top + 8, R.pad(context), 26), child: MaxWidth(max: 960, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      RoundIcon(Icons.arrow_back_rounded, onTap: () => context.canPop() ? context.pop() : context.go('/')), const SizedBox(height: 16),
      Headline(const [('Partner', true), (' with us,\nlist your ', false), ('property', true), ('.', false)], size: R.wide(context) ? 38 : 29, serifColor: C.amber),
      const SizedBox(height: 8), Text('Connect travellers nearby with your last minute availability, anywhere in the world.', style: metaStyle(14.5)),
    ]))),
    MaxWidth(max: 960, child: Padding(padding: EdgeInsets.all(R.pad(context)), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _tiles(context, const [(Icons.bolt, 'Guests who book today', 'Reach travellers looking for a stay right now.'), (Icons.sell_outlined, 'You control the price', 'Set your last minute rate and when it starts.'), (Icons.payments_outlined, 'No listing fee', 'Pay a commission only when you get a booking.'), (Icons.sync, 'Works with your tools', 'Connect your channel manager or update by hand.'), (Icons.calendar_month_outlined, 'Paid every week', 'Clear statements and weekly payouts.'), (Icons.support_agent, 'A real partner manager', 'One person to call, any time.')], c: C.amber, bg: C.sand),
      const SizedBox(height: 18),
      CardBox(child: ok ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text('Thank you!', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17)), Text('Our partner team will call you within 24 hours.', style: metaStyle(14))]) : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('List your property', style: h2(18)),
        Field('Property name', controller: f['property']!), Field('City', controller: f['city']!),
        Padding(padding: const EdgeInsets.only(top: 12), child: DropdownButtonFormField<String>(value: type, decoration: const InputDecoration(labelText: 'Property type'), items: [for (final t in ['Hotel', 'Resort', 'Villa', 'Homestay', 'Camp', 'Apartment']) DropdownMenuItem(value: t, child: Text(t))], onChanged: (v) => setState(() => type = v ?? 'Hotel'))),
        Field('Number of rooms', controller: f['rooms']!, keyboard: TextInputType.number), Field('Your name', controller: f['name']!, autofill: const [AutofillHints.name]),
        Field('Mobile number', controller: f['phone']!, keyboard: TextInputType.phone, autofill: const [AutofillHints.telephoneNumber]), Field('Email', controller: f['email']!, keyboard: TextInputType.emailAddress, autofill: const [AutofillHints.email]),
        if (err != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(err!, style: const TextStyle(color: C.berryStrong, fontSize: 13))),
        const SizedBox(height: 16), Btn(busy ? 'Sending…' : 'Partner with us', amber: true, busy: busy, onTap: submit),
      ])),
    ]))),
    const MaxWidth(child: Ending()),
  ]));
}

class HelpScreen extends StatefulWidget {
  const HelpScreen({super.key});
  @override
  State<HelpScreen> createState() => _HelpScreenState();
}

class _HelpScreenState extends State<HelpScreen> {
  String q = '';
  static const faq = [('How does Last Minutes Deal find stays near me?', 'Allow location and we show live last minute deals around you first, within 20 km, closest at the top. You can also search any city, area or hotel worldwide.'), ('What is a true last minute deal?', 'A real room available tonight or in the next few days, at a live price from the hotel’s current availability.'), ('Is the price I see the price I pay?', 'Yes. The price shown is the full price for your stay in your currency, with nothing added at payment.'), ('Which currency will I see?', 'Your local currency, automatically. Change it any time from the currency button at the top.'), ('How long is my price held?', 'When you continue to payment we lock the room and price for a few minutes. The timer is on the checkout page.'), ('How do I know my booking is confirmed?', 'You see the confirmation page right after payment and the booking appears in Trips. Details also come to your email and phone.'), ('What does check-in guaranteed mean?', 'If the hotel can’t give you the room you booked, we move you to a similar stay nearby or refund you in full.'), ('Can I cancel my booking?', 'Yes, from Trips. Rates marked Free cancellation can be cancelled at no cost until the time shown.'), ('How do I track my refund?', 'Open the booking in Trips. Every step of the refund is shown there.'), ('Can I change the guest name?', 'Yes. Open the booking in Trips and tap Manage.'), ('What ID do I need at check-in?', 'A valid government photo ID. Some hotels have extra rules, shown under House rules on the hotel page.'), ('Can I pay at the hotel?', 'Some rates allow it. Look for Pay at hotel on the room.'), ('Is my payment secure?', 'Yes. Payment runs through a secure, certified payment form. We never see or store your card number.'), ('I own a hotel. How do I list my rooms?', 'Tap Partner with us, share your details and start getting nearby last minute customers.')];
  @override
  Widget build(BuildContext context) {
    final list = faq.where((x) => q.isEmpty || '${x.$1} ${x.$2}'.toLowerCase().contains(q)).toList();
    return Scaffold(body: ListView(children: [
      Glossy(radius: 28, padding: EdgeInsets.fromLTRB(R.pad(context), MediaQuery.paddingOf(context).top + 8, R.pad(context), 24), child: MaxWidth(max: 860, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        RoundIcon(Icons.arrow_back_rounded, onTap: () => context.canPop() ? context.pop() : context.go('/')), const SizedBox(height: 14),
        Headline(const [('How can we ', false), ('help', true), ('?', false)], size: 28, serifColor: C.berry), const SizedBox(height: 12),
        TextField(onChanged: (v) => setState(() => q = v.toLowerCase()), decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Search help', fillColor: Colors.white)),
      ]))),
      MaxWidth(max: 860, child: Padding(padding: EdgeInsets.all(R.pad(context)), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('Frequently asked questions', style: h2()),
        for (final (i, (a, b)) in list.indexed) ExpansionTile(initiallyExpanded: i == 0 && q.isEmpty, tilePadding: EdgeInsets.zero, title: Text(a, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5)), children: [Align(alignment: Alignment.centerLeft, child: Padding(padding: const EdgeInsets.only(bottom: 12), child: Text(b, style: metaStyle(14))))]),
        const SizedBox(height: 14),
        Btn('Contact us', ghost: true, icon: Icons.support_agent, onTap: () => context.push('/contact')),
      ]))),
      const MaxWidth(child: Ending()),
    ]));
  }
}

class ContactScreen extends StatefulWidget {
  const ContactScreen({super.key});
  @override
  State<ContactScreen> createState() => _ContactScreenState();
}

class _ContactScreenState extends State<ContactScreen> {
  final name = TextEditingController(), email = TextEditingController(), bookingId = TextEditingController(), msg = TextEditingController();
  bool ok = false, busy = false; String? err;
  Future<void> send() async {
    if (name.text.trim().isEmpty || !RegExp(r'^\S+@\S+\.\S+$').hasMatch(email.text.trim()) || msg.text.trim().length < 5) { setState(() => err = 'Add your name, a valid email and a message'); return; }
    setState(() { err = null; busy = true; });
    try { await api.contact({'name': name.text.trim(), 'email': email.text.trim(), 'bookingId': bookingId.text.trim(), 'message': msg.text.trim()}); setState(() => ok = true); } catch (e) { setState(() => err = '$e'); }
    setState(() => busy = false);
  }
  @override
  Widget build(BuildContext context) => _page(context, 'Contact us', max: 760, [
    Glossy(radius: 18, padding: const EdgeInsets.all(18), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const Text('Real people, 24x7', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17)), const SizedBox(height: 12),
      Row(children: [Expanded(child: Btn('Call us', small: true, icon: Icons.call, onTap: () => launchUrl(Uri.parse('tel:${Config.supportPhone.replaceAll(' ', '')}')))), const SizedBox(width: 8), Expanded(child: Btn('Email us', small: true, ghost: true, icon: Icons.mail_outline, onTap: () => launchUrl(Uri.parse('mailto:${Config.supportEmail}'))))]),
      const SizedBox(height: 8), Text('${Config.supportPhone} · ${Config.supportEmail}', style: metaStyle()),
    ])),
    const SizedBox(height: 14),
    CardBox(child: ok ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text('Message sent.', style: TextStyle(fontWeight: FontWeight.w800)), Text('We reply within an hour.', style: metaStyle(14))]) : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text('Send a message', style: h2(18)),
      Field('Your name', controller: name), Field('Email', controller: email, keyboard: TextInputType.emailAddress), Field('Booking ID (optional)', controller: bookingId), Field('Message', controller: msg, lines: 4),
      if (err != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(err!, style: const TextStyle(color: C.berryStrong, fontSize: 13))),
      const SizedBox(height: 14), Btn('Send', busy: busy, onTap: send),
    ])),
  ]);
}

class GuideScreen extends StatelessWidget {
  const GuideScreen({super.key});
  @override
  Widget build(BuildContext context) => _page(context, 'Booking guide', max: 760, [
    for (final (i, (t, d)) in const [('Search or tap Nearby', 'Type a city, area or hotel, or tap Nearby to see live deals around you.'), ('Pick your dates and guests', 'Tonight is selected by default. Change dates, rooms, adults and children any time.'), ('Choose a room and option', 'Compare room types and options like Room only, Breakfast or Free cancellation.'), ('Pay securely', 'Your price is locked for a few minutes while you pay on a certified payment form.'), ('Booking confirmed', 'Confirmed instantly. Details in Trips, on email and on your phone.'), ('Check in', 'Show your booking ID and a government photo ID at the front desk.')].indexed)
      ListTile(contentPadding: const EdgeInsets.symmetric(vertical: 4), leading: CircleAvatar(backgroundColor: C.tint, child: Text('${i + 1}', style: const TextStyle(color: C.berryStrong, fontWeight: FontWeight.w800))), title: Text(t, style: const TextStyle(fontWeight: FontWeight.w800)), subtitle: Text(d)),
    const SizedBox(height: 12), Btn('Find a stay now', onTap: () => context.go('/search')),
  ]);
}

class PolicyScreen extends StatelessWidget {
  const PolicyScreen({super.key, required this.slug});
  final String slug;
  static final policies = {
    'terms': ('Terms of use', [('Who we are', 'Last Minutes Deal is operated by ${Config.company}. We connect travellers with hotels and other stays. The hotel provides the stay.'), ('Bookings', 'A booking is confirmed when you see the confirmation page and receive a booking ID. Prices are shown in your chosen currency and are final at payment.'), ('Your responsibilities', 'Give accurate guest details, carry a valid photo ID and follow the hotel’s house rules.'), ('Changes and cancellations', 'Each rate shows its cancellation rule before you pay. Free cancellation applies until the time shown.'), ('Contact', '${Config.supportEmail} · ${Config.supportPhone}')]),
    'privacy': ('Privacy policy', [('What we collect', 'Your name, contact details, booking details and, with your permission, your approximate location to show nearby stays.'), ('How we use it', 'To show nearby deals, complete bookings, send confirmations and give support. We never sell your data.'), ('Payments', 'Card details are handled by a certified payment provider. We never see or store your card number.'), ('Your choices', 'You can turn off location in your phone settings, update your details, or ask us to delete your account at any time.')]),
    'cancellation': ('Cancellation and refunds', [('Free cancellation', 'Rates marked Free cancellation can be cancelled at no cost until the time shown on your booking.'), ('After the free window or no-show', 'The hotel’s cancellation fee applies as shown before you paid.'), ('Refund timing', 'Approved refunds usually reach your account in 5 to 10 business days. Track every step in Trips.'), ('Check-in guaranteed', 'If the hotel can’t honour your booking, we move you to a similar stay nearby or refund you in full.')]),
  };
  @override
  Widget build(BuildContext context) {
    final (title, items) = policies[slug] ?? policies['terms']!;
    return _page(context, title, max: 760, ending: false, [
      Wrap(spacing: 8, runSpacing: 8, children: [for (final e in policies.entries) Pill(e.value.$1, on: e.key == slug, onTap: () => context.go('/policy/${e.key}'))]),
      const SizedBox(height: 10),
      for (final (h, b) in items) Container(padding: const EdgeInsets.symmetric(vertical: 14), decoration: const BoxDecoration(border: Border(top: BorderSide(color: C.border))), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(h, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)), const SizedBox(height: 6), Text(b, style: metaStyle(14))])),
    ]);
  }
}

class CityListScreen extends StatelessWidget {
  const CityListScreen({super.key, required this.kind});
  final String kind;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: topBar(context, kind == 'getaways' ? 'Weekend getaways' : 'Popular destinations'),
    body: FutureBuilder(future: kind == 'getaways' ? api.getaways() : api.destinations(), builder: (c, snap) {
      if (!snap.hasData) return const Center(child: CircularProgressIndicator());
      final l = (snap.data as List?) ?? [];
      if (l.isEmpty) return const Empty('Nothing here yet', body: 'Allow location to see places around you.');
      final cols = R.cols(c, phone: 2, tablet: 3, desktop: 5);
      return MaxWidth(child: GridView.count(padding: EdgeInsets.all(R.pad(c)), crossAxisCount: cols, crossAxisSpacing: 12, mainAxisSpacing: 12, childAspectRatio: .85, children: [for (final city in l) CityCard(city as Map, width: null, height: double.infinity)]));
    }),
  );
}
