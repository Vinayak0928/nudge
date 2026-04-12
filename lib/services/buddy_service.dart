import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'taste_service.dart';
import 'weather_service.dart';

class BuddyService {
  static Future<String> getSuggestion(String timeframe, {String energy = 'Medium'}) async {
    try {
      // 1. Get taste + weather context
      final tasteSummary = await TasteService.getProfileSummary();
      final weather = await WeatherService.getCurrentWeather();
      final weatherStr = weather?.toPromptString() ?? 'Weather unavailable';

      // 2. Build prompt
      final prompt = """
Suggest ONE specific activity the user can do $timeframe.

About this user:
- $tasteSummary
- $weatherStr
- Energy Level: $energy

Rules:
- The user feels "$energy" energy. Adjust the intensity of the activity appropriately (Low = cozy/relaxing, High = intense/active).
- Suggest exactly ONE activity. Not a list.
- Be specific (e.g. "Try bouldering at your local climbing gym" not just "exercise").
- Keep it to 2-3 sentences max.
- Factor in weather — avoid outdoor suggestions if it's raining or too hot.
- Sound like a friend who knows you well, not a generic assistant.
- End with one short practical tip to get started today.
""";

      // 3. Call Groq
      final key = dotenv.env['GROQ_API_KEY'] ?? '';
      if (key.isEmpty) {
        return 'No GROQ_API_KEY found. Please add it to your .env file.';
      }

      final response = await http
          .post(
            Uri.parse('https://api.groq.com/openai/v1/chat/completions'),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $key',
            },
            body: jsonEncode({
              'model': 'llama-3.3-70b-versatile',
              'max_tokens': 300,
              'temperature': 0.8,
              'messages': [
                {
                  'role': 'system',
                  'content':
                      'You are Buddy, a warm activity advisor. Be concise, specific, and encouraging.',
                },
                {'role': 'user', 'content': prompt},
              ],
            }),
          )
          .timeout(const Duration(seconds: 15));

      // 4. Parse response
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['choices'][0]['message']['content'] as String;
      }

      final err = jsonDecode(response.body);
      return 'API error ${response.statusCode}: ${err['error']?['message'] ?? response.body}';
    } on Exception catch (e) {
      return 'Connection error: $e\n\nCheck your internet and API key.';
    }
  }
}
