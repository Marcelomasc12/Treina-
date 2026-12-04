import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:treinae_design_system/treinae_design_system.dart';

import 'scenes/forgot_password/forgot_password_factory.dart';
import 'scenes/history/history_factory.dart';
import 'scenes/home/home_factory.dart';
import 'scenes/login/login_factory.dart';
import 'scenes/profile/profile_factory.dart';
import 'scenes/register/register_factory.dart';
import 'scenes/workouts/workouts_factory.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  ThemeMode initialTheme = ThemeMode.light;

  try {
    final prefs = await SharedPreferences.getInstance();

    initialTheme = prefs.getBool('treinae_dark_mode') == true
        ? ThemeMode.dark
        : ThemeMode.light;
  } catch (_) {
    // Usa o tema claro se não conseguir ler a preferência.
  }

  runApp(TreinaeApp(initialTheme: initialTheme));
}

class TreinaeApp extends StatefulWidget {
  const TreinaeApp({
    this.initialTheme = ThemeMode.light,
    super.key,
  });

  final ThemeMode initialTheme;

  @override
  State<TreinaeApp> createState() => _TreinaeAppState();
}

class _TreinaeAppState extends State<TreinaeApp> {
  late final ValueNotifier<ThemeMode> _themeNotifier;
  late final Map<String, WidgetBuilder> _routes;

  @override
  void initState() {
    super.initState();

    _themeNotifier = ValueNotifier(widget.initialTheme);

    _routes = {
      '/': (_) => LoginFactory.make(),
      '/forgot-password': (_) => ForgotPasswordFactory.make(),
      '/register': (_) => RegisterFactory.make(),
      '/home': (_) => HomeFactory.make(),
      '/profile': (_) => ProfileFactory.make(
        themeNotifier: _themeNotifier,
      ),
      '/workouts': (_) => WorkoutsFactory.make(),
      '/history': (_) => HistoryFactory.make(),
    };
  }

  @override
  void dispose() {
    _themeNotifier.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: _themeNotifier,
      builder: (context, mode, _) => MaterialApp(
        title: 'Treinaê',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: mode,
        initialRoute: '/',
        routes: _routes,
      ),
    );
  }
}