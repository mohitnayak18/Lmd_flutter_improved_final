import 'package:flutter_test/flutter_test.dart';
import 'package:lmd_app/services/format.dart';
import 'package:lmd_app/state/app_state.dart';

void main() {
  test('money format', () {
    expect(money(2140, 'INR').contains('2,140'), true);
    expect(money(25, 'USD'), r'$25');
  });
  test('nights and guests label', () {
    final s = AppState();
    s.checkin = '2026-11-17'; s.checkout = '2026-11-19';
    expect(s.nights, 2);
    expect(s.guestsLabel, '1 room · 2 adults');
  });
}
