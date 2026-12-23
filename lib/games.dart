import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'bible.dart';
import 'device_media.dart';
import 'growth_progress.dart';
import 'ads.dart';

import 'game_content.dart';
import 'game_puzzles.dart';
import 'game_achievements.dart';
import 'game_schedule.dart';
import 'dart:convert';
export 'game_content.dart' show PracticeQuestion;

const facts = <(String,String,String,String,String,String)>[
 ('¿Quién construyó el arca?','Noé','Moisés','Abraham','Isaac','Génesis 6:14'),
 ('¿Dónde nació Jesús?','Belén','Nazaret','Jericó','Roma','Mateo 2:1'),
 ('¿Quién venció a Goliat?','David','Saúl','Samuel','Josué','1 Samuel 17:50'),
 ('¿Cuántos apóstoles escogió Jesús?','12','7','10','15','Lucas 6:13'),
 ('¿Quién fue arrojado al foso de los leones?','Daniel','Elías','José','Pedro','Daniel 6:16'),
 ('¿Quién recibió las tablas del testimonio?','Moisés','Aarón','David','Salomón','Éxodo 31:18'),
 ('¿Quién bautizó a Jesús?','Juan el Bautista','Pedro','Pablo','Andrés','Mateo 3:13–17'),
 ('¿Quién interpretó los sueños de Faraón?','José','Isaac','Jacob','Aarón','Génesis 41:25'),
 ('¿Quién fue tragado por un gran pez?','Jonás','Amós','Judas','Pedro','Jonás 1:17'),
 ('¿Quién pidió sabiduría a Dios?','Salomón','Saúl','Acab','Herodes','1 Reyes 3:9'),
 ('¿Quién fue la madre de Samuel?','Ana','Rut','Sara','Marta','1 Samuel 1:20'),
 ('¿Quién fue la esposa de Abraham?','Sara','Rebeca','Raquel','Lea','Génesis 17:15'),
 ('¿Quién fue la esposa de Isaac?','Rebeca','Sara','Ester','Rut','Génesis 24:67'),
 ('¿Quién fue el hermano de Moisés?','Aarón','Josué','Caleb','Samuel','Éxodo 4:14'),
 ('¿Quién sucedió a Moisés como líder?','Josué','Caleb','Aarón','David','Josué 1:1–2'),
 ('¿Quién recibió una túnica especial de su padre?','José','Benjamín','Moisés','Isaac','Génesis 37:3'),
 ('¿Quién fue la suegra de Rut?','Noemí','Ester','Sara','Débora','Rut 1:14'),
 ('¿Quién negó conocer a Jesús tres veces?','Pedro','Juan','Tomás','Felipe','Mateo 26:75'),
 ('¿Quién dudó hasta ver las heridas de Jesús?','Tomás','Pedro','Pablo','Marcos','Juan 20:25–28'),
 ('¿Quién subió a un árbol para ver a Jesús?','Zaqueo','Nicodemo','Lázaro','Bartimeo','Lucas 19:4'),
 ('¿A quién resucitó Jesús después de cuatro días en el sepulcro?','Lázaro','Esteban','Jairo','Simón','Juan 11:39–44'),
 ('¿Dónde convirtió Jesús agua en vino?','Caná','Belén','Jerusalén','Jericó','Juan 2:1–11'),
 ('¿Quién fue llevado al cielo en un torbellino?','Elías','Eliseo','Isaías','Jeremías','2 Reyes 2:11'),
 ('¿Quién fue el primer rey de Israel?','Saúl','David','Salomón','Josías','1 Samuel 10:24'),
 ('¿Quién recibió el nombre Israel?','Jacob','Isaac','José','Abraham','Génesis 32:28'),
 ('¿Quién mató a Abel?','Caín','Set','Noé','Enoc','Génesis 4:8'),
 ('¿Quién fue el padre de Juan el Bautista?','Zacarías','José','Simeón','Elí','Lucas 1:13'),
 ('¿Quién fue la madre de Juan el Bautista?','Elisabet','María','Ana','Marta','Lucas 1:57–60'),
 ('¿Quién fue la madre de Jesús?','María','Marta','Elisabet','Ana','Lucas 1:30–31'),
 ('¿Quién ayudó a Jesús a llevar la cruz?','Simón de Cirene','Pedro','Pilato','Tomás','Lucas 23:26'),
 ('¿Qué oficio tenía Pedro antes de seguir a Jesús?','Pescador','Carpintero','Médico','Soldado','Mateo 4:18'),
 ('¿Quién fue escogido para sustituir a Judas?','Matías','Bernabé','Timoteo','Silas','Hechos 1:26'),
 ('¿Quién acompañó a Pablo cuando cantaron en prisión?','Silas','Pedro','Marcos','Lucas','Hechos 16:25'),
 ('¿Quién escribió a Timoteo llamándose apóstol de Jesucristo?','Pablo','Pedro','Juan','Santiago','1 Timoteo 1:1–2'),
 ('¿En qué isla estaba Juan al recibir la revelación?','Patmos','Creta','Malta','Chipre','Apocalipsis 1:9'),
 ('¿Quién fue la reina que intercedió por su pueblo?','Ester','Rut','Débora','Ana','Ester 7:3–4'),
 ('¿Quién pidió a Pilato el cuerpo de Jesús?','José de Arimatea','Nicodemo','Pedro','Herodes','Mateo 27:57–58'),
 ('¿Quién era el hermano de Marta y María?','Lázaro','Felipe','Andrés','Juan','Juan 11:1–2'),
 ('¿Quién fue el padre de Salomón?','David','Saúl','Samuel','Isaí','2 Samuel 12:24'),
 ('¿Quién condujo a Israel a través del mar?','Moisés','Josué','Aarón','Caleb','Éxodo 14:21–22'),
 ('¿Quién fue alimentado por cuervos?','Elías','Eliseo','Daniel','Jonás','1 Reyes 17:4–6'),
 ('¿Qué ciudad rodearon los israelitas antes de caer sus muros?','Jericó','Betel','Hebrón','Gaza','Josué 6:20'),
 ('¿Qué recibió Sansón de un león muerto?','Miel','Agua','Aceite','Vino','Jueces 14:8–9'),
 ('¿Quién vio una zarza ardiente?','Moisés','Isaac','Jacob','José','Éxodo 3:2–4'),
 ('¿Quién tuvo un sueño con una escalera?','Jacob','José','Noé','Abraham','Génesis 28:12'),
 ('¿Quién fue enviado a Nínive?','Jonás','Joel','Abdías','Daniel','Jonás 3:2'),
 ('¿Quién fue la profetisa que juzgaba a Israel?','Débora','Ester','Rut','Noemí','Jueces 4:4'),
 ('¿Quién dio a luz a Isaac?','Sara','Rebeca','Raquel','Lea','Génesis 21:2–3'),
 ('¿Quién crio a Ester como hija?','Mardoqueo','Amán','Esdras','Nehemías','Ester 2:7'),
 ('¿Quién era el recaudador de impuestos llamado por Jesús?','Mateo','Andrés','Felipe','Tomás','Mateo 9:9'),
 ('¿Qué nombre recibió el lugar donde Jacob soñó con una escalera?','Betel','Siquem','Galaad','Hebrón','Génesis 28:19'),
 ('¿Quién escondió a los mensajeros de Josué?','Rahab','Débora','Rut','Jael','Josué 2:1–6'),
 ('¿Qué pidió Eliseo a Elías antes de que se separaran?','Una doble porción de su espíritu','Su carro','Un libro de la ley','Una corona','2 Reyes 2:9'),
 ('¿Qué mujer hospedó a Pablo y sus compañeros tras ser bautizada?','Lidia','Priscila','Dorcas','Febe','Hechos 16:14–15'),
 ('¿En qué ciudad fueron llamados cristianos por primera vez los discípulos?','Antioquía','Corinto','Éfeso','Damasco','Hechos 11:26'),
 ('¿Quién encontró el libro de la ley en la casa de Jehová en tiempos de Josías?','Hilcías','Esdras','Nehemías','Jeremías','2 Reyes 22:8'),
 ('¿Qué instrumento tocaba David para aliviar a Saúl?','Arpa','Trompeta','Pandero','Flauta','1 Samuel 16:23'),
 ('¿En qué ciudad estaba Nehemías cuando recibió noticias de Jerusalén?','Susán','Babilonia','Jericó','Betel','Nehemías 1:1–3'),
 ('¿A quién encontró Felipe leyendo al profeta Isaías?','A un etíope','A Cornelio','A un carcelero','A un sacerdote','Hechos 8:27–30'),
 ('¿Quién era el gobernador romano al que Pablo apeló a César?','Festo','Félix','Pilato','Galión','Hechos 25:9–12'),
];

