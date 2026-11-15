import 'package:flutter/material.dart';
import '../../core/placeholder_screen.dart';

final Map<String, WidgetBuilder> resourcesRoutes = {
  '/resources': (context) => const PlaceholderScreen('Study Resources'),
  '/add-resource': (context) => const PlaceholderScreen('Add Resource'),
  '/resource-details': (context) => const PlaceholderScreen('Resource Details'),
  '/saved-resources': (context) => const PlaceholderScreen('Saved Resources'),
};