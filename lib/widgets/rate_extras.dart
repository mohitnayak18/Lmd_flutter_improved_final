import 'package:flutter/material.dart';
import '../app/theme.dart';
import '../services/format.dart';

/// Extra rate lines from Nuitée / FX-Port / RateHawk (GET /app/hotels/:id/rates):
/// fees paid at the hotel (not in the price), rooms left, who fits, pay at hotel.
List<Widget> rateExtras(Map x) {
  final out = <Widget>[];
  final fees = ((x['atHotelFees'] as List?) ?? const []).whereType<Map>().toList();
  if (fees.isNotEmpty) {
    out.add(Text('Pay at hotel: ${fees.map((f) => '${f['name']} ${money(toNum(f['amount']), f['currency'])}').join(', ')}', style: lato(size: 12, color: C.amber)));
  }
  final left = toNum(x['roomsLeft']);
  if (left != null && left > 0 && left <= 5) out.add(Text('Only ${left.toInt()} left', style: lato(size: 12, weight: FontWeight.w800, color: C.red)));
  final occ = x['occupancy'] as Map?;
  if (occ != null && occ['adults'] != null) out.add(Text('Fits ${occ['adults']} adult${occ['adults'] == 1 ? '' : 's'}${(toNum(occ['children']) ?? 0) > 0 ? ' + ${occ['children']} child' : ''}', style: metaStyle(12)));
  return out;
}