PracticeQuestion shuffled(String id,String prompt,String correct,List<String> wrong,String reference,Random random) {
  final options=[correct,...wrong.where((s)=>s!=correct).toSet()]..shuffle(random);
  return PracticeQuestion(id,prompt,options,options.indexOf(correct),reference);
}
List<PracticeQuestion> selectRound(List<PracticeQuestion> pool,Set<String> used,int count,Random random) {
  final fresh=pool.where((q)=>!used.contains(q.id)).toList()..shuffle(random);
  final older=pool.where((q)=>used.contains(q.id)).toList()..shuffle(random);
  return [...fresh,...older].take(count).toList();
}
Future<List<PracticeQuestion>> questionsFor(int mode,Random random,{bool advanced = false, GameLevel? level}) async {
  if (mode == 4) {
    return List.generate(bibleBookNames.length, (b) {
      final last = (b >= 36 && b < 39) || b >= 63;
      final others = List.generate(bibleBookNames.length, (i) => i)
          .where((i) => (last ? i < b : i > b) && (!advanced || (i < 39) == (b < 39)))
          .toList()..shuffle(random);
      final books = [b, ...others.take(3)]..sort();
      final position = last ? 'al final' : 'primero';
      return shuffled('order$b', '¿Cuál de estos libros aparece $position en la RVR 1909?',
          bibleBookNames[b], others.take(3).map((i) => bibleBookNames[i]).toList(),
          books.map((i) => bibleBookNames[i]).join(' → '), random);
    });
  }
  final out=<PracticeQuestion>[];
  if(mode==0 || mode==1) {
    for(int i=0;i<facts.length;i++) {
      final f=facts[i];
      if(mode==0){
        out.add(shuffled('fact$i',f.$1,f.$2,[f.$3,f.$4,f.$5],f.$6,random));
      }else{
        final truth=random.nextBool();
        final wrong=[f.$3,f.$4,f.$5][random.nextInt(3)];
        out.add(PracticeQuestion('check$i','${f.$1} Respuesta: ${truth?f.$2:wrong}.',
          ['Verdadero','Falso'],truth?0:1,f.$6));
      }
    }
  }
  final data=await GameCatalogue.load();
  out.addAll(data.pool(mode,random,advanced:advanced));
  return out;
}

