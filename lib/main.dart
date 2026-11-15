import 'package:flutter/material.dart';
import 'core/app_routes.dart';
import 'core/home_screen.dart';

void main() => runApp(const CampusCircleApp());

class CampusCircleApp extends StatelessWidget {
  const CampusCircleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CampusCircle AI',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: Colors.indigo, useMaterial3: true),
      initialRoute: '/',
      routes: {
        '/': (context) => const HomeScreen(),
        ...appRoutes,
      },
    );
  }
}