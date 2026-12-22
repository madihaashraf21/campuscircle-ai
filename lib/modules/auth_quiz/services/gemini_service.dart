import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../models/quiz_models.dart';

class GeminiException implements Exception {
  final String message;
  const GeminiException(this.message);
}

class GeminiService {
  static const _apiKey = String.fromEnvironment('GEMINI_API_KEY');

  // Tried in this order. If one is missing, busy or out of quota,
  // the next one is used automatically.
  static const _models = [
    'gemini-flash-lite-latest',
    'gemini-flash-latest',
    'gemini-3.5-flash-lite',
    'gemini-3.6-flash',
  ];

  static const _maxNotesLength = 12000;
  static const _timeoutPerModel = Duration(seconds: 25);

  Future<List<QuizQuestion>> generateQuiz(String notes, {int count = 5}) async {
    if (_apiKey.isEmpty) {
      throw const GeminiException(
        'Gemini API key is missing. Run the app with --dart-define-from-file=env.json',
      );
    }

    final trimmed = notes.length > _maxNotesLength
        ? notes.substring(0, _maxNotesLength)
        : notes;

    final prompt =
        '''
You are a quiz generator for university students.
Create exactly $count multiple-choice questions from the study notes below.
Every question must have exactly 4 options and exactly one correct option.
Reply with JSON only, in exactly this format:
{"questions":[{"question":"...","options":["...","...","...","..."],"correctIndex":0}]}
"correctIndex" is the position (0 to 3) of the correct option.

Study notes:
$trimmed
''';

    var lastError = 'Gemini is busy right now. Please try again in a minute.';

    for (final model in _models) {
      http.Response response;
      try {
        response = await _post(model, prompt);
      } on TimeoutException {
        debugPrint('Gemini $model -> timeout');
        lastError = 'Gemini is taking too long. Please try again.';
        continue;
      } on http.ClientException {
        throw const GeminiException('No internet connection.');
      }

      if (response.statusCode == 200) {
        try {
          return _parse(response.body).take(count).toList();
        } on GeminiException catch (e) {
          lastError = e.message;
          continue;
        } catch (_) {
          lastError = 'Could not read the quiz from Gemini. Please try again.';
          continue;
        }
      }

      debugPrint('Gemini $model -> ${response.statusCode}: ${response.body}');

      final code = response.statusCode;
      final body = response.body;
      if (code == 401 ||
          code == 403 ||
          (code == 400 && body.contains('API key'))) {
        throw const GeminiException(
          'Gemini rejected the API key. Check env.json and restart the app.',
        );
      }
      if (code == 429) {
        lastError =
            'Daily or per-minute limit reached. Wait a minute and try again.';
      } else if (code == 404) {
        lastError = 'The Gemini model is not available for this key.';
      } else {
        lastError = 'Gemini is busy right now (error $code). Please try again.';
      }
      // try the next model
    }

    throw GeminiException(lastError);
  }

  Future<http.Response> _post(String model, String prompt) {
    final uri = Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent',
    );
    return http
        .post(
          uri,
          headers: {
            'Content-Type': 'application/json',
            'x-goog-api-key': _apiKey,
          },
          body: jsonEncode({
            'contents': [
              {
                'parts': [
                  {'text': prompt},
                ],
              },
            ],
            'generationConfig': {
              'responseMimeType': 'application/json',
              'temperature': 0.4,
            },
          }),
        )
        .timeout(_timeoutPerModel);
  }

  List<QuizQuestion> _parse(String responseBody) {
    final decoded = jsonDecode(responseBody) as Map<String, dynamic>;
    final candidates = decoded['candidates'] as List?;
    if (candidates == null || candidates.isEmpty) {
      throw const GeminiException(
        'Gemini returned no answer. Try different notes.',
      );
    }
    final parts = (candidates[0]['content']?['parts'] as List?) ?? [];
    var text = parts.map((p) => (p['text'] ?? '').toString()).join();
    text = text.replaceAll(RegExp(r'```json|```'), '').trim();

    final json = jsonDecode(text) as Map<String, dynamic>;
    final questions = (json['questions'] as List)
        .map((q) => QuizQuestion.fromJson(q as Map<String, dynamic>))
        .toList();
    if (questions.isEmpty) {
      throw const GeminiException(
        'No questions were generated. Try longer notes.',
      );
    }
    return questions;
  }
}
