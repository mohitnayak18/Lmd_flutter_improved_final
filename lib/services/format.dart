import 'package:intl/intl.dart';

String iso(DateTime d) => DateFormat('yyyy-MM-dd').format(d);
String todayIso() => iso(DateTime.now());
DateTime parseIso(String s) => DateTime.tryParse(s) ?? DateTime.now();

/// Display currency and rates (1 INR = rate units), loaded from GET /app/currencies. Charges stay in INR.
class Fx {
  static String to = 'INR';
  static Map<String, num> rates = {'INR': 1};
  static void load(dynamic list) {
    if (list is! List) return;
    for (final c in list) {
      final r = c is Map ? toNum(c['rate']) : null;
      if (r != null && r > 0) rates['${c['code']}'] = r;
    }
  }
}

/// ₹2,140 · $25 · €18 (no decimals, like the website). Amounts arrive in INR and are shown in the chosen currency.
String money(num? v, String? currency) {
  if (v == null) return '';
  final from = (currency == null || currency.isEmpty || currency == Fx.to) ? 'INR' : currency;
  var cur = from;
  final a = Fx.rates[from], b = Fx.rates[Fx.to];
  if (from != Fx.to && a != null && b != null) { v = v / a * b; cur = Fx.to; }
  try {
    return NumberFormat.simpleCurrency(name: cur, decimalDigits: 0, locale: cur == 'INR' ? 'en_IN' : 'en').format(v);
  } catch (_) {
    return '$cur ${v.round()}';
  }
}

/// "Tue, 17 Nov"
String fmtDate(String isoDate) => DateFormat('EEE, d MMM').format(parseIso(isoDate));
String fmtShort(String isoDate) => DateFormat('d MMM').format(parseIso(isoDate));

num? toNum(dynamic v) => v is num ? v : num.tryParse('${v ?? ''}');
String str(dynamic v) => v == null ? '' : '$v';
