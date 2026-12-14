import 'package:dios_contigo/bible.dart';
import 'package:dios_contigo/bible_welcome.dart';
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

  test('The two home daily cycles each have 1000 unique entries', () async {
    DateTime dateFor(int offset) => DateTime(2026, 12, 14 + offset);
    final facts = <String>{};
    final citation = RegExp(r'^(.+) (\d+)(?::(\d+)(?:–(\d+))?)?$');
    final verses = <String>{};
    final references = <String>{};
    for (var day = 0; day < 1000; day++) {
      final date = dateFor(day);
      final (fact, reference) = bibleFactFor(date);
      expect(facts.add(fact), isTrue, reason: reference);
      final match = citation.firstMatch(reference)!;
      final book = await BibleBook.load(bibleBookNames.indexOf(match[1]!));
      final chapter = book.chapters[int.parse(match[2]!) - 1];
      final first = int.parse(match[3] ?? '1');
      final last = int.parse(match[4] ?? match[3] ?? '1');
      expect(first, greaterThanOrEqualTo(1), reason: reference);
      expect(last, inInclusiveRange(first, chapter.length), reason: reference);
      final verse = await loadDevotional(homeVerseFor(date));
      expect(references.add(verse.reference), isTrue, reason: verse.reference);
      expect(verses.add(verse.verse.trim().toLowerCase()), isTrue, reason: verse.reference);
    }
    expect(bibleFactFor(dateFor(1000)), bibleFactFor(dateFor(0)));
    expect(homeVerseFor(dateFor(1000)), homeVerseFor(dateFor(0)));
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
  test('All 3000 guided prayers are unique and each slot repeats after 1000 days', () async {
    final counts = await loadPrayerCounts();
    expect(counts, {for (final moment in PrayerMoment.values) moment: 1000});
    final prayers = <String>{};
    final meditations = <String>{};
    final checkedPassages = <String>{};

    for (final moment in PrayerMoment.values) {
      Future<PrayerReading> readingFor(int offset) =>
          loadPrayer(moment, DateTime(2026, 12, 13 + offset));

      for (var offset = 0; offset < counts[moment]!; offset++) {
        final reading = await readingFor(offset);
        expect(reading.prayer, endsWith('Amén.'));
        expect(prayers.add(reading.prayer), isTrue, reason: '$moment, day $offset');
        expect(meditations.add(reading.meditation), isTrue);
        for (final address in [reading.gospel, reading.psalm]) {
          if (!checkedPassages.add(address.join(':'))) continue;
          final (reference, text) = await loadPrayerPassage(address);
          expect(reference, isNotEmpty);
          expect(text.split('\n\n'), hasLength(address[3] - address[2] + 1));
        }
      }
      expect((await readingFor(counts[moment]!)).prayer, (await readingFor(0)).prayer);
    }
    expect(prayers, hasLength(3000));
  });
}
