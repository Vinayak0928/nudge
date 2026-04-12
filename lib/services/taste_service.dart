import 'package:shared_preferences/shared_preferences.dart';

class TasteService {
  static const String _prefix = 'taste_';
  static const String _swipeCountKey = 'swipe_count';

  // Save a swipe result and update category score
  static Future<void> recordSwipe(String category, String action) async {
    final prefs = await SharedPreferences.getInstance();

    double points = switch (action) {
      'like' => 1.0,
      'superlike' => 3.0,
      _ => 0.0, // skip
    };

    if (points > 0) {
      final key = '$_prefix$category';
      final current = prefs.getDouble(key) ?? 0.0;
      await prefs.setDouble(key, current + points);
    }

    // Track total swipes so Buddy knows how much data it has
    final count = prefs.getInt(_swipeCountKey) ?? 0;
    await prefs.setInt(_swipeCountKey, count + 1);
  }

  // Get full taste profile as a readable map
  static Future<Map<String, double>> getTasteProfile() async {
    final prefs = await SharedPreferences.getInstance();
    final Map<String, double> profile = {};

    for (final key in prefs.getKeys()) {
      if (key.startsWith(_prefix)) {
        final category = key.replaceFirst(_prefix, '');
        profile[category] = prefs.getDouble(key) ?? 0.0;
      }
    }

    // Sort by score descending so top interests come first
    final sorted = Map.fromEntries(
      profile.entries.toList()..sort((a, b) => b.value.compareTo(a.value)),
    );

    return sorted;
  }

  // Format profile as a string for Buddy AI prompt
  static Future<String> getProfileSummary() async {
    final profile = await getTasteProfile();
    final count = await getSwipeCount();

    if (profile.isEmpty) {
      return 'No swipes yet — suggest something popular and fun.';
    }

    final topInterests = profile.entries
        .take(4)
        .map((e) => '${e.key} (score: ${e.value.toStringAsFixed(1)})')
        .join(', ');

    return 'User has swiped $count times. '
        'Top interests: $topInterests.';
  }

  static Future<int> getSwipeCount() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_swipeCountKey) ?? 0;
  }

  // Clear all taste data (useful for testing)
  static Future<void> clearProfile() async {
    final prefs = await SharedPreferences.getInstance();
    final keys = prefs.getKeys().where((k) => k.startsWith(_prefix)).toList();
    for (final key in keys) {
      await prefs.remove(key);
    }
    await prefs.remove(_swipeCountKey);
  }
}
