import 'package:dios_contigo/ads.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('three daily rewarded impressions and one reward per source', () async {
    final prefs = await SharedPreferences.getInstance();
    final day = DateTime(2026, 12, 21);
    expect(HintCredits.eligible(prefs, day, 'morning'), isTrue);
    expect(await HintCredits.recordShown(prefs, day), isTrue);
    expect(await HintCredits.grant(prefs, day, 'morning'), isTrue);
    expect(HintCredits.balance(prefs, day), 1);
    expect(HintCredits.eligible(prefs, day, 'morning'), isFalse);
    expect(await HintCredits.grant(prefs, day, 'morning'), isFalse);
    await HintCredits.recordShown(prefs, day);
    await HintCredits.grant(prefs, day, 'night');
    await HintCredits.recordShown(prefs, day);
    expect(HintCredits.shown(prefs, day), 3);
    expect(HintCredits.eligible(prefs, day, 'game'), isFalse);
    expect(await HintCredits.spend(prefs, day), isTrue);
    final tomorrow = DateTime(2026, 12, 22);
    expect(HintCredits.shown(prefs, tomorrow), 0);
    expect(HintCredits.balance(prefs, tomorrow), 1);
    expect(HintCredits.eligible(prefs, tomorrow, 'morning'), isTrue);
    expect(await HintCredits.spend(prefs, tomorrow), isTrue);
    expect(await HintCredits.spend(prefs, tomorrow), isFalse);
  });
}
