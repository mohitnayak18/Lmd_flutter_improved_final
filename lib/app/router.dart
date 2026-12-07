import 'package:go_router/go_router.dart';
import '../screens/home.dart';
import '../screens/search.dart';
import '../screens/near.dart';
import '../screens/hotel.dart';
import '../screens/hotel_sub.dart';
import '../screens/pickers.dart';
import '../screens/checkout.dart';
import '../screens/trips.dart';
import '../screens/info.dart';
import '../screens/saved.dart';
import '../screens/auth.dart';
import '../screens/community.dart';
import '../screens/explore.dart';
import '../screens/discovery_plan.dart';
import '../widgets/shell.dart';

/// Same addresses as the website, so links from the back end, Travox and shared URLs open the right screen.
final router = GoRouter(
  initialLocation: '/',
  routes: [
    ShellRoute(
      builder: (c, st, child) => Shell(location: st.uri.path, child: child),
      routes: [
        GoRoute(path: '/', builder: (c, st) => const HomeScreen()),
        GoRoute(path: '/search', builder: (c, st) => SearchScreen(q: st.uri.queryParameters)),
        GoRoute(path: '/near', builder: (c, st) => const NearScreen()),
        GoRoute(path: '/near/:need', builder: (c, st) => NearScreen(need: st.pathParameters['need'])),
        GoRoute(path: '/hotel/:id', builder: (c, st) => HotelScreen(id: st.pathParameters['id']!), routes: [
          GoRoute(path: 'room/:roomId', builder: (c, st) => RoomScreen(id: st.pathParameters['id']!, roomId: st.pathParameters['roomId']!)),
          GoRoute(path: 'photos', builder: (c, st) => PhotosScreen(id: st.pathParameters['id']!)),
          GoRoute(path: 'reviews', builder: (c, st) => ReviewsScreen(id: st.pathParameters['id']!)),
          GoRoute(path: 'amenities', builder: (c, st) => AmenitiesScreen(id: st.pathParameters['id']!)),
          GoRoute(path: 'map', builder: (c, st) => MapScreen(id: st.pathParameters['id']!)),
        ]),
        GoRoute(path: '/calendar', builder: (c, st) => const CalendarScreen()),
        GoRoute(path: '/guests', builder: (c, st) => const GuestsScreen()),
        GoRoute(path: '/locale', builder: (c, st) => LocaleScreen(tab: st.uri.queryParameters['tab'] ?? 'currency')),
        GoRoute(path: '/location', builder: (c, st) => const LocationScreen()),
        GoRoute(path: '/checkout', builder: (c, st) => const CheckoutScreen()),
        GoRoute(path: '/confirmed/:id', builder: (c, st) => ConfirmedScreen(id: st.pathParameters['id']!)),
        GoRoute(path: '/trips', builder: (c, st) => const TripsScreen()),
        GoRoute(path: '/trips/:id', builder: (c, st) => BookingScreen(id: st.pathParameters['id']!)),
        GoRoute(path: '/account', builder: (c, st) => const AccountScreen()),
        GoRoute(path: '/signin', builder: (c, st) => const SignInScreen()),
        GoRoute(path: '/signup', builder: (c, st) => const SignUpScreen()),
        GoRoute(path: '/verify', builder: (c, st) => const OtpLoginScreen()),
        GoRoute(path: '/forgot-password', builder: (c, st) => const ForgotScreen()),
        GoRoute(path: '/profile', builder: (c, st) => const EditProfileScreen()),
        GoRoute(path: '/saved', builder: (c, st) => const SavedScreen()),
        GoRoute(path: '/getaways', builder: (c, st) => const CityListScreen(kind: 'getaways')),
        GoRoute(path: '/destinations', builder: (c, st) => const CityListScreen(kind: 'destinations')),
        GoRoute(path: '/idea/:kind', builder: (c, st) => IdeaScreen(kind: st.pathParameters['kind']!)),
        GoRoute(path: '/discover', builder: (c, st) => DiscoveryPlanScreen(group: st.uri.queryParameters['group'] ?? 'trip-ideas', card: st.uri.queryParameters['card'] ?? 'weekend-nearby')),
        GoRoute(path: '/discover/letsgo', builder: (c, st) => DiscoveryPlanScreen(group: 'lets-go', card: st.uri.queryParameters['mood'] ?? 'surprise')),
        GoRoute(path: '/community', builder: (c, st) => CommunityScreen(kind: st.uri.queryParameters['kind'] ?? '')),
        GoRoute(path: '/community/trip/:id', builder: (c, st) => TripScreen(id: st.pathParameters['id']!)),
        GoRoute(path: '/newtrip', builder: (c, st) => NewTripScreen(kind: st.uri.queryParameters['kind'], circle: st.uri.queryParameters['circle'], initialTitle: st.uri.queryParameters['title'], initialDestination: st.uri.queryParameters['dest'])),
        GoRoute(path: '/moments', builder: (c, st) => const MomentsScreen()),
        GoRoute(path: '/mission', builder: (c, st) => const MissionScreen()),
        GoRoute(path: '/about', builder: (c, st) => const AboutScreen()),
        GoRoute(path: '/partner', builder: (c, st) => const PartnerScreen()),
        GoRoute(path: '/help', builder: (c, st) => const HelpScreen()),
        GoRoute(path: '/contact', builder: (c, st) => const ContactScreen()),
        GoRoute(path: '/guide', builder: (c, st) => const GuideScreen()),
        GoRoute(path: '/policy/:slug', builder: (c, st) => PolicyScreen(slug: st.pathParameters['slug']!)),
      ],
    ),
  ],
);
