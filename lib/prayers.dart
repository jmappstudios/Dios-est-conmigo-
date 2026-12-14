import 'dart:convert';

import 'package:flutter/services.dart';

import 'bible.dart';

enum PrayerMoment {
  morning('Oración de la mañana', 'amanecer'),
  evening('Oración nocturna', 'noche'),
  afternoon('Oración de la tarde', 'tarde');

  const PrayerMoment(this.title, this.cover);
  final String title, cover;

  String get imageAsset => 'assets/devotional/$cover.jpg';

  static PrayerMoment forTime(DateTime local) {
    if (local.hour < 12) return morning;
    return local.hour < 19 ? afternoon : evening;
  }
}

int localPrayerDay(DateTime date) =>
    DateTime.utc(date.year, date.month, date.day).millisecondsSinceEpoch ~/
    86400000;

class PrayerReading {
  const PrayerReading(this.meditation, this.prayer, this.gospel, this.psalm);

  final String meditation, prayer;
  final List<int> gospel, psalm;
}

Future<Map<String, dynamic>> _prayerData() => rootBundle.loadStructuredData(
  'assets/prayers.json',
  (source) async => jsonDecode(source) as Map<String, dynamic>,
);

Future<Map<PrayerMoment, int>> loadPrayerCounts() async {
  final data = await _prayerData();
  return {
    for (final moment in PrayerMoment.values)
      moment: (data[moment.name] as List).length,
  };
}

Future<PrayerReading> loadPrayer(PrayerMoment moment, DateTime date) async {
  final data = await _prayerData();
  final readings = data[moment.name] as List<dynamic>;
  final row =
      readings[localPrayerDay(date) % readings.length] as Map<String, dynamic>;
  return PrayerReading(
    row['meditation'] as String,
    row['prayer'] as String,
    (row['gospel'] as List<dynamic>).cast<int>(),
    (row['psalm'] as List<dynamic>).cast<int>(),
  );
}

Future<(String, String)> loadPrayerPassage(List<int> address) async {
  final [bookIndex, chapter, first, last] = address;
  final book = await BibleBook.load(bookIndex);
  final verses = book.chapters[chapter - 1].where(
    (verse) => verse.number >= first && verse.number <= last,
  );
  final numbers = first == last ? '$first' : '$first–$last';
  return (
    '${book.name} $chapter:$numbers',
    verses.map((verse) => verse.text).join('\n\n'),
  );
}
