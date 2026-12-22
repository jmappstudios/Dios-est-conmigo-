import 'package:dios_contigo/bible.dart';
import 'package:dios_contigo/daily_growth.dart';
import 'package:dios_contigo/devotionals.dart';
import 'package:dios_contigo/growth_progress.dart';
import 'package:dios_contigo/prayer_journal.dart';
import 'package:dios_contigo/prayers.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('daily plan counts each civil day once and weekly goals reset on Monday', () async {
    final prefs = await SharedPreferences.getInstance();
    final monday = DateTime(2026, 12, 21);
    final sunday = DateTime(2026, 12, 27);
    final nextMonday = DateTime(2026, 12, 28);
    expect(GrowthProgress.completed(prefs, monday), isFalse);
    expect(await GrowthProgress.complete(prefs, monday), isTrue);
    await GrowthProgress.complete(prefs, DateTime(2026, 12, 21, 23));
    await GrowthProgress.complete(prefs, sunday);
    expect(GrowthProgress.completed(prefs, monday), isTrue);
    expect(GrowthProgress.sessionsThisWeek(prefs, sunday), 2);
    expect(GrowthProgress.sessionsThisWeek(prefs, nextMonday), 0);
    await GrowthProgress.recordGameRound(prefs, monday);
    await GrowthProgress.recordGameRound(prefs, sunday);
    expect(GrowthProgress.roundsThisWeek(prefs, sunday), 2);
    expect(GrowthProgress.roundsThisWeek(prefs, nextMonday), 0);
    await GrowthProgress.recordGameRound(prefs, nextMonday);
    expect(GrowthProgress.roundsThisWeek(prefs, nextMonday), 1);
  });

  test('daily verse, meditation and prayer load from bundled assets', () async {
    final date = DateTime(2026, 12, 21);
    final verse = await loadDevotional(homeVerseFor(date));
    final reading = await loadPrayer(PrayerMoment.morning, date);
    expect(verse.verse, isNotEmpty);
    expect(reading.meditation, isNotEmpty);
    expect(reading.prayer, isNotEmpty);
  });

  test('every topical reference contains each requested verse offline', () async {
    expect(scriptureTopics.length, 7);
    for (final topic in scriptureTopics.entries) {
      final passages = await loadTopic(topic.key);
      expect(passages.length, topic.value.length);
      for (var i = 0; i < topic.value.length; i++) {
        final [bookIndex, chapter, first, last] = topic.value[i];
        final book = await BibleBook.load(bookIndex);
        final verses = book.chapters[chapter - 1].where((v) => v.number >= first && v.number <= last).toList();
        expect(verses.map((v) => v.number), List.generate(last - first + 1, (i) => first + i),
          reason: '${topic.key}: ${passages[i].$1}');
        expect(passages[i].$2, verses.map((v) => v.text).join('\n\n'));
        expect(passages[i].$2, isNotEmpty);
      }
    }
  });

  test('journal saves, edits and removes device-local notes', () async {
    final prefs = await SharedPreferences.getInstance();
    final date = DateTime(2026, 12, 21, 9);
    final original = JournalEntry(id: '1', date: date, title: 'Gratitud', text: 'Gracias por este día.');
    expect(JournalStore.read(prefs), isEmpty);
    expect(await JournalStore.write(prefs, [original]), isTrue);
    final saved = JournalStore.read(prefs).single;
    expect(saved.id, '1');
    expect(saved.date, date);
    expect(saved.title, original.title);
    expect(saved.text, original.text);
    final edited = JournalEntry(id: saved.id, date: saved.date, title: '', text: 'Nueva reflexión.');
    expect(await JournalStore.write(prefs, [edited]), isTrue);
    expect(JournalStore.read(prefs).single.text, edited.text);
    expect(await JournalStore.write(prefs, []), isTrue);
    expect(JournalStore.read(prefs), isEmpty);
  });
}
