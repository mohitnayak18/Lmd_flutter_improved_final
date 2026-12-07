import 'dart:math' as math;
import '../services/format.dart';
import '../state/app_state.dart';

/// Demo back end: same response shapes as the real API, generated on the device.
/// Lets the whole app be tried with DEMO=true. Delete this file (and its uses in api.dart) when the back end is live.
class Demo {
  static const _names = ['Hotel Horizon', 'Moon Wake Resort', 'The Station Inn', 'Green Leaf Homestay', 'Skyline Suites', 'Riverside Villa', 'Urban Nest', 'Palm Court', 'Lake View Retreat', 'City Lights Hotel', 'Garden Stay', 'Harbour House'];
  static const _types = ['Hotel', 'Villa', 'Resort', 'Homestay'];
  static const _areas = ['Station Road', 'Old Town', 'Riverside', 'Central', 'Hill View'];
  static const _tags = [['Free cancellation', 'Couple friendly'], ['Pay at hotel', 'Breakfast included'], ['Free cancellation', 'Late check-in'], ['Pet friendly', 'Pay at hotel'], ['Breakfast included', 'Free cancellation']];
  static const _cls = [['free', 'couple'], ['pah', 'bf'], ['free', 'late'], ['pet', 'pah'], ['bf', 'free']];
  static const _cities = [['Mumbai', 19.076, 72.8777, 'India'], ['Lonavala', 18.75, 73.4, 'India'], ['Mahabaleshwar', 17.92, 73.66, 'India'], ['Goa', 15.49, 73.82, 'India'], ['Nashik', 19.99, 73.79, 'India'], ['Dubai', 25.2, 55.27, 'UAE'], ['Bangkok', 13.75, 100.5, 'Thailand'], ['Singapore', 1.35, 103.82, 'Singapore'], ['London', 51.5, -0.12, 'UK'], ['Bali', -8.4, 115.19, 'Indonesia']];
  static final List<Map<String, dynamic>> _bookings = [];
  static const _pics = ['hotel', 'istanbul', 'newyork', 'matheran', 'mahabaleshwar', 'alibaug'];
  static final List<Map<String, dynamic>> _moments = [];
  static String _d(int days) => iso(DateTime.now().add(Duration(days: days)));
  static final List<Map<String, dynamic>> _trips = [
    {'id': 't5', 'title': 'Solo to Gokarna, open to meet people', 'kind': 'solo', 'dest': 'Gokarna', 'km': 560, 'a': _d(9), 'b': _d(12), 'seats': 3, 'members': ['Neha'], 'org': 'Neha', 'meet': 'Gokarna beach cafe', 'about': 'Going solo for beach treks (Om, Kudle, Half Moon). Happy to share a cab and dinners. Stays booked on LMD.', 'photo': 'asset:places/alibaug.jpg', 'q': []},
    {'id': 't6', 'title': 'Need one buddy for Hampi', 'kind': 'buddy', 'dest': 'Hampi', 'km': 520, 'a': _d(6), 'b': _d(8), 'seats': 2, 'members': ['Arjun'], 'org': 'Arjun', 'meet': 'Pune station', 'about': 'Overnight train, cycle around the ruins, sunset at Matanga hill. Split the room and cab.', 'photo': 'asset:places/matheran.jpg', 'q': []},
    {'id': 't7', 'title': 'Sunday ride to Tamhini Ghat', 'kind': 'riders', 'dest': 'Tamhini Ghat', 'km': 48, 'a': _d(7), 'b': _d(7), 'seats': 15, 'members': ['Vikram', 'Sahil', 'Zoya', 'Om', 'Rhea', 'Kunal'], 'org': 'Vikram', 'meet': 'Chandni Chowk, Pune, 6 am', 'about': 'Easy morning ride for bikers, breakfast at the top, back by noon. Helmet and riding gear required.', 'photo': 'asset:places/matheran.jpg', 'q': []},
    {'id': 't1', 'title': 'Sunrise trek at Rajmachi', 'kind': 'trek', 'dest': 'Rajmachi, Lonavala', 'km': 62, 'a': _d(5), 'b': _d(6), 'seats': 12, 'members': ['Rohan', 'Meera', 'Kabir', 'Ankit', 'Sara'], 'org': 'Rohan', 'meet': 'Lonavala station, 5 am', 'about': 'Easy night trek, camp under the stars and sunrise at the fort. Carry a torch, water and good shoes.', 'photo': 'asset:places/matheran.jpg', 'q': [{'n': 'Meera', 't': 'Is it okay for first-timers?'}, {'n': 'Rohan', 't': 'Yes, easy trail. Bring a headlamp.'}]},
    {'id': 't2', 'title': 'Goa long weekend, beaches and cafes', 'kind': 'long-weekend', 'dest': 'North Goa', 'km': 450, 'a': _d(12), 'b': _d(15), 'seats': 8, 'members': ['Priya', 'Nikhil', 'Tanvi'], 'org': 'Priya', 'meet': 'Pune, Swargate', 'about': 'Road trip in two cars. Anjuna, Vagator, a sunset cruise and local food. Stays booked on LMD.', 'photo': 'asset:places/alibaug.jpg', 'q': []},
    {'id': 't3', 'title': 'Shirdi and Trimbakeshwar darshan', 'kind': 'spiritual', 'dest': 'Shirdi', 'km': 185, 'a': _d(7), 'b': _d(8), 'seats': 10, 'members': ['Suresh', 'Lata', 'Vinod', 'Asha'], 'org': 'Suresh', 'meet': 'Pune, Shivajinagar', 'about': 'Morning darshan at Shirdi, evening at Trimbakeshwar. Families welcome.', 'photo': 'asset:places/mahabaleshwar.jpg', 'q': []},
    {'id': 't4', 'title': 'Weekend at Mahabaleshwar, strawberries and lakes', 'kind': 'weekend', 'dest': 'Mahabaleshwar', 'km': 120, 'a': _d(5), 'b': _d(6), 'seats': 6, 'members': ['Isha', 'Dev'], 'org': 'Isha', 'meet': 'Pune, Katraj', 'about': 'Venna lake, Mapro garden, viewpoints at sunset. Solo travellers welcome.', 'photo': 'asset:places/mahabaleshwar.jpg', 'q': []},
  ];
  static const _ideas = {
    'short': ['Weekend nearby', [['Lonavala', 18.7546, 73.4062], ['Mahabaleshwar', 17.9237, 73.6586], ['Alibaug', 18.6414, 72.8722], ['Matheran', 18.9866, 73.2702], ['Nashik', 19.9975, 73.7898], ['Igatpuri', 19.6956, 73.5603], ['Lavasa', 18.4093, 73.5068]]],
    'long': ['Long weekend', [['Goa', 15.4909, 73.8278], ['Hampi', 15.335, 76.46], ['Gokarna', 14.5479, 74.3188], ['Udaipur', 24.5854, 73.7125], ['Coorg', 12.3375, 75.8069], ['Hyderabad', 17.385, 78.4867]]],
    'couple': ['Couple getaways', [['Goa', 15.4909, 73.8278], ['Udaipur', 24.5854, 73.7125], ['Coorg', 12.3375, 75.8069], ['Munnar', 10.0889, 77.0595], ['Alleppey', 9.4981, 76.3388], ['Manali', 32.2432, 77.1892], ['Srinagar', 34.0837, 74.7973], ['Bali', -8.4095, 115.1889]]],
    'solo': ['Solo trips', [['Gokarna', 14.5479, 74.3188], ['Hampi', 15.335, 76.46], ['Pondicherry', 11.9416, 79.8083], ['Jaipur', 26.9124, 75.7873], ['Rishikesh', 30.0869, 78.2676], ['McLeodganj', 32.2426, 76.3213], ['Bangkok', 13.7563, 100.5018]]],
    'spiritual': ['Spiritual getaways', [['Shirdi', 19.7645, 74.4762], ['Trimbakeshwar', 19.9322, 73.5309], ['Pandharpur', 17.6746, 75.3237], ['Ujjain', 23.1765, 75.7885], ['Tirupati', 13.6288, 79.4192], ['Dwarka', 22.2442, 68.9685], ['Varanasi', 25.3176, 82.9739], ['Amritsar', 31.634, 74.8723]]],
    'family': ['Family trips', [['Lonavala', 18.7546, 73.4062], ['Mahabaleshwar', 17.9237, 73.6586], ['Mysuru', 12.2958, 76.6394], ['Ooty', 11.4102, 76.695], ['Mount Abu', 24.5926, 72.7156], ['Kochi', 9.9312, 76.2673], ['Singapore', 1.3521, 103.8198], ['Dubai', 25.2048, 55.2708]]],
  };

