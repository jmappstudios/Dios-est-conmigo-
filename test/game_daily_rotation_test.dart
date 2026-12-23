import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:dios_contigo/game_content.dart';
import 'package:dios_contigo/game_schedule.dart';
import 'package:dios_contigo/game_puzzles.dart';
import 'package:dios_contigo/ads.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  test('Each game keeps its daily challenge stable, advances on completion and reserves tomorrow',()async{
    SharedPreferences.setMockInitialValues({});
    final prefs=await SharedPreferences.getInstance();
    final date=DateTime(2027,1,1,8);
    for(final group in ['quiz-0','quiz-1','quiz-2','quiz-3','quiz-4','quiz-5','adventure-1',
      'puzzle-wordSearch','puzzle-memory','puzzle-verseOrder','puzzle-who','puzzle-crossword']){
      final first=CalendarChallenge.current(prefs,group,date);
      expect(first.daily,isTrue);
      expect(CalendarChallenge.current(prefs,group,DateTime(2027,1,1,22)).id,first.id);
      expect(await first.finish(prefs),isTrue);
      expect(await first.finish(prefs),isFalse);
      final extra=CalendarChallenge.current(prefs,group,date);
      expect(extra.ordinal,365);expect(extra.daily,isFalse);
      expect(await extra.finish(prefs),isTrue);
      expect(CalendarChallenge.current(prefs,group,date).ordinal,366);
      final tomorrow=CalendarChallenge.current(prefs,group,DateTime(2027,1,2));
      expect(tomorrow.daily,isTrue);
      expect(tomorrow.ordinal,(first.ordinal+1)%365);
      expect(await tomorrow.finish(prefs),isTrue);
      expect(CalendarChallenge.current(prefs,group,DateTime(2027,1,2)).ordinal,366);
      expect(await extra.finish(prefs),isFalse);
    }
  });
  test('Every question mode has 365 different sets plus disjoint extra rounds',()async{
    final data=await GameCatalogue.load();
    expect(data.dailyEntries.length,greaterThan(18000));
    for(var mode=0;mode<=5;mode++){
      final ids=<String>{};
      for(var day=0;day<395;day++){
        final qs=data.quizChallenge(mode,day,40);
        expect(qs.length,day<365?10:40);
        for(final q in qs){
          expect(ids.add(q.id),isTrue,reason:'Mode $mode, day $day repeated ${q.id}');
          expect(q.options.toSet(),hasLength(q.options.length));
          expect(q.correct,inInclusiveRange(0,q.options.length-1));
        }
      }
    }
    final verseIds=<String>{};
    for(var day=0;day<395;day++){
      final verses=data.verseChallenge(day);
      expect(verses,hasLength(5));
      for(final verse in verses){expect(verseIds.add(verse.id),isTrue);}
    }
  });
  test('365 distinct word sets for every puzzle difficulty, plus 30 extra challenges',(){
    String signature(Iterable<BibleClue> clues)=>(clues.map((clue)=>clue.letters).toList()..sort()).join('|');
    for(var d=0;d<3;d++){
      final search=<String>{}, crossword=<String>{},memory=<String>{},who=<String>{};
      for(var day=0;day<395;day++){
        final a=WordPuzzle.search(day*1009,d,ordinal:day),b=WordPuzzle.calendarCrossword(day,d);
        expect(search.add(signature(a.placements.map((p)=>p.clue))),isTrue);
        expect(crossword.add(signature(b.placements.map((p)=>p.clue))),isTrue);
        expect(memory.add(signature(WordPuzzle.calendarDeck(PuzzleKind.memory,d,day))),isTrue);
        expect(who.add(signature(WordPuzzle.calendarDeck(PuzzleKind.who,d,day))),isTrue);
        for(final board in [a,b]){
          for(final word in board.placements){
            expect(word.cells(board.size).map((i)=>board.grid[i]).join(),word.clue.letters);
          }
        }
      }
    }
  });
  test('Adventure retries use different sets and stay on the corresponding canonical book',()async{
    final data=await GameCatalogue.load();
    for(var n=1;n<=100;n++){
      final one=data.adventure(n,diversification:1);
      final two=data.adventure(n,diversification:2);
      expect(one.first.reference.split(' ').first,two.first.reference.split(' ').first);
      expect(one.map((q)=>q.id).toSet(),isNot(two.map((q)=>q.id).toSet()));
    }
  });
  test('Interstitial impression limit: actual impressions only, three daily and three minute gap',()async{
    SharedPreferences.setMockInitialValues({});
    final prefs=await SharedPreferences.getInstance();
    final now=DateTime(2027,1,1,9);
    expect(GameAdLimit.eligible(prefs,now),isTrue);
    expect(GameAdLimit.count(prefs,now),0);
    await GameAdLimit.record(prefs,now);
    expect(GameAdLimit.eligible(prefs,now.add(const Duration(minutes:2))),isFalse);
    for(final min in [3,6]){
      final t=now.add(Duration(minutes:min));
      expect(GameAdLimit.eligible(prefs,t),isTrue);
      await GameAdLimit.record(prefs,t);
    }
    expect(GameAdLimit.count(prefs,now),3);
    expect(GameAdLimit.eligible(prefs,now.add(const Duration(hours:1))),isFalse);
    expect(GameAdLimit.eligible(prefs,DateTime(2027,1,2,9)),isTrue);
  });
  testWidgets('Winning memory advances the challenge; reopening never shows the won deck',(tester)async{
    SharedPreferences.setMockInitialValues({});
    final prefs=await SharedPreferences.getInstance();
    Widget app()=>MaterialApp(home:Scaffold(body:SingleChildScrollView(child:GamePuzzle(
      kind:PuzzleKind.memory,prefs:prefs,difficulty:0,onExit:(){}))));
    final plan=CalendarChallenge.current(prefs,'puzzle-memory',DateTime.now());
    final seed=plan.ordinal*1009+PuzzleKind.memory.index*37;
    final positions=List.generate(8,(i)=>i)..shuffle(Random(seed+1));
    await tester.pumpWidget(app());
    for(var p=0;p<4;p++){
      for(final index in [positions.indexOf(p*2),positions.indexOf(p*2+1)]){
        final card=find.byType(OutlinedButton).at(index);
        await tester.ensureVisible(card);await tester.tap(card);await tester.pumpAndSettle();
      }
    }
    expect(find.text('¡Desafío completado!'),findsOneWidget);
    expect(CalendarChallenge.current(prefs,'puzzle-memory',DateTime.now()).ordinal,365);
    await tester.pumpWidget(const SizedBox());await tester.pumpWidget(app());await tester.pumpAndSettle();
    expect(find.text('Desafío extra 1'),findsOneWidget);
    expect(find.byIcon(Icons.auto_stories_outlined),findsNWidgets(8));
  });
}
