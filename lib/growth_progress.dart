import 'package:shared_preferences/shared_preferences.dart';

import 'prayers.dart';

class GrowthProgress {
  static const dayGoal = 3;
  static const gameGoal = 3;
  static const _daysKey = 'growthCompletedDays';

  static int weekStart(DateTime date) => localPrayerDay(date) - date.weekday + 1;

  static Set<int> completedDays(SharedPreferences prefs) =>
      (prefs.getStringList(_daysKey) ?? [])
          .map(int.tryParse).whereType<int>().toSet();

  static bool completed(SharedPreferences prefs, DateTime date) =>
      completedDays(prefs).contains(localPrayerDay(date));

  static Future<bool> complete(SharedPreferences prefs, DateTime date) {
    final days = completedDays(prefs)..add(localPrayerDay(date));
    final sorted = days.toList()..sort((a, b) => b.compareTo(a));
    return prefs.setStringList(_daysKey, sorted.take(90).map((day) => '$day').toList());
  }

  static int sessionsThisWeek(SharedPreferences prefs, DateTime date) {
    final start = weekStart(date);
    return completedDays(prefs).where((day) => day >= start && day < start + 7).length;
  }

  static int roundsThisWeek(SharedPreferences prefs, DateTime date) {
    final record = prefs.getStringList('growthGameWeekRecord') ?? [];
    if (record.length != 2 || int.tryParse(record.first) != weekStart(date)) return 0;
    return int.tryParse(record.last) ?? 0;
  }

  static Future<void> recordGameRound(SharedPreferences prefs, DateTime date) async {
    final count = roundsThisWeek(prefs, date);
    try {
      await prefs.setStringList('growthGameWeekRecord', ['${weekStart(date)}', '${count + 1}']);
    } catch (_) {
      // A preference error must not interrupt the completed game.
    }
  }
}