  static Map<String, dynamic> _centre(AppState s) => s.point ?? {'lat': 18.5204, 'lng': 73.8567};
  static double _dist(Map a, Map b) {
    double r(num x) => x * math.pi / 180;
    final dl = r(b['lat'] - a['lat']), dg = r(b['lng'] - a['lng']);
    return 2 * 6371 * math.asin(math.sqrt(math.pow(math.sin(dl / 2), 2) + math.cos(r(a['lat'])) * math.cos(r(b['lat'])) * math.pow(math.sin(dg / 2), 2)));
  }

  static List<Map<String, dynamic>> _hotels(AppState s, [int n = 120, int seed = 7]) {
    var x = seed;
    double rnd() { x = (x * 16807) % 2147483647; return x / 2147483647; }
    final c = _centre(s), k = s.currency == 'INR' ? 1.0 : 0.012;
    final list = List.generate(n, (i) {
      final d = 0.3 + rnd() * 19.5, a = rnd() * math.pi * 2, t = i % 5;
      return <String, dynamic>{
        'hotelId': 'lp${1000 + i}', 'name': '${_names[i % _names.length]}${i >= _names.length ? ' ${i ~/ _names.length + 1}' : ''}',
        'type': _types[i % 4], 'area': _areas[i % 5], 'city': s.where?['city'] ?? 'Pune',
        'lat': c['lat'] + (d / 111) * math.cos(a), 'lng': c['lng'] + (d / 111) * math.sin(a), 'distanceKm': (d * 10).round() / 10,
        'rating': (7 + rnd() * 2.8).toStringAsFixed(1), 'reviewCount': 20 + (rnd() * 900).floor(), 'stars': 2 + (i % 4),
        'price': ((1500 + rnd() * 6000) * k).round(), 'currency': s.currency, 'tags': _tags[t], 'filters': _cls[t], 'photo': 'asset:places/${_pics[i % 6]}.jpg',
      };
    });
    list.sort((a, b) => (a['distanceKm'] as num).compareTo(b['distanceKm']));
    return list;
  }

