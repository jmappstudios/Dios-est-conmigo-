import 'package:dios_contigo/prayers.dart';
import 'package:dios_contigo/devotionals.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Each devotional points to a verse in the offline edition', () async {
    final texts = await Future.wait(devotionalReferences.map(loadDevotional));
    expect(texts.map((text) => text.reference).toSet(), hasLength(24));
    expect(texts.every((text) => text.verse.isNotEmpty), isTrue);
  });

  test('Morning and afternoon rotate independently and use different images', () async {
    final date = DateTime(2026, 12, 8);
    final morning = devotionalFor(date, CardMoment.morning);
    final afternoon = devotionalFor(date, CardMoment.afternoon);
    expect(morning, isNot(afternoon));
    expect(morning, isNot(devotionalFor(DateTime(2026, 12, 9), CardMoment.morning)));
    final coverA = await rootBundle.load(CardMoment.morning.asset);
    final coverB = await rootBundle.load(CardMoment.afternoon.asset);
    expect(coverA.lengthInBytes, greaterThan(1000));
    expect(coverB.lengthInBytes, greaterThan(1000));
    expect(coverA.buffer.asUint8List(), isNot(coverB.buffer.asUint8List()));
  });
  test('Each time of day has 1000 unique offline verses before repeating', () async {
    final references = <String>{};
    final verseTexts = <String>{};
    const cycleDays = 1000;
    final firstDay = DateTime(2026, 12, 13);
    for (final moment in CardMoment.values) {
      for (var offset = 0; offset < cycleDays; offset++) {
        final day = DateTime(firstDay.year, firstDay.month, firstDay.day + offset);
        final verse = await loadDevotional(devotionalFor(day, moment));
        final normalized = verse.verse.toLowerCase().replaceAll(
          RegExp(r'[^a-záéíóúüñ0-9]+'),
          ' ',
        ).trim();
        expect(references.add(verse.reference), isTrue, reason: verse.reference);
        expect(verseTexts.add(normalized), isTrue, reason: verse.reference);
      }
      final repeatDay = DateTime(firstDay.year, firstDay.month, firstDay.day + cycleDays);
      expect(devotionalFor(repeatDay, moment), devotionalFor(firstDay, moment));
    }
    expect(verseTexts, hasLength(2000));
  });

  test('Daily reflections and the paper artwork change together at the civil date', () {
    final start = DateTime(2026, 12, 8);
    for (var offset = 0; offset < 14; offset++) {
      final today = DateTime(start.year, start.month, start.day + offset);
      final tomorrow = DateTime(today.year, today.month, today.day + 1);
      expect(reflectionFor(today).isScripture, isFalse);
      expect(reflectionFor(today).verse, isNot(reflectionFor(tomorrow).verse));
      for (final moment in CardMoment.values) {
        expect(devotionalArtFor(today, moment), isNot(devotionalArtFor(tomorrow, moment)));
        expect(devotionalArtFor(today, moment), devotionalArtFor(today.add(const Duration(hours: 12)), moment));
      }
      expect(devotionalArtFor(today, CardMoment.morning), isNot(devotionalArtFor(today, CardMoment.afternoon)));
    }
  });
  test('Daily guided prayers have original text and valid gospel and psalm references', () async {
    final prayers = <String>{};
    for (var day = 8; day <= 10; day++) {
      for (final moment in PrayerMoment.values) {
        final reading = await loadPrayer(moment, DateTime(2026, 12, day));
        expect(reading.meditation, isNotEmpty);
        expect(reading.prayer, endsWith('Amén.'));
        prayers.add(reading.prayer);
        for (final address in [reading.gospel, reading.psalm]) {
          final (reference, text) = await loadPrayerPassage(address);
          expect(reference, isNotEmpty);
          expect(text.split('\n\n'), hasLength(address[3] - address[2] + 1));
        }
      }
    }
    expect(prayers, hasLength(9));
  });
  test(
    'The offline catalogue has three distinct daily prayers per time of day',
    () async {
      final counts = await loadPrayerCounts();
      expect(counts, {for (final moment in PrayerMoment.values) moment: 3});
      for (final moment in PrayerMoment.values) {
        final prayers = <String>[];
        for (var i = 0; i < 4; i++) {
          prayers.add(
            (await loadPrayer(moment, DateTime(2026, 12, 10 + i))).prayer,
          );
        }
        expect(prayers.take(3).toSet(), hasLength(3));
        expect(prayers.last, prayers.first);
      }
    },
  );
}
