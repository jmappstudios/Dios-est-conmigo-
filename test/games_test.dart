import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:dios_contigo/games.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  test('trivia and verification have enough questions for long rounds',()async{
    for(final mode in [0,1]){
      final pool=await questionsFor(mode,Random(42));
      expect(pool.length,greaterThanOrEqualTo(50));
      final first=selectRound(pool,{},25,Random(5));
      final used=first.map((q)=>q.id).toSet();
      final second=selectRound(pool,used,25,Random(6));
      expect(second.length,25);
      expect(used.intersection(second.map((q)=>q.id).toSet()),isEmpty);
      expect(first.map((q)=>q.id).toSet().length,25);
      for(final q in pool){expect(q.correct,inInclusiveRange(0,q.options.length-1));expect(q.options.toSet().length,q.options.length);}
    }
  });
  test('offline Bible generates hundreds of unique playable questions',() async{
    for(final mode in [2,3]){
      final pool=await questionsFor(mode,Random(42));
      expect(pool.length,greaterThan(800));
      final first=selectRound(pool,{},40,Random(1));
      final second=selectRound(pool,first.map((q)=>q.id).toSet(),40,Random(2));
      expect(first.length,40);
      expect(second.length,40);
      expect(first.map((q)=>q.id).toSet().intersection(second.map((q)=>q.id).toSet()),isEmpty);
      for(final q in pool){expect(q.options.length,4);expect(q.options.toSet().length,4);expect(q.correct,inInclusiveRange(0,3));}
    }
  });
  test('New canonical order mode supports a full round in both difficulties', () async {
    for (final advanced in [false, true]) {
      final pool = await questionsFor(4, Random(42), advanced: advanced);
      expect(pool.map((q) => q.id).toSet().length, pool.length);
      final played = pool.skip(5).map((q) => q.id).toSet();
      final round = selectRound(pool, played, 40, Random(4));
      expect(round.take(5).every((question) => !played.contains(question.id)), isTrue);
      expect(round.skip(5).every((question) => played.contains(question.id)), isTrue);
      for (final question in pool) {
        expect(question.options, hasLength(4));
        final ordered = question.reference.split(' → ');
        expect(question.options[question.correct], question.prompt.contains('primero') ? ordered.first : ordered.last);
      }
    }
  });
  test('Levels preserve the correct answer when reducing choices', () async {
    final pool = await questionsFor(0, Random(92));
    for (final level in GameLevel.values) {
      final prepared = level.prepare(pool, Random(2));
      for (var i = 0; i < pool.length; i++) {
        expect(prepared[i].options, hasLength(level.choices));
        expect(prepared[i].options[prepared[i].correct], pool[i].options[pool[i].correct]);
      }
    }
    expect(GameLevel.inicial.passed(9, 15), isTrue);
    expect(GameLevel.maestro.passed(13, 15), isFalse);
    expect(GameLevel.maestro.passed(14, 15), isTrue);
  });
}
