import 'package:dios_contigo/main.dart';
import 'package:dios_contigo/reminders.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('Dark appearance is restored and can be changed in settings', (tester) async {
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(reminderChannel, (call) async {
      if (call.method == 'status') return {'allowed': false};
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(reminderChannel, null));
    SharedPreferences.setMockInitialValues({'appearance': 'dark'});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(const MaterialApp(home: DiosContigo()));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Continuar al inicio'));
    await tester.tap(find.text('Continuar al inicio'));
    await tester.pumpAndSettle();
    expect(Theme.of(tester.element(find.text('Dios Contigo'))).brightness, Brightness.dark);
    await tester.tap(find.byTooltip('Ajustes y recordatorios'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Oscuro'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Claro').last);
    await tester.pumpAndSettle();
    expect(Theme.of(tester.element(find.text('Ajustes'))).brightness, Brightness.light);
    expect(prefs.getString('appearance'), 'light');
  });
}
