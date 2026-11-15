import 'package:flutter/material.dart';
import 'app_routes.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final names = appRoutes.keys.toList();
    return Scaffold(
      appBar: AppBar(title: const Text('CampusCircle AI')),
      body: ListView(
        children: [
          for (final name in names)
            ListTile(
              title: Text(name),
              trailing: const Icon(Icons.arrow_forward_ios, size: 16),
              onTap: () => Navigator.pushNamed(context, name),
            ),
        ],
      ),
    );
  }
}