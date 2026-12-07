import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../app/config.dart';
import '../state/app_state.dart';
import 'demo.dart';

/// Every call goes to YOUR back end. Checkout uses the unified /app/prebook, /pay, /book API.
/// With --dart-define=DEMO=true (default) the built-in demo data answers instead.
class Api {
  Api._();
  static final Api i = Api._();
  late AppState s;
  final http.Client _client = http.Client();
  void attach(AppState state) => s = state;

  Map<String, String> get _auth => {if (s.token != null) 'authorization': 'Bearer ${s.token}'};

  Future<dynamic> get(String path, [Map<String, dynamic> extra = const {}]) async {
    if (Config.demo) return Demo.handle(path.replaceFirst(RegExp(r'^/app'), ''), extra, s);
    final q = {...s.query(), ...extra.map((k, v) => MapEntry(k, '$v'))}..removeWhere((k, v) => v.isEmpty || v == 'null');
    final uri = Uri.parse('${Config.apiBase}$path').replace(queryParameters: q);
    final sw = Stopwatch()..start();
    final r = await _client.get(uri, headers: _auth).timeout(const Duration(seconds: 40));

    if (kDebugMode) {
      debugPrint('━━ GET $uri');
      debugPrint('━━ ${r.statusCode} in ${sw.elapsedMilliseconds}ms');
      // Avoid logging large supplier payloads on the UI isolate.
    }
    return _decode(r);
  }

  /// debugPrint cuts long lines, so print the JSON in 800-character pieces.
  void _printJson(String body) {
    String pretty;
    try {
      pretty = const JsonEncoder.withIndent('  ').convert(jsonDecode(body));
    } catch (_) {
      pretty = body;
    }
    for (var i = 0; i < pretty.length; i += 800) {
      debugPrint(pretty.substring(i, i + 800 > pretty.length ? pretty.length : i + 800));
    }
  }

  /// [timeout] is per call: /book can take up to ~90 s while the back end talks to the supplier,
  /// and Nuitee prebook up to ~120 s upstream. A short cap here shows "timed out" for a booking
  /// that is still going through.
  Future<dynamic> send(String method, String path, [Map<String, dynamic> body = const {}, Duration timeout = const Duration(seconds: 70)]) async {
    if (Config.demo) return Demo.handle(path.replaceFirst(RegExp(r'^/app'), ''), body, s, method: method);
    final req = http.Request(method, Uri.parse('${Config.apiBase}$path'))
      ..headers.addAll({'content-type': 'application/json', ..._auth})
      ..body = jsonEncode({'currency': s.currency, 'lang': s.lang, ...body});

    final sw = Stopwatch()..start();
    if (kDebugMode) debugPrint('━━ $method ${req.url}\n   body: ${req.body}');
    final r = await http.Response.fromStream(await req.send().timeout(timeout));
    if (kDebugMode) {
      debugPrint('━━ ${r.statusCode} in ${sw.elapsedMilliseconds}ms $path');
      _printJson(r.body.replaceAll(RegExp(r'"secretKey"\s*:\s*"[^"]*"'), '"secretKey":"***"'));
    }
    return _decode(r);
  }

  dynamic _decode(http.Response r) {
    dynamic j;
    try { j = r.body.isEmpty ? null : jsonDecode(utf8.decode(r.bodyBytes)); } catch (_) { if (r.statusCode < 400) throw ApiError('Invalid server response', status: r.statusCode); }
    if (r.statusCode >= 400) {
      throw ApiError((j is Map ? (j['error'] ?? j['message']) : null) ?? 'Something went wrong (${r.statusCode})', status: r.statusCode);
    }
    return j;
  }

  // ---- same endpoints as the website (lib/api.js) ----
  Future<dynamic> where() => get('/app/where');
  Future<dynamic> places(String q) => get('/app/places', {'q': q});
  Future<dynamic> nearby([Map<String, dynamic> extra = const {}]) => get('/app/nearby', extra);
  Future<dynamic> stayTypes() => get('/app/stay-types', {});
  Future<dynamic> search([Map<String, dynamic> extra = const {}]) => get('/app/search', extra);
  Future<dynamic> popularCity() => get('/app/popular-city');
  Future<dynamic> getaways() => get('/app/getaways');
  Future<dynamic> destinations() => get('/app/destinations');
  Future<dynamic> near(String need, [Map<String, dynamic> extra = const {}]) => get('/app/near/$need', extra);
  Future<dynamic> hotel(String id) => get('/app/hotels/$id');
  Future<dynamic> rates(String id) => get('/app/hotels/$id/rates');
  Future<dynamic> reviews(String id) => get('/app/hotels/$id/reviews');
  Future<dynamic> currencies() => get('/app/currencies');
  Future<dynamic> languages() => get('/app/languages');
  Future<dynamic> impact() => get('/app/impact');
  Future<dynamic> guestReviews() => get('/app/guest-reviews');
  Future<dynamic> recentBookings() => get('/app/recent-bookings');

  // ---- checkout (payment guide, section 3) ----
  /// Body: {offerId, guest, rooms?}. Returns prebookId, paymentOptions, price, expiresAt (ISO), priceChanged, Nuitee fields.
  Future<dynamic> prebook(Map<String, dynamic> b) => send('POST', '/app/prebook', b, const Duration(seconds: 60));
  /// FX-Port only, when prebook.priceChanged is true.
  Future<dynamic> acceptPrice(String prebookId, num amount) =>
      send('POST', '/app/prebook/accept-price', {'prebookId': prebookId, 'acceptedAmount': amount});
  /// Cashfree only. Idempotent per prebookId.
  Future<dynamic> pay(String prebookId) => send('POST', '/app/pay', {'prebookId': prebookId});
  /// Body is only {prebookId, method}. The back end verifies payment itself. Idempotent per prebookId.
  Future<dynamic> book(String prebookId, String method) =>
      send('POST', '/app/book', {'prebookId': prebookId, 'method': method}, const Duration(seconds: 100));
  Future<dynamic> bookings() => get('/app/bookings');
  Future<dynamic> booking(String id) => get('/app/bookings/$id');
  Future<dynamic> cancel(String id) => send('PUT', '/app/bookings/$id/cancel');
  Future<dynamic> amend(String id, Map<String, dynamic> guest) => send('PUT', '/app/bookings/$id/amend', guest);

