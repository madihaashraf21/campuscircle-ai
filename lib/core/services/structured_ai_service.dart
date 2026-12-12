import 'dart:convert';
import 'package:http/http.dart' as http;

typedef JsonMap = Map<String, dynamic>;

class GroundedQuizQuestion {
  final String question;
  final List<String> options;
  final int correctIndex;
  final String difficulty;
  final String explanation;
  final String exactQuote;

  const GroundedQuizQuestion({
    required this.question,
    required this.options,
    required this.correctIndex,
    required this.difficulty,
    required this.explanation,
    required this.exactQuote,
  });

  factory GroundedQuizQuestion.fromJson(JsonMap json) {
    return GroundedQuizQuestion(
      question: (json['question'] ?? '') as String,
      options: List<String>.from(json['options'] ?? const []),
      correctIndex: (json['correctIndex'] ?? 0) as int,
      difficulty: (json['difficulty'] ?? 'Medium') as String,
      explanation: (json['explanation'] ?? '') as String,
      exactQuote: (json['exactQuote'] ?? '') as String,
    );
  }
}

class StructuredStudySummary {
  final String title;
  final List<String> keyTakeaways;
  final Map<String, String> examDefinitions;
  final List<String> vivaQuestions;

  const StructuredStudySummary({
    required this.title,
    required this.keyTakeaways,
    required this.examDefinitions,
    required this.vivaQuestions,
  });

  factory StructuredStudySummary.fromJson(JsonMap json) {
    final rawDefs = (json['examDefinitions'] as JsonMap?) ?? {};
    return StructuredStudySummary(
      title: (json['title'] ?? 'Study Summary') as String,
      keyTakeaways: List<String>.from(json['keyTakeaways'] ?? const []),
      examDefinitions: rawDefs.map((k, v) => MapEntry(k, v.toString())),
      vivaQuestions: List<String>.from(json['vivaQuestions'] ?? const []),
    );
  }
}

class StructuredAiService {
  static const String _apiKey = String.fromEnvironment('GEMINI_API_KEY');
  static const String _model = 'gemini-2.5-flash';

  Uri get _endpoint => Uri.parse(
        'https://generativelanguage.googleapis.com/v1beta/models/$_model:generateContent?key=$_apiKey',
      );

  Future<JsonMap> _postJsonPrompt(String prompt) async {
    if (_apiKey.isEmpty) {
      throw StateError(
        'Missing GEMINI_API_KEY. Run with --dart-define-from-file=env.json',
      );
    }

    final response = await http.post(
      _endpoint,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'contents': [
          {
            'parts': [
              {'text': prompt}
            ]
          }
        ],
        'generationConfig': {
          'temperature': 0.3,
          'responseMimeType': 'application/json',
        },
      }),
    );

    if (response.statusCode != 200) {
      throw Exception('Gemini API Error (${response.statusCode}): ${response.body}');
    }

    final decoded = jsonDecode(response.body) as JsonMap;
    final rawText =
        decoded['candidates']?[0]?['content']?['parts']?[0]?['text'] as String?;
    if (rawText == null || rawText.trim().isEmpty) {
      throw const FormatException('Empty response from Gemini.');
    }

    return jsonDecode(rawText) as JsonMap;
  }

  Future<List<GroundedQuizQuestion>> generateGroundedQuiz({
    required String studyMaterial,
    String? focusWeakTopic,
    int questionCount = 5,
  }) async {
    final focusInstruction = (focusWeakTopic != null && focusWeakTopic.isNotEmpty)
        ? 'Focus specifically on remedying student weaknesses in: "$focusWeakTopic".'
        : 'Cover the core concepts evenly.';

    final prompt = '''
You are a university computer science professor creating a strictly grounded quiz.
$focusInstruction
Generate $questionCount multiple-choice questions based ONLY on the provided study material.

Return ONLY valid JSON matching this exact schema:
{
  "questions": [
    {
      "question": "Clear academic question",
      "options": ["Option A", "Option B", "Option C", "Option D"],
      "correctIndex": 0,
      "difficulty": "Easy | Medium | Hard",
      "explanation": "Concise step-by-step reason why the answer is correct",
      "exactQuote": "Short verbatim quote from the study material supporting this answer"
    }
  ]
}

Study Material:
$studyMaterial
''';

    final jsonMap = await _postJsonPrompt(prompt);
    final list = (jsonMap['questions'] as List<dynamic>?) ?? [];
    return list
        .map((item) => GroundedQuizQuestion.fromJson(item as JsonMap))
        .toList();
  }

  Future<StructuredStudySummary> generateStructuredSummary({
    required String studyMaterial,
  }) async {
    final prompt = '''
Analyze the following university lecture notes and produce an exam-oriented study guide.

Return ONLY valid JSON matching this exact schema:
{
  "title": "Concise topic title",
  "keyTakeaways": ["Bullet 1", "Bullet 2", "Bullet 3"],
  "examDefinitions": {
    "Term 1": "Clear textbook definition",
    "Term 2": "Clear textbook definition"
  },
  "vivaQuestions": [
    "Likely oral viva question 1",
    "Likely oral viva question 2",
    "Likely oral viva question 3"
  ]
}

Lecture Notes:
$studyMaterial
''';

    final jsonMap = await _postJsonPrompt(prompt);
    return StructuredStudySummary.fromJson(jsonMap);
  }
}