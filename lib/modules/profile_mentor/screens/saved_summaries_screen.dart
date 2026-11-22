import 'package:flutter/material.dart';

class SavedSummariesScreen extends StatelessWidget {
  const SavedSummariesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    const items = [
      ('Flutter Widgets', 'Widgets are the building blocks of a Flutter UI.'),
      ('Dart Basics', 'Dart is a typed language with classes and null safety.'),
      ('Firebase Intro', 'Firebase gives authentication and a cloud database.'),
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('Saved Summaries')),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: items.length,
        itemBuilder: (context, i) {
          return Card(
            child: ExpansionTile(
              title: Text(items[i].$1),
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(items[i].$2),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}