enum GameLevel {
  inicial('Inicial', 2, 60),
  aprendiz('Aprendiz', 3, 70),
  explorador('Explorador', 4, 75),
  experto('Experto', 4, 80),
  maestro('Maestro', 4, 90);

  const GameLevel(this.label, this.choices, this.goal);
  final String label;
  final int choices;
  final int goal;

  bool passed(int score, int total) => score * 100 >= total * goal;

  List<PracticeQuestion> prepare(List<PracticeQuestion> questions, Random random) {
    return questions.map((question) {
      if (question.options.length <= choices) return question;
      final correct = question.options[question.correct];
      return shuffled(question.id, question.prompt, correct,
        question.options.where((choice) => choice != correct).take(choices - 1).toList(),
        question.reference, random);
    }).toList();
  }
}


class GameHub extends StatefulWidget {
  const GameHub({super.key,required this.prefs,required this.fontSize,this.onPlayingChanged});
  final SharedPreferences prefs;
  final double fontSize;
  final ValueChanged<bool>? onPlayingChanged;
  @override State<GameHub> createState()=>_GameHubState();
}

class _GameHubState extends State<GameHub> {
  final names=['Trivia bíblica','Verdadero o falso','Completa el versículo','Encuentra el libro','Orden de los libros'];
  final icons=[Icons.lightbulb_outline,Icons.fact_check_outlined,Icons.draw_outlined,Icons.auto_stories_outlined,Icons.sort];
  final subtitles=['Personajes, historias y pasajes','Pon a prueba tus conocimientos','Encuentra la palabra que falta','Reconoce pasajes de los 66 libros','Identifica el orden de los libros'];
  int count=25, mode=0,index=0,score=0,streak=0,adventure=1,difficulty=0;
  int? selected;
  bool loading=false,advanced=false,finishing=false,newLevel=false,hintUsed=false,spendingHint=false,interstitialShown=false;
  CalendarChallenge? challenge;
  late bool answerSound=widget.prefs.getBool('answerSound')??true;
  late int unlocked=(widget.prefs.getInt('gameUnlocked')??0).clamp(0,GameLevel.values.length-1);
  GameLevel level=GameLevel.inicial;
  late int selectedAdventure=GameAchievements.level(widget.prefs);
  String roundSource='',saveKey='';
  String? error;
  List<PracticeQuestion>? round;
  PuzzleKind? puzzle;
  SharedPreferences get prefs=>widget.prefs;
  bool get special=>mode>=5;
  int get goal=>mode==6?(70+((adventure-1)~/20)*5):level.goal;
  bool get dailyDone=>!CalendarChallenge.current(prefs,'quiz-5',DateTime.now()).daily;
  String get title=>mode==5?'Reto diario':mode==6?'Aventura · Nivel $adventure':names[mode];
  String _group(int m,int a)=>m==6?'adventure-$a':'quiz-$m';
  String _key(int m,int a)=>'quiz-v3-$m-${m==6?a:0}';
  bool get journeyFinished=>prefs.getBool('bibleAdventureFinished')??false;
  void _preload(){if(mounted)unawaited(GameBreakAds.prepare(prefs));}

