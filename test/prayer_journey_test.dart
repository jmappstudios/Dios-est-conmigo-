import 'package:dios_contigo/prayer_journey.dart';
import 'package:dios_contigo/prayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Guided prayer shares each section separately and marks completion from Amén', (tester) async {
    final date = DateTime(2026, 12, 11);
    final reading = await tester.runAsync(() => loadPrayer(PrayerMoment.morning, date));
    final shared = <(String, String)>[];
    var completed = false;
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: SingleChildScrollView(
      child: StatefulBuilder(builder: (context, update) => PrayerJourney(
        moment: PrayerMoment.morning,
        date: date,
        fontSize: 22,
        soundEnabled: false,
        readingsOnly: false,
        completed: completed,
        onAmen: () => update(() => completed = true),
        onShare: (title, text) => shared.add((title, text)),
      )),
    ))));
    // Let asset parsing settle without waiting for timers from image decoding.
    for (var i = 0; i < 10 && find.text('Meditación').evaluate().isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.text('Meditación'), findsOneWidget);
    expect(find.text('Oración'), findsOneWidget);
    for (final title in ['meditación', 'oración']) {
      final button = find.text('Compartir $title');
      await tester.ensureVisible(button);
      await tester.tap(button);
    }
    expect(shared, [
      ('Meditación', reading!.meditation),
      ('Oración', reading.prayer),
    ]);
    final amen = find.widgetWithText(FilledButton, 'Amén');
    await tester.ensureVisible(amen);
    await tester.tap(amen);
    await tester.pump();
    expect(find.text('Oración completada'), findsOneWidget);
  });
}
