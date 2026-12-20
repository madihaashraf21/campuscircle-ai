import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'core/app_routes.dart';
import 'core/app_theme.dart';
import 'core/auth_guard.dart';
import 'core/home_screen.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const CampusCircleApp());
}

const _publicRoutes = {'/login', '/register'};

WidgetBuilder _guard(WidgetBuilder builder) =>
    (context) => AuthGuard(child: builder(context));

class CampusCircleApp extends StatelessWidget {
  const CampusCircleApp({super.key});

  @override
  Widget build(BuildContext context) {
    final Map<String, WidgetBuilder> all = {
      '/': (context) => const HomeScreen(),
      ...appRoutes,
    };
    final Map<String, WidgetBuilder> routes = {
      for (final entry in all.entries)
        entry.key:
            _publicRoutes.contains(entry.key) ? entry.value : _guard(entry.value),
    };

    final loggedIn = FirebaseAuth.instance.currentUser != null;
    return MaterialApp(
      title: 'CampusCircle AI',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      // Follows the phone's light / dark setting
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.system,
      initialRoute: loggedIn ? '/' : '/login',
      routes: routes,
    );
  }
}