  @override void initState(){
    super.initState();
    AdsRuntime.allowed.addListener(_preload);
    WidgetsBinding.instance.addPostFrameCallback((_) {if(mounted){widget.onPlayingChanged?.call(false);_preload();}});
  }
  @override void dispose(){AdsRuntime.allowed.removeListener(_preload);super.dispose();}
  void leaveRound(){
    setState((){round=null;puzzle=null;error=null;});
    widget.onPlayingChanged?.call(false);
  }
  void _openPuzzle(PuzzleKind kind){
    setState(()=>puzzle=kind);
    widget.onPlayingChanged?.call(true);_preload();
  }
  bool get passed=>round!=null && score*100>=round!.length*goal;

  void _save(){
    if(round==null||saveKey.isEmpty)return;
    unawaited(prefs.setString(saveKey,jsonEncode({
      'questions':round!.map((q)=>q.toJson()).toList(),'mode':mode,'index':index,'score':score,
      'streak':streak,'selected':selected,'hint':hintUsed,'source':roundSource,
      'level':level.index,'adventure':adventure,'newLevel':newLevel,'challenge':challenge?.id,
    })));
    unawaited(prefs.setString('lastBibleQuiz',saveKey));
  }
  bool _restore(String key){
    final raw=prefs.getString(key);
    if(raw==null)return false;
    try{
      final j=jsonDecode(raw) as Map<String,dynamic>;
      final list=(j['questions'] as List).map((q)=>PracticeQuestion.fromJson(Map<String,dynamic>.from(q as Map))).toList();
      final at=j['index'] as int;
      if(list.isEmpty||at<0||at>=list.length)return false;
      final m=j['mode'] as int;
      final a=j['adventure'] as int;
      if(m==6&&(a!=GameAchievements.level(prefs)||journeyFinished))return false;
      final current=CalendarChallenge.current(prefs,_group(m,a),DateTime.now());
      if(j['challenge']!=current.id)return false;
      setState((){
        round=list;mode=m;index=at;score=j['score'] as int;streak=j['streak'] as int;selected=j['selected'] as int?;
        hintUsed=j['hint'] as bool;roundSource=j['source'] as String;saveKey=key;
        level=GameLevel.values[j['level'] as int];adventure=j['adventure'] as int;
        challenge=current;newLevel=false;error=null;loading=false;spendingHint=false;interstitialShown=false;
      });
      widget.onPlayingChanged?.call(true);_preload();
      return true;
    }catch(_){return false;}
  }
  bool _hasPaused(String? key){
    if(key==null||!key.startsWith('quiz-v3-'))return false;
    try{
      final raw=prefs.getString(key);if(raw==null)return false;
      final j=jsonDecode(raw) as Map<String,dynamic>;
      final m=j['mode'] as int,a=j['adventure'] as int;
      if(m==6&&(a!=GameAchievements.level(prefs)||journeyFinished))return false;
      return j['challenge']==CalendarChallenge.current(prefs,_group(m,a),DateTime.now()).id && (j['index'] as int)<(j['questions'] as List).length;
    }catch(_){return false;}
  }
  Future<void> start(int m,{bool fresh=false}) async{
    if(m==6&&journeyFinished)m=5;
    final target=GameAchievements.level(prefs);
    final roundDate=DateTime.now();
    final key=_key(m,target);
    if(!fresh&&_restore(key))return;
    var plan=CalendarChallenge.current(prefs,_group(m,target),roundDate);
    // Recover a result saved just before Android stopped the process.
    try{
      final raw=prefs.getString(key);
      if(raw!=null){
        final saved=jsonDecode(raw) as Map<String,dynamic>;
        if(saved['challenge']==plan.id&&(saved['index'] as int)>=(saved['questions'] as List).length){
          await plan.finish(prefs);
          plan=CalendarChallenge.current(prefs,_group(m,target),roundDate);
        }
      }
    }catch(_){/* Invalid saved state: start today's challenge. */}
    if(!mounted)return;
    widget.onPlayingChanged?.call(true);_preload();
    setState((){
      mode=m;loading=true;error=null;round=null;newLevel=false;hintUsed=false;spendingHint=false;interstitialShown=false;
      adventure=target;saveKey=key;challenge=plan;roundSource=plan.id;
    });
    try{
      final data=await GameCatalogue.load();
      List<PracticeQuestion> next;
      if(m==6){
        next=data.adventure(target,diversification:plan.ordinal+plan.day*1000);
      }else{
        next=data.quizChallenge(m,plan.ordinal,count,advanced:advanced||level.index>=GameLevel.experto.index);
        // Preserve hand-authored character/history trivia without recycling it
        // across daily rounds. All remaining questions are actual RVR passages.
        if(m==0&&plan.daily&&plan.ordinal<facts.length&&next.isNotEmpty){
          final f=facts[plan.ordinal];
          next[0]=shuffled('fact${plan.ordinal}',f.$1,f.$2,[f.$3,f.$4,f.$5],f.$6,Random(plan.ordinal));
        }
        if(m<5)next=level.prepare(next,Random(plan.ordinal+2026));
      }
      if(!mounted)return;
      if(next.isEmpty){
        setState((){loading=false;error='Has terminado los desafíos extra de este juego. Mañana tendrás un reto diario nuevo.';});
        widget.onPlayingChanged?.call(false);return;
      }
      setState((){
        round=next;index=score=streak=0;selected=null;loading=false;
      });
      _save();
    }catch(_){
      if(mounted){
        setState((){loading=false;error='No se pudieron cargar los desafíos. Intenta de nuevo.';});
        widget.onPlayingChanged?.call(false);
      }
    }
  }
  Future<void> useHint() async{
    if(hintUsed||spendingHint||selected!=null)return;
    setState(()=>spendingHint=true);
    var saved=false;
    try{saved=await HintCredits.spend(prefs,DateTime.now());}catch(_){}
    if(!mounted)return;
    setState((){hintUsed=saved;spendingHint=false;});_save();
  }
  void answer(int i){
    if(selected!=null||spendingHint||finishing)return;
    final q=round![index];
    if(answerSound)DeviceMedia.feedback(i==q.correct);
    setState((){selected=i;if(i==q.correct){score++;streak++;}else{streak=0;}});
    if(!special){
      final used=(prefs.getStringList('played$mode')??[]).toSet()..add(q.id);
      unawaited(prefs.setStringList('played$mode',used.toList()));
      if(score>(prefs.getInt('best$mode')??0))unawaited(prefs.setInt('best$mode',score));
    }
    _save();
  }
  Future<void> nextQuestion() async{
    if(selected==null||index>=round!.length||finishing)return;
    final length=round!.length;
    setState((){index++;hintUsed=false;selected=null;if(index==length)finishing=true;});
    _save();
    if(index!=length)return;
    try{
      if(challenge==null||!await challenge!.finish(prefs))return;
      await GrowthProgress.recordGameRound(prefs,DateTime.now());
      if(!special && passed && level.index==unlocked && unlocked<GameLevel.values.length-1){
        unlocked++;newLevel=true;await prefs.setInt('gameUnlocked',unlocked);
      }
      if(mode==6 && passed){
        final before=GameAchievements.level(prefs);
        await GameAchievements.unlock(prefs,adventure);
        selectedAdventure=GameAchievements.level(prefs);
        if(adventure==100)await prefs.setBool('bibleAdventureFinished',true);
        newLevel=selectedAdventure>before;
      }
      if(mode!=6||passed){await GameAchievements.award(prefs,roundSource,50+score*10);}
      _save();
      if(mounted){
        final resultSource=roundSource;
        await WidgetsBinding.instance.endOfFrame;
        if(mounted)interstitialShown=await GameBreakAds.showAfterRound(prefs,context,
          ()=>mounted&&round!=null&&index==round!.length&&roundSource==resultSource);
      }
    }finally{
      if(mounted){setState(()=>finishing=false);widget.onPlayingChanged?.call(false);}
    }
  }

