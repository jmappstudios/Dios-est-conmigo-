import 'package:dios_contigo/device_media.dart';
import 'package:dios_contigo/games.dart';
import 'package:dios_contigo/game_content.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('A single answer invokes its audio cue', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final played = <MethodCall>[];
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(DeviceMedia.channel, (call) async {
      played.add(call);
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(DeviceMedia.channel, null));
    // Load the real bundled Bible outside the widget test's fake clock.
    await tester.runAsync(() async { await GameCatalogue.load(); });
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: SingleChildScrollView(
      child: GameHub(prefs: prefs, fontSize: 22),
    ))));
    final trivia = find.text('Trivia bíblica');
    await tester.ensureVisible(trivia);
    await tester.runAsync(() async {
      await tester.tap(trivia);
      await Future<void>.delayed(const Duration(milliseconds: 250));
    });
    await tester.pumpAndSettle();
    expect(find.text('Preparando una nueva aventura…'), findsNothing);
    expect(find.textContaining('Pregunta 1 /'), findsOneWidget);
    final firstAnswer = find.byType(OutlinedButton).first;
    await tester.ensureVisible(firstAnswer);
    await tester.tap(firstAnswer);
    await tester.pumpAndSettle();
    expect(played, hasLength(1));
    expect(played.single.method, 'feedback');
    expect(played.single.arguments, isA<bool>());
  });
}
