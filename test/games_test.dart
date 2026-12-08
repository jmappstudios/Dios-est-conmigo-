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
}