  Widget tile(String title,String description,IconData icon,Color background,Color foreground,VoidCallback action){
    return Card(margin:EdgeInsets.zero,clipBehavior:Clip.antiAlias,child:InkWell(onTap:action,
      child:Padding(padding:const EdgeInsets.all(12),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Container(width:44,height:44,decoration:BoxDecoration(color:background,borderRadius:BorderRadius.circular(14)),
          child:Icon(icon,color:foreground,size:26)),
        const SizedBox(height:10),
        Text(title,style:const TextStyle(fontSize:17,fontWeight:FontWeight.w700)),
        const SizedBox(height:4),Text(description,style:const TextStyle(fontSize:13,height:1.3)),
      ]))));
  }
  String _challengeStatus(String group){
    final current=CalendarChallenge.current(prefs,group,DateTime.now());
    return current.daily?'Reto nuevo de hoy':'Otro desafío disponible';
  }
  Widget _hub(){
    final colors=Theme.of(context).colorScheme;
    final last=prefs.getString('lastBibleQuiz');
    final palette=[const Color(0xffe0e9d9),const Color(0xffeee1cc),const Color(0xffe7dff0),const Color(0xffdde8f0),const Color(0xfff3e2d6)];
    final ink=[const Color(0xff42683d),const Color(0xff896234),const Color(0xff735490),const Color(0xff486e89),const Color(0xff97654b)];
    final cards=<Widget>[
      for(var i=0;i<names.length;i++)tile(names[i],'${subtitles[i]}\n${_challengeStatus("quiz-$i")}',icons[i],palette[i],ink[i],()=>start(i)),
      for(final kind in PuzzleKind.values)tile(kind.label,'${kind.description}\n${_challengeStatus("puzzle-${kind.name}")}',kind.icon,palette[kind.index],ink[kind.index],()=>_openPuzzle(kind)),
    ];
    return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      Container(padding:const EdgeInsets.all(20),decoration:BoxDecoration(color:const Color(0xff26332b),borderRadius:BorderRadius.circular(24)),
        child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          const Row(children:[Icon(Icons.auto_stories_rounded,color:Color(0xffefd29c)),SizedBox(width:8),Text('Aventura de fe',style:TextStyle(color:Color(0xffefd29c),fontSize:22,fontWeight:FontWeight.bold))]),
          const SizedBox(height:12),
          Text('Nivel ${GameAchievements.level(prefs)} de 100',style:const TextStyle(color:Colors.white,fontSize:17)),
          const SizedBox(height:7),
          LinearProgressIndicator(value:GameAchievements.level(prefs)/100,backgroundColor:const Color(0xff59665d),color:const Color(0xffefd29c),minHeight:8,borderRadius:BorderRadius.circular(8)),
          const SizedBox(height:14),
          Wrap(spacing:14,runSpacing:6,children:[
            Text('★ ${GameAchievements.points(prefs)} puntos',style:const TextStyle(color:Color(0xffefd29c))),
            Text('🏅 ${GameAchievements.medal(prefs)}',style:const TextStyle(color:Color(0xffefd29c))),
          ]),
        ])),
      const SizedBox(height:12),
      Card(child:ListTile(leading:CircleAvatar(backgroundColor:colors.primaryContainer,child:const Icon(Icons.calendar_today_outlined)),
        title:const Text('Reto diario',style:TextStyle(fontWeight:FontWeight.bold)),subtitle:Text(dailyDone?'¡Completado hoy! Tienes otro desafío disponible.':'10 preguntas · un reto diferente cada día'),
        trailing:const Icon(Icons.play_circle_outline),onTap:()=>start(5))),
      Card(child:Padding(padding:const EdgeInsets.all(14),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        Row(children:[Icon(Icons.map_outlined,color:colors.primary),const SizedBox(width:8),const Expanded(child:Text('Viaje por la Biblia',style:TextStyle(fontSize:18,fontWeight:FontWeight.bold)))]),
        Text('Génesis → Apocalipsis · 100 niveles'),
        const SizedBox(height:6),
        Text(journeyFinished?'¡Aventura completada!':'Nivel ${GameAchievements.level(prefs)} · ${bibleBookNames[(GameAchievements.level(prefs)-1)*66~/100]}'),
        FilledButton.icon(onPressed:()=>start(6),icon:const Icon(Icons.play_arrow),label:Text(journeyFinished?'Siguiente reto diario':'Comenzar aventura')),
      ]))),
      if(_hasPaused(last))OutlinedButton.icon(onPressed:()=>_restore(last!),icon:const Icon(Icons.restore),label:const Text('Continuar partida guardada')),
      const SizedBox(height:12),
      Text('Pistas disponibles: ${HintCredits.balance(prefs,DateTime.now())}',style:Theme.of(context).textTheme.titleSmall),
      Text('Dificultad de rompecabezas',style:Theme.of(context).textTheme.titleMedium),
      Wrap(spacing:8,children:[for(var i=0;i<3;i++)ChoiceChip(label:Text(['Fácil','Media','Difícil'][i]),selected:difficulty==i,onSelected:(_)=>setState(()=>difficulty=i))]),
      ExpansionTile(title:const Text('Ajustar rondas y sonido'),children:[
        const Text('Duración de desafíos extra (el reto de hoy tiene 10 preguntas)'),
        Wrap(spacing:8,children:[for(final n in [15,25,40])ChoiceChip(label:Text('$n preguntas'),selected:count==n,onSelected:(_)=>setState(()=>count=n))]),
        const SizedBox(height:8),
        Wrap(spacing:8,children:[for(final option in GameLevel.values)ChoiceChip(
          label:Text(option.label),avatar:option.index>unlocked?const Icon(Icons.lock_outline,size:16):null,
          selected:level==option,onSelected:option.index>unlocked?null:(_)=>setState(()=>level=option))]),
        Text('Meta: ${level.goal} % de aciertos para avanzar.'),
        SwitchListTile(title:const Text('Sonidos de respuesta'),value:answerSound,onChanged:(v){setState(()=>answerSound=v);prefs.setBool('answerSound',v);}),
        SwitchListTile(title:const Text('Distractores del mismo Testamento'),value:advanced||level.index>=GameLevel.experto.index,onChanged:level.index>=GameLevel.experto.index?null:(v)=>setState(()=>advanced=v)),
      ]),
      if(error!=null)Text(error!),
      const SizedBox(height:8),Text('Elige un juego',style:Theme.of(context).textTheme.titleLarge),
      const SizedBox(height:10),
      LayoutBuilder(builder:(context,constraints){
        final width=constraints.maxWidth;
        final columns=width>=310?2:1;
        final itemWidth=(width-(columns-1)*10)/columns;
        return Wrap(spacing:10,runSpacing:10,children:[for(final item in cards)SizedBox(width:itemWidth,child:item)]);
      }),
    ]);
  }

  @override Widget build(BuildContext context){
    final colors=Theme.of(context).colorScheme;
    if(puzzle!=null)return GamePuzzle(key:ValueKey((puzzle,difficulty)),kind:puzzle!,prefs:prefs,difficulty:difficulty,onExit:leaveRound);
    if(loading)return const Padding(padding:EdgeInsets.all(32),child:Column(children:[CircularProgressIndicator(),SizedBox(height:16),Text('Preparando una nueva aventura…')]));
    final questions=round;
    if(questions==null)return _hub();
    if(index==questions.length)return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      Icon(Icons.emoji_events_rounded,color:colors.primary,size:84),
      Text('¡Camino completado!',textAlign:TextAlign.center,style:Theme.of(context).textTheme.headlineMedium),
      Text('$score de ${questions.length} aciertos',textAlign:TextAlign.center,style:const TextStyle(fontSize:26)),
      Text(mode==6?(passed?(adventure==100?'¡Has llegado a Apocalipsis!':newLevel?'Siguiente nivel desbloqueado':'Nivel superado'):'Meta: $goal % de aciertos. ¡Inténtalo de nuevo!'):
        mode==5?'Desbloqueaste otro reto para hoy. Mañana tendrás un desafío diario nuevo.':newLevel?'Nivel ${GameLevel.values[unlocked].label} desbloqueado':passed?'Meta de ${level.label} alcanzada':'Meta de ${level.label}: ${level.goal} % de aciertos',textAlign:TextAlign.center),
      if(finishing)const Center(child:CircularProgressIndicator())else...[
        if(!interstitialShown)RewardOffer(key:ValueKey(roundSource),prefs:prefs,source:roundSource,showUnavailable:true,onChanged:()=>setState((){})),
        const SizedBox(height:16),FilledButton(onPressed:(){
          start(mode,fresh:true);
        },child:Text(mode==6&&passed&&adventure<100?'Siguiente nivel':'Siguiente desafío')),
        TextButton(onPressed:leaveRound,child:const Text('Otros desafíos')),
      ],
    ]);
    final q=questions[index];
    return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      Row(children:[IconButton(tooltip:'Guardar y volver',onPressed:spendingHint?null:leaveRound,icon:const Icon(Icons.arrow_back)),
        Expanded(child:Text(title,style:const TextStyle(fontSize:18,fontWeight:FontWeight.w700)))]),
      if(challenge!=null)Text(challenge!.label,style:Theme.of(context).textTheme.labelLarge),
      Wrap(spacing:16,runSpacing:4,children:[Text('Pregunta ${index+1} / ${questions.length}'),Text('✓ $score   •   Racha $streak')]),
      const SizedBox(height:8),LinearProgressIndicator(value:(index+(selected==null?0:1))/questions.length,minHeight:8,borderRadius:BorderRadius.circular(8)),
      const SizedBox(height:20),Text(q.prompt,style:TextStyle(fontSize:widget.fontSize,height:1.45,fontWeight:FontWeight.w600)),
      const SizedBox(height:12),
      if(selected==null&&!hintUsed&&HintCredits.balance(prefs,DateTime.now())>0)TextButton.icon(onPressed:spendingHint?null:useHint,icon:const Icon(Icons.lightbulb_outline),label:Text('Usar 1 pista (${HintCredits.balance(prefs,DateTime.now())} disponibles)')),
      if(hintUsed)Text('Pista: ${q.reference}',style:Theme.of(context).textTheme.titleMedium),
      for(var i=0;i<q.options.length;i++)Padding(padding:const EdgeInsets.only(bottom:9),child:Semantics(label:'Opción ${i+1}',button:true,child:OutlinedButton(
        style:OutlinedButton.styleFrom(padding:const EdgeInsets.all(14),minimumSize:const Size.fromHeight(56),
          backgroundColor:selected==null?null:i==q.correct?colors.primaryContainer:i==selected?colors.errorContainer:null,
          disabledForegroundColor:selected!=null&&i==q.correct?colors.onPrimaryContainer:selected==i?colors.onErrorContainer:colors.onSurface),
        onPressed:selected==null&&!spendingHint?()=>answer(i):null,child:Row(children:[
          Expanded(child:Text(q.options[i],style:const TextStyle(fontSize:17),textAlign:TextAlign.left)),
          if(selected!=null&&i==q.correct)const Icon(Icons.check_circle,color:Colors.green),
          if(selected==i&&i!=q.correct)const Icon(Icons.cancel,color:Colors.red),
        ])))),
      if(selected!=null)...[
        Card(child:Padding(padding:const EdgeInsets.all(16),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Text(selected==q.correct?'¡Excelente!':'Sigue aprendiendo',style:const TextStyle(fontWeight:FontWeight.bold,fontSize:19)),
          Text('Respuesta: ${q.options[q.correct]}'),Text(q.reference),
        ]))),
        FilledButton(onPressed:nextQuestion,child:Text(index+1==questions.length?'Ver resultados':'Continuar')),
      ],
    ]);
  }
}
