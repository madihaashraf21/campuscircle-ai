import 'package:flutter/material.dart';
import '../../core/placeholder_screen.dart';

final Map<String, WidgetBuilder> authQuizRoutes = {
  '/login': (context) => const PlaceholderScreen('Login'),
  '/register': (context) => const PlaceholderScreen('Register'),
  '/quiz-input': (context) => const PlaceholderScreen('AI Quiz Input'),
  '/quiz': (context) => const PlaceholderScreen('Quiz'),
  '/quiz-result': (context) => const PlaceholderScreen('Quiz Result'),
  '/quiz-history': (context) => const PlaceholderScreen('Quiz History'),
};