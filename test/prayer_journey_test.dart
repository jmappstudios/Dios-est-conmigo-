import 'package:dios_contigo/prayer_journey.dart';
import 'package:dios_contigo/prayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Guided prayer shows the meditation and marks completion from Amén', (tester) async {
    await tester.runAsync(loadPrayerCounts);
    var completed = false;
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: SingleChildScrollView(
      child: StatefulBuilder(builder: (context, update) => PrayerJourney(
        moment: PrayerMoment.morning,
        date: DateTime(2026, 12, 11),
        fontSize: 22,
        soundEnabled: false,
        readingsOnly: false,
        completed: completed,
        onAmen: () => update(() => completed = true),
        onShare: (_) {},
      )),
    ))));
    // Let asset parsing settle without waiting for timers from image decoding.
    for (var i = 0; i < 10 && find.text('Meditación').evaluate().isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.text('Meditación'), findsOneWidget);
    expect(find.text('Oración'), findsOneWidget);
    final amen = find.widgetWithText(FilledButton, 'Amén');
    await tester.ensureVisible(amen);
    await tester.tap(amen);
    await tester.pump();
    expect(find.text('Oración completada'), findsOneWidget);
  });
}