  static Map<String, dynamic> _page(List<Map<String, dynamic>> l, dynamic offset, [int size = 20]) {
    final o = int.tryParse('${offset ?? 0}') ?? 0;
    return {'items': l.skip(o).take(size).toList(), 'next': o + size < l.length ? o + size : null, 'total': l.length};
  }

  static List<Map<String, dynamic>> _filter(List<Map<String, dynamic>> l, Map q) {
    final f = '${q['filters'] ?? ''}'.split(',').where((e) => e.isNotEmpty);
    var out = l.where((h) => f.every((k) => (h['filters'] as List).contains(k) || (k == 'r4' && double.parse(h['rating']) >= 8))).toList();
    final type = '${q['type'] ?? 'all'}';
    if (type != 'all' && type.isNotEmpty) out = out.where((h) => '${h['type']}'.toLowerCase() == type).toList();
    final mp = num.tryParse('${q['maxPrice'] ?? ''}');
    if (mp != null) out = out.where((h) => h['price'] <= mp).toList();
    final text = '${q['text'] ?? ''}'.toLowerCase();
    if (text.isNotEmpty) out = out.where((h) => '${h['name']}'.toLowerCase().contains(text)).toList();
    if (q['sort'] == 'price') out.sort((a, b) => (a['price'] as num).compareTo(b['price']));
    if (q['sort'] == 'rating') out.sort((a, b) => double.parse(b['rating']).compareTo(double.parse(a['rating'])));
    return out;
  }

