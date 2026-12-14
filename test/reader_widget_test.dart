import 'dart:convert';

import 'package:dios_contigo/bible.dart';
import 'package:dios_contigo/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('Small screen with large text keeps reader controls accessible and saves chapter', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 568);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    SharedPreferences.setMockInitialValues({'readerBook': 42, 'readerChapter': 2, 'fontSize': 36.0});
    final prefs = await SharedPreferences.getInstance();
    final semantics = tester.ensureSemantics();
    final calls = <MethodCall>[];
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(VerseAudio.channel, (call) async {
      calls.add(call);
      if (call.method == 'speak') throw PlatformException(code: 'NO_VOICE', message: 'Descarga una voz en español.');
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(VerseAudio.channel, null));
    // Use a small fixture so this widget check runs inside Flutter's fake clock.
    final json = jsonEncode({
      'name': 'Juan',
      'chapters': List.generate(4, (i) => [[1, 'Texto de prueba ${i + 1}']]),
    });
    final data = ByteData.sublistView(Uint8List.fromList(utf8.encode(json)));
    messenger.setMockMessageHandler('flutter/assets', (message) async {
      final path = utf8.decode(message!.buffer.asUint8List());
      if (path == 'AssetManifest.bin') {
        return const StandardMessageCodec().encodeMessage(<String, Object>{});
      }
      if (path.startsWith('assets/devotional/')) {
        return ByteData.sublistView(base64Decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAIAAACQd1PeAAAADElEQVR4nGP4/+ECAAWxAsA4TWIOAAAAAElFTkSuQmCC'));
      }
      return data;
    });
    addTearDown(() {
      rootBundle.clear();
      messenger.setMockMessageHandler('flutter/assets', null);
    });
    await tester.pumpWidget(MaterialApp(
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(2)),
        child: child!,
      ),
      home: const DiosContigo(),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(NavigationDestination).at(1));
    await tester.pumpAndSettle();
    expect(find.textContaining('Juan 3'), findsOneWidget);
    expect(tester.getSemantics(find.byTooltip('Capítulo siguiente')).getSemanticsData().tooltip, 'Capítulo siguiente');
    semantics.dispose();
    await tester.tap(find.byTooltip('Escuchar capítulo'));
    await tester.pumpAndSettle();
    expect(calls.any((call) => call.method == 'speak' && (call.arguments['text'] as String).isNotEmpty), isTrue);
    expect(find.text('Descarga una voz en español.'), findsOneWidget);
    await tester.tap(find.byTooltip('Capítulo siguiente'));
    await tester.pumpAndSettle();
    expect(prefs.getInt('readerChapter'), 3);
    await tester.tap(find.byTooltip('Volver a inicio'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(NavigationDestination).at(1));
    await tester.pumpAndSettle();
    expect(find.textContaining('Juan 4'), findsOneWidget);
    expect(tester.takeException(), isNull);

  });
}
