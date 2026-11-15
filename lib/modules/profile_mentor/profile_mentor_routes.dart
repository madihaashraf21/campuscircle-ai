import 'package:flutter/material.dart';
import '../../core/placeholder_screen.dart';

final Map<String, WidgetBuilder> profileMentorRoutes = {
  '/summary-input': (context) => const PlaceholderScreen('Notes Input'),
  '/summary': (context) => const PlaceholderScreen('AI Summary'),
  '/saved-summaries': (context) => const PlaceholderScreen('Saved Summaries'),
  '/profile': (context) => const PlaceholderScreen('Student Profile'),
  '/mentors': (context) => const PlaceholderScreen('Senior Students'),
  '/mentor-details': (context) => const PlaceholderScreen('Mentor Details'),
  '/requests': (context) => const PlaceholderScreen('Mentorship Requests'),
};