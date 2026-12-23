import 'package:dios_contigo/devotionals.dart';
import 'package:dios_contigo/heart_prayers.dart';
import 'package:dios_contigo/prayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

String normalized(String text) =>
    text.toLowerCase().replaceAll(RegExp(r'[^a-záéíóúüñ0-9]+'), ' ').trim();

Set<String> substantiveSentences(String text) => text
    .split(RegExp(r'[.!?]+'))
    .map(normalized)
    .where((sentence) => sentence.split(' ').length >= 6)
    .toSet();

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Six independent heart moods contain 365 distinct prayers each', () {
    final allPrayers = <String>{};
    final firstDay = DateTime(2027, 12, 20);
    DateTime dateAt(int offset, [int hour = 0]) =>
      DateTime(firstDay.year, firstDay.month, firstDay.day + offset, hour);

    for (final mood in HeartMood.values) {
      final cycle = <String>{};
      for (var offset = 0; offset < heartPrayerCycleDays; offset++) {
        final prayer = heartPrayerFor(mood, dateAt(offset));
        expect(prayer, endsWith('Amén.'));
        expect(cycle.add(normalized(prayer)), isTrue, reason: '$mood, $offset');
        expect(allPrayers.add(normalized(prayer)), isTrue, reason: '$mood, $offset');
        expect(heartPrayerFor(mood, dateAt(offset, 23)), prayer);
      }
      expect(cycle, hasLength(365));
      expect(heartPrayerFor(mood, dateAt(365)), heartPrayerFor(mood, dateAt(0)));
    }
    expect(allPrayers, hasLength(2190));
  });

  test('Heart prayers do not reuse guided morning, afternoon or evening prayers', () async {
    final guided = <String>{};
    final guidedSentences = <String>{};
    final counts = await loadPrayerCounts();
    for (final moment in PrayerMoment.values) {
      expect(counts[moment], 1000);
      for (var offset = 0; offset < counts[moment]!; offset++) {
        final reading = await loadPrayer(moment, DateTime(2026, 12, 22 + offset));
        guided.add(normalized(reading.prayer));
        guidedSentences.addAll(substantiveSentences(reading.prayer));
        guidedSentences.addAll(substantiveSentences(reading.meditation));
      }
    }
    expect(guided, hasLength(3000));
    for (final mood in HeartMood.values) {
      for (var offset = 0; offset < heartPrayerCycleDays; offset++) {
        final text = heartPrayerFor(mood, DateTime(2026, 12, 22 + offset));
        expect(guided, isNot(contains(normalized(text))), reason: text);
        expect(substantiveSentences(text).intersection(guidedSentences),
          isEmpty, reason: text);
      }
    }
  });

  testWidgets('Selected mood displays and shares the same prayer, updated on date change',
      (tester) async {
    HeartMood? selection;
    DevotionalText? shared;
    Widget page(DateTime date) => MaterialApp(home: Scaffold(body:
      SingleChildScrollView(child: StatefulBuilder(builder: (context, update) {
        return HeartPrayerPanel(
          date: date,
          selection: selection,
          onSelected: (value) => update(() => selection = value),
          onShare: (value) => shared = value,
          fontSize: 22,
        );
      })),
    ));
    final today = DateTime(2026, 12, 22, 12);
    final tomorrow = DateTime(2026, 12, 23);
    await tester.pumpWidget(page(today));
    await tester.tap(find.text('Paz'));
    await tester.pumpAndSettle();
    final first = heartPrayerFor(HeartMood.peace, today);
    expect(find.text(first), findsOneWidget);
    await tester.tap(find.text('Compartir oración'));
    expect(shared?.verse, first);
    expect(shared?.reference, 'Paz');
    expect(shared?.isScripture, false);
    await tester.pumpWidget(page(tomorrow));
    final second = heartPrayerFor(HeartMood.peace, tomorrow);
    expect(second, isNot(first));
    expect(find.text(second), findsOneWidget);
    expect(find.text(first), findsNothing);
    await tester.tap(find.text('Compartir oración'));
    expect(shared?.verse, second);
  });
}
