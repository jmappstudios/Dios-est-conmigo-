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
  test('Morning, afternoon and evening have different offline prayers', () async {
    final prayers = await loadPrayers();
    expect(prayers.keys, unorderedEquals(PrayerMoment.values));
    expect(prayers.values.toSet(), hasLength(3));
    expect(prayers.values.every((text) => text.endsWith('Amén.')), isTrue);
    expect((await rootBundle.load('assets/devotional/noche.jpg')).lengthInBytes, greaterThan(1000));
  });
}
