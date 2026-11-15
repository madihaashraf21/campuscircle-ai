import 'package:flutter/material.dart';
import '../modules/auth_quiz/auth_quiz_routes.dart';
import '../modules/profile_mentor/profile_mentor_routes.dart';
import '../modules/resources/resources_routes.dart';

final Map<String, WidgetBuilder> appRoutes = {
  ...authQuizRoutes,
  ...profileMentorRoutes,
  ...resourcesRoutes,
};