  // OTP login lives in the app module (/app/auth/*); password accounts use /auth/customer/* (same as the website).
  Future<dynamic> otpStart(String to) => send('POST', '/app/auth/otp', {'to': to});
  Future<dynamic> otpVerify(String to, String code) => send('POST', '/app/auth/verify', {'to': to, 'code': code});
  Map<String, String> _idBody(String id) => id.contains('@') ? {'email': id.trim()} : {'phone': id.replaceAll(' ', '')};
  Future<dynamic> signIn(String id, String password) => send('POST', '/auth/customer/login', {..._idBody(id), 'password': password});
  Future<dynamic> logout() => send('POST', '/auth/customer/logout');
  Future<dynamic> signUp(Map<String, dynamic> f) => send('POST', '/auth/customer/signup', {...f, 'confirmPassword': f['password']});
  /// Sign-up and forgot-password both answer {data: {userId}}; the code is checked against that userId.
  Future<dynamic> verifyCustomerOtp(String userId, String code) => send('POST', '/auth/customer/verify-otp', {'userId': userId, 'otp': code});
  Future<dynamic> resendCustomerOtp(String userId) => send('POST', '/auth/customer/resend-otp', {'userId': userId});
  Future<dynamic> forgot(String id) => send('POST', '/auth/customer/forgot-password', _idBody(id));
  Future<dynamic> reset(String userId, String password) =>
      send('POST', '/auth/customer/reset-password', {'userId': userId, 'newPassword': password, 'confirmPassword': password});

  Future<dynamic> me() async { final r = await get('/auth/customer/profile'); return r is Map && r['data'] != null ? r['data'] : r; }
  Future<dynamic> updateMe(Map<String, dynamic> b) async { final r = await send('PUT', '/auth/customer/profile', b); return r is Map && r['data'] != null ? r['data'] : r; }

  Future<dynamic> phoneStart(String phone) => send('POST', '/me/phone', {'phone': phone});
  Future<dynamic> phoneVerify(String phone, String code) => send('POST', '/me/phone/verify', {'phone': phone, 'code': code});
  Future<dynamic> changePassword(String current, String newPass) => send('POST', '/auth/customer/change-password', {
    'currentPassword': current,
    'oldPassword': current,
    'current_password': current,
    'old_password': current,
    'password': current,
    'newPassword': newPass,
    'new_password': newPass,
    'confirmPassword': newPass,
    'confirm_password': newPass,
  });

  /// Google sign-in inside the app: sends Google's ID token; the back end verifies it with Google and answers {token, user|data}.
  Future<dynamic> google(String idToken) => send('POST', '/auth/customer/google-app', {'idToken': idToken});

  // ---- travel together (community), moments, ideas ----
  /// {items:[trip]} · query: kind, mine=1, offset. Trip: {id, title, kind, dest, km, a, b, seats, members:[name], org, meet, about, photo, circle, q:[{n,t}]}
  Future<dynamic> trips([Map<String, dynamic> extra = const {}]) => get('/app/community/trips', extra);
  Future<dynamic> trip(String id) => get('/app/community/trips/$id');
  /// Body: {title, kind, dest, a, b, seats, meet, about, circle?} → trip (with shareUrl).
  Future<dynamic> createTrip(Map<String, dynamic> t) => send('POST', '/app/community/trips', t);
  Future<dynamic> joinTrip(String id) => send('POST', '/app/community/trips/$id/join');
  Future<dynamic> leaveTrip(String id) => send('POST', '/app/community/trips/$id/leave');
  Future<dynamic> tripMessage(String id, String text) => send('POST', '/app/community/trips/$id/messages', {'text': text});
  Future<dynamic> reportTrip(String id, String reason) => send('POST', '/app/community/trips/$id/report', {'reason': reason});
  /// Moments (travel memories) of the signed-in guest: [{id, title, text, place, date}]
  Future<dynamic> moments() => get('/app/moments');
  Future<dynamic> addMoment(Map<String, dynamic> m) => send('POST', '/app/moments', m);
  Future<dynamic> deleteMoment(String id) => send('DELETE', '/app/moments/$id');
  /// Travel ideas (weekend nearby, long weekend, couple, solo, family, spiritual): {title, dates:{checkin,checkout}, items:[{name, lat, lng, distanceKm, photo}]}
  Future<dynamic> ideas(String kind) => get('/app/ideas/$kind');

  Future<dynamic> partnerLead(Map<String, dynamic> lead) => send('POST', '/app/partners/leads', lead);
  Future<dynamic> contact(Map<String, dynamic> msg) => send('POST', '/app/contact', msg);
  /// AI assistant: {messages:[{role,content}], context} → {reply, blocks, state}
  Future<dynamic> triplanner(List<Map<String, dynamic>> messages) {
    if (Config.demo) return Demo.triplanner(messages, s);
    return send('POST', '/app/triplanner', {'messages': messages, 'context': s.context()});
  }
}

class ApiError implements Exception {
  ApiError(this.message, {this.status = 0});
  final String message;
  /// HTTP status (400, 402, 404, 409, 5xx). 0 when the call never got a response.
  final int status;
  @override
  String toString() => message;
}

final api = Api.i;