  static Future<dynamic> handle(String path, Map<String, dynamic> q, AppState s, {String method = 'GET'}) async {
    await Future.delayed(const Duration(milliseconds: 250));
    if (q['lat'] != null && path != '/places') s = _Shadow(s, {'lat': num.parse('${q['lat']}'), 'lng': num.parse('${q['lng']}')});
    final all = _hotels(s);
    final c = _centre(s);
    switch (path) {
      case '/where': return {'area': 'Shivajinagar', 'city': 'Pune', 'country': 'India', 'countryCode': 'IN', ...c};
      case '/places': return _cities.where((x) => '${x[0]}'.toLowerCase().contains('${q['q'] ?? ''}'.toLowerCase())).map((x) => {'placeId': 'pl_${x[0]}', 'name': x[0], 'country': x[3], 'lat': x[1], 'lng': x[2], 'type': 'city'}).toList();
      case '/stay-types': return [for (final (i, k, l) in [(0, 'hotel', 'Hotels'), (1, 'villa', 'Villas'), (2, 'luxury-villa', 'Luxury villas'), (3, 'resort', 'Resorts'), (4, 'camping', 'Camping'), (5, 'homestay', 'Homestays')]) {'key': k, 'label': l, 'count': 40 - i * 6}];
      case '/nearby':
      case '/search': return _page(_filter(all, q), q['offset']);
      case '/popular-city':
        final l = all.take(40).toList()..sort((a, b) => (double.parse(b['rating']) * math.log(b['reviewCount'])).compareTo(double.parse(a['rating']) * math.log(a['reviewCount'])));
        return {'city': s.where?['city'] ?? 'Pune', ..._page(l, 0, 8)};
      case '/getaways':
      case '/destinations':
        final band = path == '/getaways' ? [40, 400] : [0, 99999];
        final l = _cities.map((x) => {'name': x[0], 'lat': x[1], 'lng': x[2], 'country': x[3], 'distanceKm': _dist(c, {'lat': x[1], 'lng': x[2]}).round(), 'minPrice': (1800 * (s.currency == 'INR' ? 1 : 0.012)).round(), 'currency': s.currency, 'photo': null})
          .where((x) => (x['distanceKm'] as int) >= band[0] && (x['distanceKm'] as int) <= band[1]).toList()..sort((a, b) => (a['distanceKm'] as int).compareTo(b['distanceKm'] as int));
        return l;
      case '/guest-reviews':
        const t = ['Booked at 9 pm, checked in by 10. Clean room and a fair price.', 'Our train was cancelled. Found a lovely stay nearby in minutes.', 'Exactly what the photos showed. Will use again.', 'Helpful staff and a quiet room after a long day.'];
        return List.generate(4, (i) => {'text': t[i], 'name': ['Aarav', 'Maya', 'Rohit', 'Sara'][i], 'score': '9.${i + 1}', 'hotelId': all[i]['hotelId'], 'hotelName': all[i]['name'], 'city': all[i]['city']});
      case '/recent-bookings': return List.generate(5, (i) => {'hotelId': all[i]['hotelId'], 'hotelName': all[i]['name'], 'area': all[i]['area'], 'city': all[i]['city'], 'minutesAgo': [4, 11, 19, 27, 42][i]});
      case '/impact': return {'nights': '5,000+', 'travellers': '25,000+'};
      case '/currencies': return [['INR', 'Indian rupee'], ['USD', 'US dollar'], ['EUR', 'Euro'], ['GBP', 'British pound'], ['AED', 'UAE dirham'], ['SGD', 'Singapore dollar'], ['THB', 'Thai baht'], ['AUD', 'Australian dollar'], ['JPY', 'Japanese yen'], ['CAD', 'Canadian dollar']].map((x) => {'code': x[0], 'name': x[1]}).toList();
      case '/prebook': return {'paymentProvider': 'nuitee', 'supplier': 'nuitee', 'prebookId': 'pb_${DateTime.now().millisecondsSinceEpoch}', 'transactionId': 'tr_demo', 'secretKey': 'demo', 'expiresAt': DateTime.now().add(const Duration(minutes: 10)).millisecondsSinceEpoch, 'price': q['price'], 'currency': s.currency};
      case '/book':
        final b = {'bookingId': 'LMD${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}', 'status': 'CONFIRMED', ...q, 'createdAt': DateTime.now().toIso8601String()};
        _bookings.insert(0, b);
        return b;
      case '/bookings': return _bookings;
      case '/auth/otp': return {'sent': true};
      case '/auth/verify': return {'token': 'demo-token', 'user': {'firstName': 'Guest', 'contact': q['to']}};
      case '/auth/customer/google': return {'token': 'demo-token', 'user': {'firstName': 'Guest', 'lastName': '', 'email': 'guest@gmail.com', 'contact': 'guest@gmail.com'}};
      case '/community/trips':
        if (method == 'POST') {
          final t = {'id': 't${DateTime.now().millisecondsSinceEpoch}', 'title': q['title'] ?? 'Trip', 'kind': q['kind'] ?? 'weekend', 'dest': q['dest'] ?? '', 'km': 0, 'a': q['a'], 'b': q['b'] ?? q['a'], 'seats': q['seats'] ?? 6, 'members': [s.user?['firstName'] ?? 'You'], 'org': s.user?['firstName'] ?? 'You', 'meet': q['meet'], 'about': q['about'], 'circle': q['circle'], 'photo': null, 'q': []};
          t['shareUrl'] = 'https://www.lastminutessdeal.com/community/${t['id']}';
          _trips.insert(0, t);
          return t;
        }
        final me = s.user?['firstName'];
        var l = _trips.where((t) => t['circle'] == null || (me != null && (t['org'] == me || (t['members'] as List).contains(me)))).toList();
        if ('${q['kind'] ?? ''}'.isNotEmpty) l = l.where((t) => t['kind'] == q['kind']).toList();
        if ('${q['mine'] ?? ''}' == '1') l = l.where((t) => me != null && (t['org'] == me || (t['members'] as List).contains(me))).toList();
        l.sort((a, b) => (a['km'] as num).compareTo(b['km'] as num));
        return {'items': l, 'next': null, 'total': l.length};
      case '/moments':
        if (method == 'POST') { final m = {'id': 'm${DateTime.now().millisecondsSinceEpoch}', ...q}; _moments.insert(0, m); return m; }
        return _moments;
      case '/partners/leads':
      case '/contact': return {'ok': true};
    }
    if (path.startsWith('/near/')) {
      final need = path.split('/')[2];
      const pois = {'station': 'Pune Junction', 'airport': 'Pune Airport (PNQ)', 'hospital': 'Ruby Hall Clinic', 'metro': 'Civil Court Metro', 'landmark': 'Shaniwar Wada'};
      const filt = {'couple-friendly': 'couple', 'pet-friendly': 'pet', 'pool': 'bf', 'family': 'free'};
      final poi = pois[need];
      var l = all;
      if (filt[need] != null) l = all.where((h) => (h['filters'] as List).contains(filt[need])).toList();
      if (need == 'best-price') l = [...all]..sort((a, b) => (a['price'] as num).compareTo(b['price']));
      if (need == '5-star') l = all.where((h) => h['stars'] >= 4).toList();
      final title = poi != null ? 'Hotels near $poi' : '${need.replaceAll('-', ' ')[0].toUpperCase()}${need.replaceAll('-', ' ').substring(1)} hotels near you';
      return {'title': title, 'place': poi == null ? null : {'name': poi, ...c, 'distanceKm': 2.4}, ..._page(l, q['offset'])};
    }
    final hm = RegExp(r'^/hotels/([^/]+)(/(rates|reviews))?$').firstMatch(path);
    if (hm != null) {
      final h = all.firstWhere((x) => x['hotelId'] == hm.group(1), orElse: () => all.first);
      if (hm.group(3) == 'rates') {
        final b = h['price'] as num;
        Map<String, dynamic> plan(String name, String board, bool rf, bool pah, double k) => {'offerId': 'of_${h['hotelId']}_$k', 'name': name, 'boardName': board, 'refundable': rf, 'payAtHotel': pah, 'freeCancelUntil': rf ? '18:00 today' : null, 'price': (b * k).round(), 'total': (b * k * s.nights).round(), 'currency': s.currency};
        return {'rooms': [
          {'roomId': 'r1', 'name': 'Deluxe Double Room', 'recommended': true, 'size': '24 m²', 'bed': '1 queen bed', 'maxOccupancy': 2, 'view': 'City view', 'photos': [null, null], 'amenities': ['AC', 'TV', 'Free Wi-Fi', 'Private bathroom', 'Kettle'], 'rates': [plan('Room only', 'Room only', true, true, 1), plan('Breakfast included', 'Breakfast', true, false, 1.12), plan('Non-refundable', 'Room only', false, false, 0.92)]},
          {'roomId': 'r2', 'name': 'Superior Twin Room', 'size': '28 m²', 'bed': '2 single beds', 'maxOccupancy': 2, 'view': 'Garden view', 'photos': [null], 'amenities': ['AC', 'TV', 'Free Wi-Fi', 'Work desk'], 'rates': [plan('Room only', 'Room only', true, false, 1.15), plan('Breakfast and dinner', 'Half board', true, false, 1.4)]},
        ]};
      }
      if (hm.group(3) == 'reviews') {
        return {'items': List.generate(6, (i) => {'name': ['Aarav', 'Maya', 'John', 'Sara', 'Rohit', 'Lena'][i], 'type': ['Couple', 'Family', 'Solo', 'Business', 'Group', 'Couple'][i], 'country': 'India', 'date': 'Oct 2026', 'score': (8 + (i % 3) * 0.5).toStringAsFixed(1), 'headline': 'Great last minute stay', 'pros': 'Clean room, quick check-in, helpful staff.', 'cons': i.isEven ? 'Breakfast could have more choice.' : null}),
          'scores': {'Cleanliness': 8.6, 'Location': 9.2, 'Staff': 8.8, 'Value': 9.0, 'Comfort': 8.4, 'Food': 8.0}};
      }
      return {...h, 'description': 'A calm, well kept stay close to the station and the old town, popular with last minute travellers. Rooms are bright with fresh linen, fast Wi-Fi and 24-hour reception.', 'photos': List.filled(8, null), 'photoCount': 24,
        'checkIn': '12:00', 'checkOut': '11:00', 'address': '${h['area']}, ${h['city']}', 'facilities': ['Free Wi-Fi', 'Air conditioning', 'Parking', 'Restaurant', 'Power backup', 'Lift', 'TV', '24-hour security', 'Fitness centre', 'Hot water'],
        'facilityGroups': {'Room': 'TV · Wardrobe · Work desk · Safe', 'Bathroom': 'Hot water · Toiletries · Towels', 'Food and drink': 'Restaurant · Room service · Breakfast', 'Services': '24-hour front desk · Luggage storage · Laundry', 'Accessibility': 'Lift'},
        'policies': {'id': 'Valid government photo ID', 'couples': 'Unmarried couples welcome with valid ID', 'children': 'Children of all ages welcome', 'pets': 'Pets not allowed', 'other': 'No parties or events'},
        'nearby': [{'name': 'Pune Junction', 'type': 'train', 'distanceKm': 1.2}, {'name': 'Pune Airport (PNQ)', 'type': 'plane', 'distanceKm': 9.8}, {'name': 'Shaniwar Wada', 'type': 'monument', 'distanceKm': 2.1}],
        'info': {'Reception open': '24 hours', 'Year opened': '2015', 'Number of rooms': '42', 'Floors': '5'},
        'faqs': [{'q': 'What are the check-in and check-out times?', 'a': 'Check-in from 12:00, check-out by 11:00.'}, {'q': 'Is parking available?', 'a': 'Yes, free on-site parking.'}],
        'scores': {'Cleanliness': 8.6, 'Location': 9.2, 'Staff': 8.8, 'Value': 9.0}, 'positivePercent': 91, 'phone': '+91 20 0000 0000'};
    }
    final tm = RegExp(r'^/community/trips/([^/]+)(/(join|leave|messages|report))?$').firstMatch(path);
    if (tm != null) {
      final t = _trips.firstWhere((x) => x['id'] == tm.group(1), orElse: () => {});
      final me = '${s.user?['firstName'] ?? 'You'}';
      switch (tm.group(3)) {
        case 'join': if (!(t['members'] as List).contains(me)) (t['members'] as List).add(me);
        case 'leave': if (t['org'] == me) { _trips.remove(t); return {'cancelled': true}; } (t['members'] as List).remove(me);
        case 'messages': (t['q'] as List).add({'n': me, 't': q['text']});
        case 'report': return {'ok': true};
      }
      return t;
    }
    final mm = RegExp(r'^/moments/([^/]+)$').firstMatch(path);
    if (mm != null) { _moments.removeWhere((x) => x['id'] == mm.group(1)); return {'ok': true}; }
    final im = RegExp(r'^/ideas/([a-z]+)$').firstMatch(path);
    if (im != null) {
      final now = DateTime.now(), sat = now.add(Duration(days: (6 - now.weekday % 7 + 7) % 7));
      final k = im.group(1)!;
      final key = k == 'next' ? 'short' : k;
      final idea = _ideas[key] ?? _ideas['short']!;
      var a = sat, b = sat.add(const Duration(days: 1));
      if (k == 'next') { a = sat.add(const Duration(days: 7)); b = a.add(const Duration(days: 1)); }
      if (k == 'long') { a = sat.subtract(const Duration(days: 1)); if (a.isBefore(DateTime(now.year, now.month, now.day))) a = a.add(const Duration(days: 7)); b = a.add(const Duration(days: 3)); }
      final items = (idea[1] as List).map((x) => {'name': x[0], 'lat': x[1], 'lng': x[2], 'distanceKm': _dist(c, {'lat': x[1], 'lng': x[2]}).round(), 'photo': null}).toList()..sort((x, y) => (x['distanceKm'] as int).compareTo(y['distanceKm'] as int));
      return {'title': k == 'next' ? 'Next weekend' : idea[0], 'dates': {'checkin': iso(a), 'checkout': iso(b)}, 'items': items};
    }
    final bm = RegExp(r'^/bookings/([^/]+)(/(cancel|amend))?$').firstMatch(path);
    if (bm != null) {
      final b = _bookings.firstWhere((x) => x['bookingId'] == bm.group(1), orElse: () => {});
      if (bm.group(3) == 'cancel') { b['status'] = 'CANCELLED'; b['refund'] = {'amount': b['price'], 'steps': ['Requested', 'Approved']}; }
      if (bm.group(3) == 'amend') b['guest'] = {...?(b['guest'] as Map?), ...q};
      return b;
    }
    return {};
  }

