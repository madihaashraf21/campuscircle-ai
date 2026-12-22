import 'package:flutter/material.dart';
import 'screens/blocked_users_screen.dart';
import 'screens/mentor_details_screen.dart';
import 'screens/mentors_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/requests_screen.dart';
import 'screens/saved_summaries_screen.dart';
import 'screens/summary_input_screen.dart';
import 'screens/summary_screen.dart';

final Map<String, WidgetBuilder> profileMentorRoutes = {
  '/summary-input': (context) => const SummaryInputScreen(),
  '/summary': (context) => const SummaryScreen(),
  '/saved-summaries': (context) => const SavedSummariesScreen(),
  '/profile': (context) => const ProfileScreen(),
  '/mentors': (context) => const MentorsScreen(),
  '/mentor-details': (context) => const MentorDetailsScreen(),
  '/requests': (context) => const RequestsScreen(),
  '/blocked-users': (context) => const BlockedUsersScreen(),
};