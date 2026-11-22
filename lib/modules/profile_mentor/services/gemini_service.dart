import 'dart:async';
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

  // Pehla model fail ho to agla try hoga.
  // "-latest" names hamesha Google ke current model par point karte hain.
  static const _models = [
    'gemini-flash-lite-latest',
    'gemini-flash-latest',
    'gemini-3.5-flash-lite',
    'gemini-3.6-flash',
  ];

  static const _maxNotesLength = 12000;
  static const _timeoutPerModel = Duration(seconds: 25);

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

    var lastError = 'Gemini is busy right now. Please try again in a minute.';

    for (final model in _models) {
      http.Response response;
      try {
        response = await _post(model, prompt);
      } on TimeoutException {
        lastError = 'Gemini is taking too long. Please try again.';
        continue;
      } on http.ClientException {
        throw Exception('No internet connection.');
      }

      final code = response.statusCode;
      if (code == 200) {
        try {
          return _parse(response.body);
        } catch (_) {
          lastError = 'Could not read the summary. Please try again.';
          continue;
        }
      }

      if (code == 401 ||
          code == 403 ||
          (code == 400 && response.body.contains('API key'))) {
        throw Exception(
            'Gemini rejected the API key. Check env.json and restart the app.');
      }
      if (code == 429) {
        lastError =
            'Daily or per-minute limit reached. Wait a minute and try again.';
      } else if (code != 404) {
        lastError = 'Gemini is busy right now (error $code). Please try again.';
      }
      // agla model try karo
    }

    throw Exception(lastError);
  }

  Future<http.Response> _post(String model, String prompt) {
    final url = Uri.parse(
        'https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent');

    return http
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
  }

  SummaryResult _parse(String responseBody) {
    final body = jsonDecode(responseBody) as Map<String, dynamic>;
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