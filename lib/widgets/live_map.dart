import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import '../app/theme.dart';
import '../services/format.dart';

/// OpenStreetMap map with price pins (no Google key needed). Tap a pin to open the hotel.
/// For heavy traffic use a tile provider with an API key (MapTiler, Stadia, Mapbox) instead of tile.openstreetmap.org.
class LiveMap extends StatelessWidget {
  const LiveMap({super.key, this.hotels = const [], this.centre, this.zoom = 13, this.single = false});
  final List hotels; final Map? centre; final double zoom; final bool single;
  @override
  Widget build(BuildContext context) {
    final c = centre ?? (hotels.isNotEmpty ? hotels.first : {'lat': 18.5204, 'lng': 73.8567});
    return FlutterMap(
      options: MapOptions(initialCenter: LatLng((c['lat'] as num).toDouble(), (c['lng'] as num).toDouble()), initialZoom: zoom),
      children: [
        TileLayer(urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png', userAgentPackageName: 'com.lastminutesdeal.app'),
        MarkerLayer(markers: [
          if (centre != null && !single) Marker(point: LatLng((centre!['lat'] as num).toDouble(), (centre!['lng'] as num).toDouble()), width: 22, height: 22, child: Container(decoration: BoxDecoration(color: C.blue, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 3)))),
          for (final h in hotels.where((h) => h['lat'] != null)) Marker(
            point: LatLng((h['lat'] as num).toDouble(), (h['lng'] as num).toDouble()), width: single ? 44 : 92, height: 34,
            child: GestureDetector(onTap: single ? null : () => context.push('/hotel/${h['hotelId']}'), child: Container(
              alignment: Alignment.center, decoration: BoxDecoration(gradient: G.button, borderRadius: BorderRadius.circular(99), border: Border.all(color: Colors.white, width: 2)),
              child: single ? const Icon(Icons.hotel, color: Colors.white, size: 18) : Text(money(toNum(h['price']), h['currency']), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12)),
            )),
          ),
        ]),
        const RichAttributionWidget(attributions: [TextSourceAttribution('OpenStreetMap contributors')]),
      ],
    );
  }
}
