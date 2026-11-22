import 'dart:convert';
import 'package:http/http.dart' as http;

class SummaryResult {
  final String summary;
  final List<String> keyPoints;

  const SummaryResult({required this.summary, required this.keyPoints});
}

class GeminiService {
  // Key env.json se aati hai. Kabhi code mein na likhna.
  static const String _apiKey = String.fromEnvironment('GEMINI_API_KEY');

  // Pehla model fail ho to agla try hoga (Madiha wale code jaisa).
  static const _models = [
    'gemini-3.7-flash',
    'gemini-3.5-flash-lite',
    'gemini-2.5-flash',
  ];

  static const _maxNotesLength = 12000;
  static const _timeoutPerModel = Duration(seconds: 45);

  Future<SummaryResult> summarize(String notes) async {
    if (_apiKey.isEmpty) {
      throw Exception(
          'Gemini key not found. Run with --dart-define-from-file=env.json');
    }

    final trimmed = notes.length > _maxNotesLength
        ? notes.substring(0, _maxNotesLength)
        : notes;

    final prompt = 'Summarize the following study notes. '
        'Reply with JSON only, no extra text and no markdown fences, '
        'in exactly this format: '
        '{"summary": "short summary paragraph", '
        '"keyPoints": ["point one", "point two", "point three"]}\n\n'
        'Notes:\n$trimmed';

    Object? lastError;
    for (final model in _models) {
      try {
        return await _callModel(model, prompt);
      } catch (e) {
        lastError = e;
      }
    }
    throw Exception('All models failed. Last error: $lastError');
  }

  Future<SummaryResult> _callModel(String model, String prompt) async {
    final url = Uri.parse(
        'https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent');

    final response = await http
        .post(
          url,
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
            ]
          }),
        )
        .timeout(_timeoutPerModel);

    if (response.statusCode != 200) {
      throw Exception('$model error ${response.statusCode}');
    }

    final body = jsonDecode(response.body) as Map<String, dynamic>;
    final text =
        body['candidates'][0]['content']['parts'][0]['text'] as String;

    final cleaned =
        text.replaceAll('```json', '').replaceAll('```', '').trim();
    final data = jsonDecode(cleaned) as Map<String, dynamic>;

    return SummaryResult(
      summary: data['summary'] as String? ?? '',
      keyPoints: List<String>.from(data['keyPoints'] ?? []),
    );
  }
}