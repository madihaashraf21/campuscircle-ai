import 'package:flutter/material.dart';
import 'screens/login_screen.dart';
import 'screens/quiz_history_screen.dart';
import 'screens/quiz_input_screen.dart';
import 'screens/quiz_result_screen.dart';
import 'screens/quiz_screen.dart';
import 'screens/register_screen.dart';

final Map<String, WidgetBuilder> authQuizRoutes = {
  '/login': (context) => const LoginScreen(),
  '/register': (context) => const RegisterScreen(),
  '/quiz-input': (context) => const QuizInputScreen(),
  '/quiz': (context) => const QuizScreen(),
  '/quiz-result': (context) => const QuizResultScreen(),
  '/quiz-history': (context) => const QuizHistoryScreen(),
};