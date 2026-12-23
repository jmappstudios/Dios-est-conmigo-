import 'package:shared_preferences/shared_preferences.dart';

class GameAchievements {
  static int points(SharedPreferences prefs) => prefs.getInt('bibleGamePoints') ?? 0;
  static int count(SharedPreferences prefs) => (prefs.getStringList('bibleGameAwards') ?? []).length;
  static int level(SharedPreferences prefs) => (prefs.getInt('bibleAdventureLevel') ?? 1).clamp(1, 100).toInt();
  static bool finished(SharedPreferences prefs, String source) =>
    (prefs.getStringList('bibleGameAwards') ?? []).contains(source);
  static Future<void> award(SharedPreferences prefs, String source, int points) async {
    final awards = prefs.getStringList('bibleGameAwards') ?? [];
    if (awards.contains(source)) return;
    awards.add(source);
    await prefs.setStringList('bibleGameAwards', awards);
    await prefs.setInt('bibleGamePoints', GameAchievements.points(prefs) + points);
  }
  static Future<void> unlock(SharedPreferences prefs, int completedLevel) async {
    if (completedLevel == level(prefs) && completedLevel < 100) {
      await prefs.setInt('bibleAdventureLevel', completedLevel + 1);
    }
  }
  static String medal(SharedPreferences prefs) {
    final n = count(prefs);
    if (n >= 100) return 'Trofeo de sabiduría';
    if (n >= 30) return 'Medalla de oro';
    if (n >= 10) return 'Medalla de plata';
    return n > 0 ? 'Medalla de bronce' : 'Sin medallas todavía';
  }
}
