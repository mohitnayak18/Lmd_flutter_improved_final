import 'dart:convert';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/format.dart';

/// Everything the app remembers on the device: location, dates, rooms and guests, currency, language, wishlist, login,
/// and the booking in progress. Same fields as the website store, so the back end sees the same parameters.
class AppState extends ChangeNotifier {
  static const _key = 'lmd.state.v1';
  static const _regionCur = {'IN': 'INR', 'US': 'USD', 'GB': 'GBP', 'AE': 'AED', 'SG': 'SGD', 'AU': 'AUD', 'CA': 'CAD', 'JP': 'JPY', 'TH': 'THB', 'ID': 'IDR', 'MY': 'MYR', 'DE': 'EUR', 'FR': 'EUR', 'ES': 'EUR', 'IT': 'EUR', 'NL': 'EUR'};

  Map<String, dynamic>? point;            // {lat, lng}
  Map<String, dynamic>? where;            // {area, city, country, countryCode}
  late String checkin, checkout;
  List<Map<String, dynamic>> rooms = [{'adults': 2, 'children': <int>[]}];
  bool pet = false;
  String currency = 'INR';
  String lang = 'en';
  Set<String> favs = {};
  String? token;
  Map<String, dynamic>? user;
  Map<String, dynamic>? pending;          // booking in progress: hotel, room, rate, guest, prebook
  Map<String, dynamic>? last;             // last search {place, lat, lng} for "Continue your search"
  bool ready = false;
  bool locTried = false;                  // true once GPS / IP lookup has finished (not saved)

  AppState() { _defaults(); }

  void _defaults() {
    final now = DateTime.now();
    checkin = iso(now);
    checkout = iso(now.add(const Duration(days: 1)));
    final loc = ui.PlatformDispatcher.instance.locale;
    currency = _regionCur[(loc.countryCode ?? '').toUpperCase()] ?? 'INR';
    lang = loc.languageCode;
  }

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString(_key);
    if (raw != null) {
      try {
        final j = jsonDecode(raw) as Map<String, dynamic>;
        point = (j['point'] as Map?)?.cast<String, dynamic>();
        where = (j['where'] as Map?)?.cast<String, dynamic>();
        if ((j['checkin'] ?? '').compareTo(todayIso()) >= 0) { checkin = j['checkin']; checkout = j['checkout']; }
        rooms = ((j['rooms'] as List?) ?? rooms).map<Map<String, dynamic>>((r) => {'adults': r['adults'] ?? 2, 'children': List<int>.from(r['children'] ?? [])}).toList();
        pet = j['pet'] ?? false;
        currency = j['currency'] ?? currency;
        lang = j['lang'] ?? lang;
        favs = Set<String>.from(j['favs'] ?? []);
        token = j['token'];
        user = (j['user'] as Map?)?.cast<String, dynamic>();
        pending = (j['pending'] as Map?)?.cast<String, dynamic>();
        last = (j['last'] as Map?)?.cast<String, dynamic>();
      } catch (_) {}
    }
    Fx.to = currency;
    ready = true;
    notifyListeners();
  }

  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    await p.setString(_key, jsonEncode({'point': point, 'where': where, 'checkin': checkin, 'checkout': checkout, 'rooms': rooms, 'pet': pet, 'currency': currency, 'lang': lang, 'favs': favs.toList(), 'token': token, 'user': user, 'pending': pending, 'last': last}));
  }

  /// Change anything, then save and redraw: state.update((s) => s.currency = 'USD');
  void update(void Function(AppState s) fn) { fn(this); Fx.to = currency; _save(); notifyListeners(); }

  int get nights => parseIso(checkout).difference(parseIso(checkin)).inDays.clamp(1, 365);
  int get adults => rooms.fold(0, (n, r) => n + (r['adults'] as int));
  int get children => rooms.fold(0, (n, r) => n + (r['children'] as List).length);
  String get guestsLabel => '${rooms.length} room${rooms.length > 1 ? 's' : ''} · $adults adult${adults > 1 ? 's' : ''}${children > 0 ? ' · $children child${children > 1 ? 'ren' : ''}' : ''}';
  bool toggleFav(String id) { final on = !favs.contains(id); update((s) => on ? s.favs.add(id) : s.favs.remove(id)); return on; }

  /// Parameters sent with every API call (same as the website).
  Map<String, String> query() => {
    'currency': currency, 'lang': lang, 'checkin': checkin, 'checkout': checkout,
    'occupancies': jsonEncode(rooms.map((r) => {'adults': r['adults'], 'children': r['children']}).toList()),
    if (point != null) 'lat': '${point!['lat']}',
    if (point != null) 'lng': '${point!['lng']}',
  };
  /// Context sent to Triplanner.
  Map<String, dynamic> context() => {'point': point, 'where': where, 'dates': {'checkin': checkin, 'checkout': checkout}, 'rooms': rooms, 'currency': currency, 'lang': lang, 'token': token};
}
