import 'package:flutter/material.dart';
import '../../core/placeholder_screen.dart';
import 'screens/login_screen.dart';
import 'screens/register_screen.dart';

final Map<String, WidgetBuilder> authQuizRoutes = {
  '/login': (context) => const LoginScreen(),
  '/register': (context) => const RegisterScreen(),
  '/quiz-input': (context) => const PlaceholderScreen('AI Quiz Input'),
  '/quiz': (context) => const PlaceholderScreen('Quiz'),
  '/quiz-result': (context) => const PlaceholderScreen('Quiz Result'),
  '/quiz-history': (context) => const PlaceholderScreen('Quiz History'),
};