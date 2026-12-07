
import 'package:flutter/material.dart';
import 'services/format.dart';
import 'package:provider/provider.dart';

import 'app/router.dart';
import 'app/theme.dart';
import 'data/api.dart';
import 'services/location.dart';
import 'state/app_state.dart';
import 'screens/splash_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const LmdBootstrap());
}

class LmdBootstrap extends StatefulWidget {
  const LmdBootstrap({super.key});

  @override
  State<LmdBootstrap> createState() => _LmdBootstrapState();
}

class _LmdBootstrapState extends State<LmdBootstrap> {
  late final AppState state;
  bool initialized = false;


  @override
  void initState() {
    super.initState();

    state = AppState();
    api.attach(state);

    _initialize();
  }

  Future<void> _initialize() async {
    // Minimum splash screen duration.
    final splashDuration = Future.delayed(
      const Duration(seconds: 2),
    );

    try {
      await state.load();
      api.currencies().then(Fx.load).catchError((_) {});
    } catch (e) {
      debugPrint('App initialization error: $e');
    }

    // Wait until the minimum splash duration is complete.
    await splashDuration;

    if (!mounted) return;

    setState(() {
      initialized = true;
    });

    // Start location detection after opening the app.
    Location.locate(state);
  }

  @override
  Widget build(BuildContext context) {
    if (!initialized) {
      return const MaterialApp(
        debugShowCheckedModeBanner: false,
        home: SplashScreen(),
      );
    }

    return ChangeNotifierProvider.value(
      value: state,
      child: const LmdApp(),
    );
  }
}

class LmdApp extends StatelessWidget {
  const LmdApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Last Minutes Deal',
      debugShowCheckedModeBanner: false,
      theme: appTheme(),
      routerConfig: router,
    );
  }
}
