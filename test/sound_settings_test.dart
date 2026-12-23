import 'package:dios_contigo/device_media.dart';
import 'package:dios_contigo/main.dart';
import 'package:dios_contigo/reminders.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('The global sound switch restores and mutes the Android soundtrack', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final sound = <bool>[];
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(DeviceMedia.channel, (call) async {
      if (call.method == 'soundEnabled') sound.add(call.arguments as bool);
      return null;
    });
    messenger.setMockMethodCallHandler(reminderChannel, (call) async {
      if (call.method == 'status') return {'allowed': false};
      return null;
    });
    addTearDown(() {
      messenger.setMockMethodCallHandler(DeviceMedia.channel, null);
      messenger.setMockMethodCallHandler(reminderChannel, null);
    });
    await tester.pumpWidget(const MaterialApp(home: DiosContigo()));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Continuar al inicio'));
    await tester.tap(find.text('Continuar al inicio'));
    await tester.pumpAndSettle();
    expect(sound, [true]);
    await tester.tap(find.byTooltip('Ajustes y recordatorios'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sonidos de la aplicación'));
    await tester.pumpAndSettle();
    expect(sound, [true, false]);
    expect(prefs.getBool('soundEnabled'), isFalse);
  });
}
