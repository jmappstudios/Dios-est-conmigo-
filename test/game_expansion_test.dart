import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:dios_contigo/game_content.dart';
import 'package:dios_contigo/game_puzzles.dart';
import 'package:dios_contigo/game_achievements.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  test('5,000 distinct source verses and valid questions from all 66 books',()async{
    final data=await GameCatalogue.load();
    expect(data.entries,hasLength(5000));
    expect(data.entries.map((v)=>v.id).toSet(),hasLength(5000));
    expect(data.entries.map((v)=>v.text.toLowerCase()).toSet(),hasLength(5000));
    expect(data.entries.map((v)=>v.book).toSet(),hasLength(66));
    final ids=<String>{};
    for(var mode=0;mode<4;mode++){
      final pool=data.pool(mode,Random(42),advanced:true);
      expect(pool,hasLength(1250));
      for(final q in pool){
        expect(ids.add(q.id),isTrue);
        expect(q.options.toSet(),hasLength(mode==1?2:4));
        expect(q.correct,inInclusiveRange(0,q.options.length-1));
        expect(q.reference,isNotEmpty);
      }
    }
    expect(data.shortVerses.length,greaterThan(365));
  });
  test('365 daily rounds, same day stable, no verse repeats across the annual cycle',()async{
    final data=await GameCatalogue.load();
    final ids=<String>{};
    final start=DateTime(2027,1,1);
    for(var i=0;i<365;i++){
      final d=DateTime(start.year,start.month,start.day+i,7);
      final round=data.daily(d);
      expect(round,hasLength(10));
      final evening=data.daily(DateTime(d.year,d.month,d.day,22));
      expect(round.map((q)=>q.toJson()),evening.map((q)=>q.toJson()));
      for(final q in round){
        final verse=q.id.substring(0,q.id.lastIndexOf('-'));
        expect(ids.add(verse),isTrue);
      }
    }
    expect(ids,hasLength(3650));
  });
  test('100 adventure levels, progressively longer with canonical book coverage',()async{
    final data=await GameCatalogue.load();
    for(var n=1;n<=100;n++){
      final round=data.adventure(n);
      expect(round,hasLength(8+(n-1)~/20));
      expect(round.map((q)=>q.id).toSet(),hasLength(round.length));
      expect(round.every((q)=>q.options.length>=2),isTrue);
    }
    expect(data.adventure(1).first.reference,startsWith('Génesis'));
    expect(data.adventure(100).first.reference,startsWith('Apocalipsis'));
  });
  test('Sopa and crossword generated for 300 boards per game are solvable',(){
    for(var d=0;d<3;d++){
      for(var seed=0;seed<100;seed++){
        for(final board in [WordPuzzle.search(seed,d),WordPuzzle.crossword(seed,d)]){
          expect(board.grid,hasLength(board.size*board.size));
          expect(board.placements.length,greaterThanOrEqualTo(4));
          for(final word in board.placements){
            final cells=word.cells(board.size);
            expect(cells.every((i)=>i>=0&&i<board.grid.length),isTrue);
            expect(cells.map((i)=>board.grid[i]).join(),word.clue.letters);
          }
        }
      }
    }
  });
  test('Points and adventure unlock persist without duplicate awards',()async{
    SharedPreferences.setMockInitialValues({});
    final prefs=await SharedPreferences.getInstance();
    await GameAchievements.award(prefs,'daily-1',150);
    await GameAchievements.award(prefs,'daily-1',150);
    expect(GameAchievements.points(prefs),150);
    expect(GameAchievements.count(prefs),1);
    expect(GameAchievements.level(prefs),1);
    await GameAchievements.unlock(prefs,1);
    expect(GameAchievements.level(prefs),2);
    await GameAchievements.unlock(prefs,1);
    expect(GameAchievements.level(prefs),2);
  });
  testWidgets('Memory round keeps the first revealed card after closing and reopening',(tester)async{
    SharedPreferences.setMockInitialValues({});
    final prefs=await SharedPreferences.getInstance();
    Widget app()=>MaterialApp(home:Scaffold(body:SingleChildScrollView(child:GamePuzzle(
      kind:PuzzleKind.memory,prefs:prefs,difficulty:0,onExit:(){}))));
    await tester.pumpWidget(app());
    final hidden=find.byIcon(Icons.auto_stories_outlined);
    expect(hidden,findsNWidgets(8));
    await tester.tap(hidden.first);
    await tester.pumpAndSettle();
    expect(hidden,findsNWidgets(7));
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    expect(hidden,findsNWidgets(7));
  });
}