  /// Demo brain for Triplanner: keyword routing over the same demo API. The real AI runs on the back end (POST /api/triplanner).
  static Future<Map<String, dynamic>> triplanner(List<Map<String, dynamic>> messages, AppState s) async {
    final q = '${messages.last['content']}'.toLowerCase();
    final offer = RegExp(r'offer (of_[\w.]+)').firstMatch(q);
    if (offer != null) {
      final hid = offer.group(1)!.split('_')[1];
      final h = await handle('/hotels/$hid', {}, s) as Map<String, dynamic>;
      final rooms = ((await handle('/hotels/$hid/rates', {}, s))['rooms'] as List).cast<Map<String, dynamic>>();
      final room = rooms.firstWhere((r) => (r['rates'] as List).any((x) => x['offerId'] == offer.group(1)));
      final rate = (room['rates'] as List).firstWhere((x) => x['offerId'] == offer.group(1));
      final pre = await handle('/prebook', {'offerId': rate['offerId'], 'price': rate['total']}, s, method: 'POST');
      return {'reply': 'Price locked: ${money(rate['total'], s.currency)} for ${room['name']}. Pay below to confirm.', 'blocks': [{'type': 'payment', 'hotel': h, 'total': rate['total'], 'currency': s.currency, 'prebook': pre, 'pending': {'hotel': h, 'room': room, 'rate': rate}}]};
    }
    final roomsFor = RegExp(r'\((lp\d+)\)').firstMatch(q);
    if (roomsFor != null || RegExp(r'rooms? (for|at)').hasMatch(q)) {
      final id = roomsFor?.group(1) ?? 'lp1000';
      final h = await handle('/hotels/$id', {}, s);
      final r = await handle('/hotels/$id/rates', {}, s);
      return {'reply': 'Here are the rooms at ${h['name']}. Tap Book on the one you like.', 'blocks': [{'type': 'rates', 'hotel': h, 'rooms': r['rooms']}]};
    }
    if (RegExp(r'my booking|my trip|bookings').hasMatch(q)) return {'reply': 'Here are your bookings.', 'blocks': [{'type': 'bookings', 'items': _bookings}]};
    if (q.contains('cancel')) {
      final b = _bookings.where((x) => x['status'] != 'CANCELLED').toList();
      if (b.isEmpty) return {'reply': 'You have no active bookings to cancel.'};
      final c = await handle('/bookings/${b.first['bookingId']}/cancel', {}, s, method: 'PUT');
      return {'reply': 'Your booking ${c['bookingId']} is cancelled. The refund goes back to your payment method.', 'blocks': [{'type': 'booking', 'booking': c}]};
    }
    if (q.contains('kashmir')) return {'reply': 'Kashmir for two, 4 days. Stays first, then each day.', 'blocks': [{'type': 'hotels', 'items': ((await handle('/search', {'sort': 'rating'}, s))['items'] as List).take(2).toList()}, {'type': 'plan', 'days': [{'title': 'Day 1 · Srinagar', 'text': 'Arrive, check in to the houseboat. Mughal Gardens in the afternoon, shikara ride at sunset on Dal Lake.'}, {'title': 'Day 2 · Gulmarg', 'text': 'Drive 50 km. Gondola phase 1 and 2. Pack warm layers.'}, {'title': 'Day 3 · Pahalgam', 'text': 'Betaab Valley, Aru Valley, a walk by the Lidder river.'}, {'title': 'Day 4 · Old city', 'text': 'Jamia Masjid, markets for saffron and pashmina, then fly out.'}], 'note': 'Best time: April to October. Carry ID and some cash for remote areas.'}]};
    if (RegExp(r'group trip|join|buddy').hasMatch(q)) return {'reply': 'Open group trips you can join, nearest first.', 'blocks': [{'type': 'trips', 'items': _trips.take(3).toList()}, {'type': 'link', 'label': 'See all trips', 'href': '/community'}]};
    if (RegExp(r'moment|memory').hasMatch(q)) {
      final m = {'id': 'm${DateTime.now().millisecondsSinceEpoch}', 'title': 'A day in ${s.where?['city'] ?? 'Pune'}', 'text': 'A good day of travel, saved by Travox.', 'place': s.where?['city'] ?? 'Pune', 'date': todayIso()};
      _moments.insert(0, m);
      return {'reply': 'Saved to your Moments.', 'blocks': [{'type': 'moment', 'moment': m}, {'type': 'link', 'label': 'See my moments', 'href': '/moments'}]};
    }
    if (RegExp(r'plan my trip|day by day').hasMatch(q)) return {'reply': 'Sure. Where are you going, and on which dates? Tell me who is travelling and I will plan each day with the stay at the top.'};
    if (RegExp(r'places|see here|visit').hasMatch(q)) return {'reply': 'Top places near ${s.where?['city'] ?? 'you'}.', 'blocks': [{'type': 'plan', 'days': [{'title': 'Must see', 'text': 'Shaniwar Wada · Aga Khan Palace · Sinhagad Fort (sunrise) · Pataleshwar caves · Parvati hill at sunset.'}], 'note': 'Ask me to plan one day and I will order them by distance.'}]};
    if (RegExp(r'festival|event').hasMatch(q)) return {'reply': 'This season usually has these festivals and events. Check the dates locally before you go.', 'blocks': [{'type': 'plan', 'days': [{'title': 'This month', 'text': 'Sawai Gandharva music festival, Pune · Christmas at Camp · Rann Utsav, Kutch · Hornbill Festival, Nagaland'}]}]};
    if (RegExp(r'temple|darshan').hasMatch(q)) return {'reply': 'Temple trips this weekend, nearest first.', 'blocks': [{'type': 'plan', 'days': [{'title': 'Trimbakeshwar · 210 km', 'text': 'Jyotirlinga, go early for darshan.'}, {'title': 'Shirdi · 185 km', 'text': 'Sai Baba Samadhi Mandir, Kakad aarti at 4:30 am.'}]}, {'type': 'link', 'label': 'Spiritual getaways', 'href': '/idea/spiritual'}]};
    final state = <String, dynamic>{};
    if (q.contains('tomorrow')) { final t = DateTime.now().add(const Duration(days: 1)); state['dates'] = {'checkin': iso(t), 'checkout': iso(t.add(const Duration(days: 1)))}; }
    final adults = RegExp(r'(\d+)\s*(adults|people|persons|guests)').firstMatch(q);
    if (adults != null) state['rooms'] = [{'adults': math.min(6, int.parse(adults.group(1)!)), 'children': <int>[]}];
    final filters = [if (q.contains('couple')) 'couple', if (RegExp(r'pet|dog|cat').hasMatch(q)) 'pet', if (q.contains('breakfast')) 'bf', if (q.contains('free cancel')) 'free', if (q.contains('pay at hotel')) 'pah'].join(',');
    final sort = RegExp(r'cheap|lowest|budget|best price').hasMatch(q) ? 'price' : RegExp(r'best|top|rated').hasMatch(q) ? 'rating' : 'distance';
    final need = q.contains('station') ? 'station' : q.contains('airport') ? 'airport' : q.contains('hospital') ? 'hospital' : null;
    final r = need != null ? await handle('/near/$need', {}, s) : await handle('/search', {'filters': filters, 'sort': sort}, s);
    final items = (r['items'] as List).take(6).toList();
    if (items.isEmpty) return {'reply': 'I couldn’t find live stays for that right now. Want me to widen the area?', 'state': state};
    final top = items.first;
    final lead = sort == 'price' ? 'The lowest price nearby is ${top['name']} at ${money(top['price'], s.currency)} a night.' : need != null ? '${r['title']}: ${items.length} live stays.' : '${items.length} live stays near you.';
    return {'reply': '$lead Want me to book one?', 'blocks': [{'type': 'hotels', 'items': items}], 'state': state};
  }
}

/// Demo helper: same state, other centre point (search in another place).
class _Shadow extends AppState {
  _Shadow(AppState base, Map<String, dynamic> p) {
    point = p; where = base.where; currency = base.currency; lang = base.lang; checkin = base.checkin; checkout = base.checkout; rooms = base.rooms;
  }
}
