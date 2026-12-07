import 'package:geolocator/geolocator.dart';
import '../data/api.dart';
import '../state/app_state.dart';

/// Where is the guest? 1) GPS (asks permission)  2) if refused, the back end guesses from the IP (GET /api/where).
/// Then GET /api/where turns the point into area, city, country (OpenStreetMap on the back end).
class Location {
  static Future<void> locate(AppState s, {bool askGps = true}) async {
    if (askGps) {
      try {
        var perm = await Geolocator.checkPermission();
        if (perm == LocationPermission.denied) perm = await Geolocator.requestPermission();
        if (perm == LocationPermission.always || perm == LocationPermission.whileInUse) {
          final p = await Geolocator.getCurrentPosition(locationSettings: const LocationSettings(accuracy: LocationAccuracy.medium, timeLimit: Duration(seconds: 10)));
          s.update((x) => x.point = {'lat': p.latitude, 'lng': p.longitude});
        }
      } catch (_) {}
    }
    try {
      final w = await api.where() as Map<String, dynamic>;
      s.update((x) {
        x.where = w;
        if (x.point == null && w['lat'] != null) x.point = {'lat': w['lat'], 'lng': w['lng']};
      });
    } catch (_) {}
    s.update((x) => x.locTried = true);
  }
}
