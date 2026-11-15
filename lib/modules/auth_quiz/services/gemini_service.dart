import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/quiz_models.dart';

class GeminiException implements Exception {
  final String message;
  const GeminiException(this.message);
}

class GeminiService {
  static const _apiKey = String.fromEnvironment('GEMINI_API_KEY');
static const _model = 'gemini-3.8-flash';

  static const _maxNotesLength = 12000;

  Future<List<QuizQuestion>> generateQuiz(String notes, {int count = 5}) async {
    if (_apiKey.isEmpty) {
      throw const GeminiException(
          'Gemini API key is missing. Run the app with --dart-define-from-file=env.json');
    }

    final trimmed =
        notes.length > _maxNotesLength ? notes.substring(0, _maxNotesLength) : notes;

    final prompt = '''
You are a quiz generator for university students.
Create exactly $count multiple-choice questions from the study notes below.
Every question must have exactly 4 options and exactly one correct option.
Reply with JSON only, in exactly this format:
{"questions":[{"question":"...","options":["...","...","...","..."],"correctIndex":0}]}
"correctIndex" is the position (0 to 3) of the correct option.

Study notes:
$trimmed
''';

    final uri = Uri.parse(
        'https://generativelanguage.googleapis.com/v1beta/models/$_model:generateContent');

    http.Response response;
    try {
      response = await http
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
                    {'text': prompt}
                  ]
                }
              ],
              'generationConfig': {
                'responseMimeType': 'application/json',
                'temperature': 0.4,
              },
            }),
          )
          .timeout(const Duration(seconds: 60));
    } on TimeoutException {
      throw const GeminiException('The request took too long. Please try again.');
    } on http.ClientException {
      throw const GeminiException('No internet connection.');
    }

    if (response.statusCode == 400 || response.statusCode == 403) {
      throw const GeminiException(
          'Gemini rejected the request. Check that your API key is correct.');
    }
    if (response.statusCode == 429) {
      throw const GeminiException(
          'Too many requests or daily limit reached. Wait a minute and try again.');
    }
    if (response.statusCode != 200) {
      throw GeminiException('Gemini error (${response.statusCode}). Please try again.');
    }

    try {
      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      final candidates = decoded['candidates'] as List?;
      if (candidates == null || candidates.isEmpty) {
        throw const GeminiException(
            'Gemini returned no answer. Try different notes.');
      }
      final parts = (candidates[0]['content']?['parts'] as List?) ?? [];
      var text = parts.map((p) => (p['text'] ?? '').toString()).join();
      text = text.replaceAll(RegExp(r'```json|```'), '').trim();

      final json = jsonDecode(text) as Map<String, dynamic>;
      final questions = (json['questions'] as List)
          .map((q) => QuizQuestion.fromJson(q as Map<String, dynamic>))
          .toList();
      if (questions.isEmpty) {
        throw const GeminiException('No questions were generated. Try longer notes.');
      }
      return questions;
    } on GeminiException {
      rethrow;
    } catch (_) {
      throw const GeminiException(
          'Could not read the quiz from Gemini. Please try again.');
    }
  }
}