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
}
