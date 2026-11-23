import 'package:flutter/material.dart';
import 'add_resource_screen.dart';
import 'resource_details_screen.dart';
import 'resources_library_screen.dart';
import 'saved_resources_screen.dart';

final Map<String, WidgetBuilder> resourcesRoutes = {
  '/resources': (context) => const ResourcesLibraryScreen(),
  '/add-resource': (context) => const AddResourceScreen(),
  '/resource-details': (context) => const ResourceDetailsScreen(),
  '/saved-resources': (context) => const SavedResourcesScreen(),
};
