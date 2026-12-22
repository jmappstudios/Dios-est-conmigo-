import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'bible.dart';
import 'device_media.dart';
import 'growth_progress.dart';
import 'ads.dart';

class PracticeQuestion {
  final String id, prompt, reference;
  final List<String> options;
  final int correct;
  const PracticeQuestion(this.id,this.prompt,this.options,this.correct,this.reference);
}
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
  if(mode==0) {
    for(int i=0;i<facts.length;i++) {
      final f=facts[i];
      out.add(shuffled('fact$i',f.$1,f.$2,[f.$3,f.$4,f.$5],f.$6,random));
    }
    return out;
  }
  if(mode==1) {
    for(int i=0;i<facts.length;i++) {
      final f=facts[i];
      final truth=random.nextBool();
      final distractor = (level?.index ?? 0) >= GameLevel.explorador.index
          ? [f.$3, f.$4, f.$5][random.nextInt(3)]
          : f.$3;
      out.add(PracticeQuestion('check$i','${f.$1} Respuesta: ${truth?f.$2:distractor}.', ['Verdadero','Falso'],truth?0:1,f.$6));
    }
    return out;
  }
  final words=RegExp(r'[A-Za-zÁÉÍÓÚÜÑáéíóúüñ]{5,}');
  final vocabulary=<String>{};
  final samples=<(int,int,BibleVerse)>[];
  for(int b=0;b<66;b++) {
    final book=await BibleBook.load(b);
    for(int c=0;c<book.chapters.length;c++) {
      final verses=book.chapters[c];
      // Stable selection lets the history survive across sessions.
      final verse=verses.firstWhere((v)=>v.text.length>=35&&v.text.length<=180&&words.allMatches(v.text).length>=3,orElse:()=>verses.first);
      if(verse.text.length>220||words.allMatches(verse.text).length<2)continue;
      samples.add((b,c,verse));
      vocabulary.addAll(words.allMatches(verse.text).map((m)=>m.group(0)!.toLowerCase()));
    }
  }
  final allWords=vocabulary.toList();
  final duplicateSources = <String, Set<int>>{};
  if (mode == 3) {
    final prompts = samples.map((sample) => sample.$3.text.toLowerCase()).toSet();
    for (var b = 0; b < 66; b++) {
      final book = await BibleBook.load(b);
      for (final chapter in book.chapters) {
        for (final verse in chapter) {
          final text = verse.text.toLowerCase();
          if (prompts.contains(text)) {
            duplicateSources.putIfAbsent(text, () => {}).add(b);
          }
        }
      }
    }
  }
  for(final sample in samples) {
    final (b,c,v)=sample;
    final ref='${bibleBookNames[b]} ${c+1}:${v.number}';
    final id='$b-$c-${v.number}';
    if(mode==3) {
      final wrong=List.generate(66,(i)=>i).where((i)=>i!=b && !duplicateSources[v.text.toLowerCase()]!.contains(i) && (!advanced || (i<39)==(b<39))).map((i)=>bibleBookNames[i]).toList()..shuffle(random);
      out.add(shuffled(id,'¿En qué libro aparece?\n\n${v.text}',bibleBookNames[b],wrong.take(3).toList(),ref,random));
    } else {
      final matches=words.allMatches(v.text).toList();
      final match=matches[matches.length~/2];
      final word=match.group(0)!;
      final distance = level == GameLevel.maestro ? 0 : 2;
      final lowerVerse = v.text.toLowerCase();
      final alternatives = allWords.where((w)=>w!=word.toLowerCase()&& !lowerVerse.contains(w)
          && (w.length-word.length).abs()<=2).toList()..shuffle(random);
      final close = alternatives.where((w) => (w.length - word.length).abs() <= distance).toList();
      final wrong = close.length >= 3 ? close : alternatives;
      if(wrong.length<3)continue;
      out.add(shuffled(id,v.text.replaceRange(match.start,match.end,'_____'),word,wrong.take(3).toList(),ref,random));
    }
  }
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
  final random=Random();
  final names=['Trivia bíblica','Verdadero o falso','Completa el versículo','Encuentra el libro','Orden de los libros'];
  final icons=[Icons.lightbulb_outline,Icons.fact_check_outlined,Icons.draw_outlined,Icons.auto_stories_outlined,Icons.sort];
  final subtitles=['Personajes y acontecimientos','Pon a prueba lo que sabes','Encuentra la palabra que falta','Reconoce pasajes de los 66 libros','Identifica qué libro aparece primero'];
  int count=25, mode=0,index=0, score=0,streak=0,best=0;
  int? selected;
  bool loading=false, advanced=false;
  late bool answerSound = widget.prefs.getBool('answerSound') ?? true;
  late int unlocked = (widget.prefs.getInt('gameUnlocked') ?? 0).clamp(0, GameLevel.values.length - 1);
  GameLevel level = GameLevel.inicial;
  bool newLevel = false;
  bool hintUsed = false, spendingHint = false;
  String roundSource = '';
  @override void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) { if (mounted) widget.onPlayingChanged?.call(false); });
  }
  void leaveRound() {
    setState(() => round = null);
    widget.onPlayingChanged?.call(false);
  }
  Future<void> useHint() async {
    if (hintUsed || spendingHint || selected != null) return;
    setState(() => spendingHint = true);
    var saved = false;
    try { saved = await HintCredits.spend(widget.prefs, DateTime.now()); } catch (_) { }
    if (!mounted) return;
    setState(() { hintUsed = saved; spendingHint = false; });
  }

  void nextQuestion() {
    final roundLength = round!.length;
    if (selected == null || index >= roundLength) return;
    setState(() {
      index++;
      hintUsed = false;
      if (index == roundLength) {
        unawaited(GrowthProgress.recordGameRound(widget.prefs, DateTime.now()));
      }
      selected = null;
      if (index == roundLength && level.passed(score, roundLength) &&
          level.index == unlocked && unlocked < GameLevel.values.length - 1) {
        unlocked++;
        newLevel = true;
        widget.prefs.setInt('gameUnlocked', unlocked);
      }
    });
    if (index == roundLength) widget.onPlayingChanged?.call(false);
  }
  List<PracticeQuestion>? round;
  String? error;
  Future<void> start(int m) async {
    widget.onPlayingChanged?.call(true);
    setState((){mode=m;loading=true;error=null;round=null;newLevel=false;hintUsed=false;spendingHint=false;roundSource='game-${DateTime.now().microsecondsSinceEpoch}';});
    try{
      final pool=await questionsFor(m,random,advanced:advanced || level.index >= GameLevel.experto.index, level: level);
      final used=(widget.prefs.getStringList('played$m')??[]).toSet();
      final next=level.prepare(selectRound(pool,used,count,random), random);
      if(next.isEmpty)throw StateError('No hay preguntas');
      if(!mounted)return;
      setState((){round=next;index=score=streak=0;selected=null;loading=false;best=widget.prefs.getInt('best$m')??0;});
    }catch(_){if(mounted){setState((){loading=false;error='No se pudieron cargar los desafíos. Intenta de nuevo.';});widget.onPlayingChanged?.call(false);}}
  }
  void answer(int i) {
    if(selected!=null || spendingHint)return;
    final q=round![index];
    if (answerSound) DeviceMedia.feedback(i == q.correct);
    setState((){selected=i;if(i==q.correct){score++;streak++;}else{streak=0;}});
    final used=(widget.prefs.getStringList('played$mode')??[]).toSet();
    if (used.contains(q.id)) used.clear();
    used.add(q.id);
    widget.prefs.setStringList('played$mode',used.toList());
    if(score>best){best=score;widget.prefs.setInt('best$mode',best);}
  }
  @override Widget build(BuildContext context) {
    final colors=Theme.of(context).colorScheme;
    if(loading)return const Padding(padding:EdgeInsets.all(32),child:Column(children:[CircularProgressIndicator(),SizedBox(height:16),Text('Preparando una nueva aventura…')]));
    final questions=round;
    if(questions==null)return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      Card(child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(Icons.emoji_events_outlined, color: colors.primary, size: 32),
          const SizedBox(height: 12),
          Text('Reto de la Palabra', style: Theme.of(context).textTheme.headlineMedium),
        ]),
      )),
      Text('Pistas disponibles: ${HintCredits.balance(widget.prefs, DateTime.now())}'),
      const SizedBox(height:20),const Text('Elige la duración',style:TextStyle(fontWeight:FontWeight.bold,fontSize:18)),
      Wrap(spacing:8,children:[for(final n in [15,25,40]) ChoiceChip(label:Text('$n preguntas'),selected:count==n,onSelected:(_)=>setState(()=>count=n))]),
      const SizedBox(height: 12),
      Text('Nivel', style: Theme.of(context).textTheme.titleMedium),
      Wrap(spacing: 8, children: [
        for (final option in GameLevel.values)
          ChoiceChip(
            label: Text(option.label),
            avatar: option.index > unlocked ? const Icon(Icons.lock_outline, size: 16) : null,
            selected: level == option,
            onSelected: option.index > unlocked ? null : (_) => setState(() => level = option),
          ),
      ]),
      Text('Meta del nivel: ${level.goal} % de aciertos para avanzar.'),
      SwitchListTile(title:const Text('Sonidos de respuesta'),value:answerSound,onChanged:(value) {
        setState(() => answerSound = value);
        widget.prefs.setBool('answerSound', value);
      }),
      SwitchListTile(title:const Text('Distractores del mismo Testamento'),subtitle:const Text('Para encontrar y ordenar libros'),value:advanced || level.index >= GameLevel.experto.index,onChanged:level.index >= GameLevel.experto.index ? null : (value)=>setState(()=>advanced=value)),
      if(error!=null)Text(error!),
      const SizedBox(height:14),
      for(int i=0;i<names.length;i++) Card(child:ListTile(contentPadding:const EdgeInsets.all(16),leading:CircleAvatar(backgroundColor:colors.primaryContainer,child:Icon(icons[i])),title:Text(names[i],style:const TextStyle(fontSize:19,fontWeight:FontWeight.w700)),subtitle:Text('${subtitles[i]}\nRécord: ${widget.prefs.getInt('best$i')??0} aciertos'),trailing:const Icon(Icons.play_circle_outline),onTap:()=>start(i))),
    ]);
    if(index==questions.length)return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      Icon(Icons.emoji_events_rounded,color:colors.primary,size:84),
      Text('¡Camino completado!',textAlign:TextAlign.center,style:Theme.of(context).textTheme.headlineMedium),
      Text('$score de ${questions.length} aciertos',textAlign:TextAlign.center,style:const TextStyle(fontSize:26)),
      Text(newLevel ? 'Nivel ${GameLevel.values[unlocked].label} desbloqueado'
          : level.passed(score, questions.length) ? 'Meta de ${level.label} alcanzada'
          : 'Meta de ${level.label}: ${level.goal} % de aciertos',
        textAlign: TextAlign.center),
      RewardOffer(key:ValueKey(roundSource),prefs:widget.prefs,source:roundSource,onChanged:()=>setState(() {})),
      const SizedBox(height:20),FilledButton(onPressed:()=>start(mode),child:const Text('Nueva ronda')),TextButton(onPressed:leaveRound,child:const Text('Otros desafíos')),
    ]);
    final q=questions[index];
    return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      Row(children:[IconButton(tooltip:'Volver a desafíos',onPressed:spendingHint?null:leaveRound,icon:const Icon(Icons.arrow_back)),Expanded(child:Text(names[mode],style:const TextStyle(fontSize:18,fontWeight:FontWeight.w700)))]),
      Wrap(spacing:16,runSpacing:4,children:[Text('${level.label} · Pregunta ${index+1} / ${questions.length}'),Text('✓ $score   •   Racha $streak')]),
      const SizedBox(height:8),LinearProgressIndicator(value:(index+(selected==null?0:1))/questions.length,minHeight:8,borderRadius:BorderRadius.circular(8)),
      const SizedBox(height:22),Text(q.prompt,style:TextStyle(fontSize:widget.fontSize,height:1.45,fontWeight:FontWeight.w600)),
      const SizedBox(height:16),
      if (selected==null && !hintUsed && HintCredits.balance(widget.prefs, DateTime.now())>0)
        TextButton.icon(onPressed:spendingHint?null:useHint,icon:const Icon(Icons.lightbulb_outline),label:Text('Usar 1 pista (${HintCredits.balance(widget.prefs, DateTime.now())} disponibles)')),
      if (hintUsed) Text('Pista: ${q.reference}',style:Theme.of(context).textTheme.titleMedium),
      for(int i=0;i<q.options.length;i++) Padding(padding:const EdgeInsets.only(bottom:10),child:OutlinedButton(style:OutlinedButton.styleFrom(padding:const EdgeInsets.all(16),minimumSize:const Size.fromHeight(56),backgroundColor:selected==null?null:i==q.correct?colors.primaryContainer:i==selected?colors.errorContainer:null,disabledForegroundColor:selected!=null&&i==q.correct?colors.onPrimaryContainer:selected==i?colors.onErrorContainer:colors.onSurface),onPressed:selected==null && !spendingHint?()=>answer(i):null,child:Row(children:[Expanded(child:Text(q.options[i],style:const TextStyle(fontSize:18),textAlign:TextAlign.left)),if(selected!=null&&i==q.correct)const Icon(Icons.check_circle,color:Colors.green),if(selected==i&&i!=q.correct)const Icon(Icons.cancel,color:Colors.red)]))),
      if(selected!=null)...[
        Container(padding:const EdgeInsets.all(16),decoration:BoxDecoration(color:colors.surfaceContainerHighest,borderRadius:BorderRadius.circular(16)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(selected==q.correct?'¡Excelente!':'Sigue aprendiendo',style:const TextStyle(fontWeight:FontWeight.bold,fontSize:19)),Text('Respuesta: ${q.options[q.correct]}'),Text(q.reference)])),
        const SizedBox(height:12),FilledButton(onPressed:nextQuestion,child:Text(index+1==questions.length?'Ver resultados':'Continuar')),
      ],
    ]);
  }
}
