import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dios_contigo/games.dart';

void main() {
  testWidgets('Game scores one answer and advances', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: PracticeGame(questions: trueFalse, fontSize: 20))));
    await tester.tap(find.text('Verdadero'));
    await tester.pump();
    expect(find.text('¡Muy bien!'), findsOneWidget);
    expect(find.textContaining('1 aciertos'), findsOneWidget);
    await tester.tap(find.text('Continuar'));
    await tester.pump();
    expect(find.textContaining('Pregunta 2'), findsOneWidget);
  });
}
