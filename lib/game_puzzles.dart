import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'ads.dart';
import 'game_achievements.dart';
import 'game_content.dart';
import 'game_schedule.dart';
import 'growth_progress.dart';

enum PuzzleKind {
  wordSearch('Sopa de letras', 'Encuentra palabras en la cuadrícula', Icons.search),
  memory('Memoria bíblica', 'Une personajes con sus historias', Icons.psychology_outlined),
  verseOrder('Ordena el versículo', 'Reconstruye el texto palabra por palabra', Icons.extension_outlined),
  who('¿Quién soy?', 'Adivina el personaje mediante pistas', Icons.person_search_outlined),
  crossword('Crucigramas', 'Resuelve palabras que se cruzan', Icons.grid_on);
  const PuzzleKind(this.label, this.description, this.icon);
  final String label, description;
  final IconData icon;
}

class BibleClue {
  final String name, clue, second, reference;
  const BibleClue(this.name, this.clue, this.second, this.reference);
  String get letters => normalizeWord(name);
}

String normalizeWord(String text) {
  const accents = {'Á':'A','É':'E','Í':'I','Ó':'O','Ú':'U','Ü':'U'};
  return text.toUpperCase().split('').map((c) => accents[c] ?? c).join()
    .replaceAll(RegExp(r'[^A-ZÑ]'), '');
}

const clues = <BibleClue>[
  BibleClue('Noé','Construí un arca.', 'Mi familia sobrevivió al diluvio.', 'Génesis 6:14'),
  BibleClue('Abraham','Salí de mi tierra por llamado de Dios.', 'Mi hijo se llamó Isaac.', 'Génesis 12:1–4'),
  BibleClue('Sara','Recibí una promesa en mi vejez.', 'Fui madre de Isaac.', 'Génesis 21:1–3'),
  BibleClue('Isaac','Mi padre fue Abraham.', 'Mi esposa fue Rebeca.', 'Génesis 24:67'),
  BibleClue('Rebeca','Di agua a un viajero y sus camellos.', 'Fui esposa de Isaac.', 'Génesis 24:18–20'),
  BibleClue('Jacob','Soñé con una escalera.', 'Recibí el nombre Israel.', 'Génesis 28:12; 32:28'),
  BibleClue('José','Mis hermanos me vendieron.', 'Interpreté los sueños de Faraón.', 'Génesis 41:25'),
  BibleClue('Moisés','Vi una zarza ardiente.', 'Conduje al pueblo fuera de Egipto.', 'Éxodo 3:2–10'),
  BibleClue('Aarón','Hablé junto a mi hermano.', 'Fui hermano de Moisés.', 'Éxodo 4:14–16'),
  BibleClue('Josué','Los muros de Jericó cayeron en mi época.', 'Sucedí a Moisés.', 'Josué 1:1–2'),
  BibleClue('Rahab','Escondí a dos mensajeros.', 'Vivía en Jericó.', 'Josué 2:1–6'),
  BibleClue('Débora','Fui profetisa y jueza.', 'Llamé a Barac.', 'Jueces 4:4–6'),
  BibleClue('Gedeón','Puse un vellón como señal.', 'Mi ejército quedó en trescientos hombres.', 'Jueces 6:36–40; 7:7'),
  BibleClue('Sansón','Recibí fuerza extraordinaria.', 'Tomé miel de un león muerto.', 'Jueces 14:8–9'),
  BibleClue('Rut','Acompañé a mi suegra a su tierra.', 'Me casé con Booz.', 'Rut 1:16; 4:13'),
  BibleClue('Noemí','Regresé a Belén.', 'Rut fue mi nuera.', 'Rut 1:19–22'),
  BibleClue('Samuel','Escuché mi nombre durante la noche.', 'Ungí a David.', '1 Samuel 3:3–10; 16:13'),
  BibleClue('Saúl','Fui elegido rey de Israel.', 'David tocaba el arpa para mí.', '1 Samuel 10:24; 16:23'),
  BibleClue('David','Vencí a un gigante.', 'Toqué el arpa ante Saúl.', '1 Samuel 17:50'),
  BibleClue('Salomón','Pedí sabiduría.', 'Construí el templo en Jerusalén.', '1 Reyes 3:9; 6:1'),
  BibleClue('Elías','Fui alimentado por cuervos.', 'Ascendí en un torbellino.', '1 Reyes 17:4–6; 2 Reyes 2:11'),
  BibleClue('Eliseo','Pedí una doble porción.', 'Sucedí a Elías.', '2 Reyes 2:9–15'),
  BibleClue('Ester','Fui reina en una tierra extranjera.', 'Intercedí por mi pueblo.', 'Ester 7:3–4'),
  BibleClue('Daniel','Me negué a abandonar la oración.', 'Fui arrojado al foso de los leones.', 'Daniel 6:10–16'),
  BibleClue('Jonás','Intenté huir hacia Tarsis.', 'Un gran pez me tragó.', 'Jonás 1:3–17'),
  BibleClue('Nehemías','Recibí noticias de Jerusalén.', 'Participé en la reconstrucción de sus muros.', 'Nehemías 1:1–3; 2:17'),
  BibleClue('Zacarías','Servía en el templo.', 'Fui padre de Juan el Bautista.', 'Lucas 1:8–13'),
  BibleClue('Elisabet','Recibí una visita de María.', 'Fui madre de Juan el Bautista.', 'Lucas 1:39–43; 57–60'),
  BibleClue('María','Recibí el anuncio de Gabriel.', 'Fui madre de Jesús.', 'Lucas 1:26–31'),
  BibleClue('Zaqueo','Subí a un árbol.', 'Recibí a Jesús en mi casa.', 'Lucas 19:4–6'),
  BibleClue('Lázaro','Mis hermanas fueron Marta y María.', 'Jesús me llamó desde el sepulcro.', 'Juan 11:1–44'),
  BibleClue('Pedro','Era pescador.', 'Negué conocer a Jesús tres veces.', 'Mateo 4:18; 26:75'),
  BibleClue('Andrés','Fui hermano de Simón Pedro.', 'Llevé a mi hermano a Jesús.', 'Juan 1:40–42'),
  BibleClue('Tomás','Quise ver las heridas.', 'Dije: Señor mío, y Dios mío.', 'Juan 20:25–28'),
  BibleClue('Mateo','Estaba sentado al banco de los tributos.', 'Jesús me dijo: Sígueme.', 'Mateo 9:9'),
  BibleClue('Esteban','Fui escogido entre siete varones.', 'Vi los cielos abiertos.', 'Hechos 6:5; 7:56'),
  BibleClue('Felipe','Me acerqué a un carro en el camino.', 'Expliqué al etíope las Escrituras.', 'Hechos 8:27–35'),
  BibleClue('Pablo','Viajaba a Damasco cuando vi una luz.', 'Canté en prisión junto a Silas.', 'Hechos 9:3–6; 16:25'),
  BibleClue('Silas','Acompañé a Pablo en sus viajes.', 'Cantamos durante la noche en prisión.', 'Hechos 16:25'),
  BibleClue('Lidia','Vendía púrpura.', 'Hospedé a Pablo y sus compañeros.', 'Hechos 16:14–15'),
  BibleClue('Timoteo','Mi madre era judía creyente.', 'Pablo quiso llevarme consigo.', 'Hechos 16:1–3'),
  BibleClue('Bernabé','Me llamaban hijo de consolación.', 'Puse el precio de una heredad a disposición de los apóstoles.', 'Hechos 4:36–37'),
];

class WordPlacement {
  final BibleClue clue;
  final int x, y, dx, dy;
  const WordPlacement(this.clue,this.x,this.y,this.dx,this.dy);
  List<int> cells(int size) => List.generate(clue.letters.length,
    (i) => (y + i * dy) * size + x + i * dx);
}

class WordPuzzle {
  final int size;
  final List<String> grid;
  final List<WordPlacement> placements;
  const WordPuzzle(this.size,this.grid,this.placements);
  static WordPuzzle search(int seed, int difficulty,{int? ordinal}) {
    final random = Random(seed);
    final size = [8, 10, 12][difficulty];
    final eligible = clues.where((c) => c.letters.length <= size).toList();
    final available = ordinal==null?eligible:ChallengeCombinations.select(eligible,5+difficulty,ordinal,salt:1979+difficulty);
    available.shuffle(random);
    final grid = List.filled(size * size, '');
    final placements = <WordPlacement>[];
    final rows = List.generate(size, (i) => i)..shuffle(random);
    for (final clue in available.take(5+difficulty)) {
      // Try intersections and varied orientations; the empty-row fallback makes every word playable.
      WordPlacement? place;
      for (var attempt = 0; attempt < 250; attempt++) {
        final dirs = difficulty == 0 ? [(1,0),(0,1)] : [(1,0),(0,1),(1,1),(-1,1),(-1,0),(0,-1)];
        final (dx,dy) = dirs[random.nextInt(dirs.length)];
        final x=random.nextInt(size), y=random.nextInt(size);
        final endX=x+(clue.letters.length-1)*dx, endY=y+(clue.letters.length-1)*dy;
        if(endX<0 || endX>=size || endY<0 || endY>=size) continue;
        final candidate=WordPlacement(clue,x,y,dx,dy);
        final cells=candidate.cells(size);
        if (cells.asMap().entries.every((e) => grid[e.value].isEmpty || grid[e.value]==clue.letters[e.key])) {
          place=candidate; break;
        }
      }
      if(place==null) {
        for(final y in rows) {
          for(var x=0;x+clue.letters.length<=size;x++) {
            final p=WordPlacement(clue,x,y,1,0);
            if(p.cells(size).every((i)=>grid[i].isEmpty)){place=p; break;}
          }
          if(place!=null)break;
        }
      }
      if(place==null) continue;
      final cells=place.cells(size);
      for(var i=0;i<cells.length;i++) {grid[cells[i]]=clue.letters[i];}
      placements.add(place);
    }
    // Extremely crowded random boards use a guaranteed simple arrangement.
    if(placements.length < 5+difficulty) {
      grid.fillRange(0, grid.length, '');
      placements.clear();
      for(var row=0;row<5+difficulty;row++){
        final clue=available[row], x=random.nextInt(size-clue.letters.length+1);
        final p=WordPlacement(clue,x,row,1,0);
        placements.add(p);
        final cells=p.cells(size);
        for(var i=0;i<cells.length;i++){grid[cells[i]]=clue.letters[i];}
      }
    }
    const alphabet='ABCDEFGHIJKLMNÑOPQRSTUVWXYZ';
    for(var i=0;i<grid.length;i++){if(grid[i].isEmpty)grid[i]=alphabet[random.nextInt(alphabet.length)];}
    return WordPuzzle(size,grid,placements);
  }

  static final _crosswordCache=<int,List<WordPuzzle>>{};
  static final _crosswordSets=<int,Set<String>>{};
  static final _crosswordSeed=<int,int>{};
  static WordPuzzle calendarCrossword(int ordinal,int difficulty){
    final cache=_crosswordCache.putIfAbsent(difficulty,()=>[]);
    final signatures=_crosswordSets.putIfAbsent(difficulty,()=> <String>{});
    var seed=_crosswordSeed[difficulty]??(130107+difficulty*100000);
    while(cache.length<=ordinal){
      final board=crossword(seed++,difficulty);
      final signature=(board.placements.map((p)=>p.clue.letters).toList()..sort()).join('|');
      if(signatures.add(signature))cache.add(board);
    }
    _crosswordSeed[difficulty]=seed;
    return cache[ordinal];
  }

  static List<BibleClue> calendarDeck(PuzzleKind kind,int difficulty,int ordinal) {
    final length=kind==PuzzleKind.memory?4+2*difficulty:10;
    return ChallengeCombinations.select(clues,length,ordinal,salt:kind.index*503+difficulty*701);
  }

  static WordPuzzle crossword(int seed,int difficulty) {
    const size=13;
    final random=Random(seed);
    final available=clues.toList()..shuffle(random);
    for (final anchor in available.where((c)=>c.letters.length>=7)) {
      final grid=List.filled(size*size,'');
      final x=(size-anchor.letters.length)~/2;
      const y=6;
      final base=WordPlacement(anchor,x,y,1,0);
      final placements=[base];
      final cols=<int>{};
      for(var i=0;i<anchor.letters.length;i++){grid[y*size+x+i]=anchor.letters[i];}
      final positions=List.generate(anchor.letters.length,(i)=>i)..shuffle(random);
      for(final pos in positions){
        final col=x+pos;
        if(cols.any((c)=>(c-col).abs()<=1))continue;
        for(final word in available){
          if(word==anchor || placements.any((p)=>p.clue==word))continue;
          final at=word.letters.indexOf(anchor.letters[pos]);
          if(at<0 || y-at<0 || y-at+word.letters.length>size)continue;
          final p=WordPlacement(word,col,y-at,0,1);
          placements.add(p);cols.add(col);
          for(var i=0;i<word.letters.length;i++){grid[p.cells(size)[i]]=word.letters[i];}
          break;
        }
        if(placements.length>=4+difficulty)break;
      }
      if(placements.length>=4) return WordPuzzle(size, grid, placements);
    }
    throw StateError('No se pudo construir el crucigrama');
  }
}

class GamePuzzle extends StatefulWidget {
  const GamePuzzle({super.key,required this.kind,required this.prefs,required this.difficulty,required this.onExit});
  final PuzzleKind kind;
  final SharedPreferences prefs;
  final int difficulty;
  final VoidCallback onExit;
  @override State<GamePuzzle> createState()=>_GamePuzzleState();
}

class _GamePuzzleState extends State<GamePuzzle> {
  String get key => 'puzzle-v2-${widget.kind.name}-${widget.difficulty}';
  late CalendarChallenge challenge;
  bool interstitialShown=false;
  String get group=>'puzzle-${widget.kind.name}';
  late int seed;
  List<int> solved=[], chosen=[];
  int step=0, score=0, revealed=0;
  int? first, active;
  bool checked=false, busy=false;
  String message='';
  late Future<GameCatalogue> catalogue;
  final input=TextEditingController();
  int get difficulty=>widget.difficulty;
  late List<BibleClue> deck;
  late List<int> cards;
  WordPuzzle? board;
  bool get puzzleBoard=>widget.kind==PuzzleKind.wordSearch || widget.kind==PuzzleKind.crossword;
  int get total=>puzzleBoard?board!.placements.length:widget.kind==PuzzleKind.memory?deck.length:widget.kind==PuzzleKind.verseOrder?5:deck.length;
  bool get complete=>puzzleBoard || widget.kind==PuzzleKind.memory ? solved.length>=total:step>=total;
  String get source=>challenge.id;

  @override void initState(){
    super.initState(); if(widget.kind==PuzzleKind.verseOrder)catalogue=GameCatalogue.load(); _restore();
    if(complete)WidgetsBinding.instance.addPostFrameCallback((_){if(mounted)unawaited(_finish(showAd:false));});
    unawaited(GameBreakAds.prepare(widget.prefs));
  }
  void _restore(){
    challenge=CalendarChallenge.current(widget.prefs,group,DateTime.now());
    seed=challenge.ordinal*1009+widget.kind.index*37+difficulty*73;
    final raw=widget.prefs.getString(key);
    if(raw!=null){
      try{
        final j=jsonDecode(raw) as Map<String,dynamic>;
        if(j['challenge']!=challenge.id)throw StateError('Nuevo desafío');
        solved=List<int>.from(j['solved'] as List);
        chosen=List<int>.from(j['chosen'] as List);
        step=j['step'] as int;score=j['score'] as int;revealed=j['revealed'] as int;
        checked=j['checked'] as bool;first=j['first'] as int?;active=j['active'] as int?;
      }catch(_){solved=[];chosen=[];step=score=revealed=0;checked=false;first=active=null;}
    }
    _prepare();
  }
  void _prepare(){
    deck=WordPuzzle.calendarDeck(widget.kind,difficulty,challenge.ordinal)..shuffle(Random(seed));
    cards=List.generate(deck.length*2,(i)=>i)..shuffle(Random(seed+1));
    if(widget.kind==PuzzleKind.wordSearch){board=WordPuzzle.search(seed,difficulty,ordinal:challenge.ordinal);}
    if(widget.kind==PuzzleKind.crossword){board=WordPuzzle.calendarCrossword(challenge.ordinal,difficulty);}
  }
  void _save(){
    unawaited(widget.prefs.setString(key,jsonEncode({'seed':seed,'challenge':challenge.id,'solved':solved,'chosen':chosen,
      'step':step,'score':score,'revealed':revealed,'checked':checked,'first':first,'active':active})));
  }
  Future<void> _change(VoidCallback change) async{
    if(busy || complete)return;
    setState((){change();});
    _save();
    if(complete)await _finish();
  }
  Future<void> _finish({bool showAd=true}) async{
    if(busy)return;
    setState(()=>busy=true);
    final finished=challenge;
    try{
      if(await finished.finish(widget.prefs)){
        await GrowthProgress.recordGameRound(widget.prefs,DateTime.now());
        await GameAchievements.award(widget.prefs,source,50+score*10);
      }
      if(showAd&&mounted){
        await WidgetsBinding.instance.endOfFrame;
        if(mounted)interstitialShown=await GameBreakAds.showAfterRound(widget.prefs,context,
          ()=>mounted&&complete&&challenge.id==finished.id);
      }
    }finally{
      if(mounted)setState(()=>busy=false);
    }
  }
  void _new(){
    final next=CalendarChallenge.current(widget.prefs,group,DateTime.now());
    if(next.id==challenge.id){setState(()=>message='No se pudo guardar el avance. Inténtalo otra vez.');return;}
    setState((){
      challenge=next;seed=challenge.ordinal*1009+widget.kind.index*37+difficulty*73;
      solved=[];chosen=[];step=score=revealed=0;first=active=null;checked=false;
      message='';interstitialShown=false;input.clear();_prepare();
    });_save();unawaited(GameBreakAds.prepare(widget.prefs));
  }
  @override void dispose(){input.dispose();super.dispose();}
  Widget _header(String subtitle)=>Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    Row(children:[IconButton(tooltip:'Volver a desafíos',onPressed:busy?null:widget.onExit,icon:const Icon(Icons.arrow_back)),
      Expanded(child:Text(widget.kind.label,style:Theme.of(context).textTheme.headlineSmall))]),
    Text(challenge.label,style:Theme.of(context).textTheme.labelLarge),
    Text(subtitle),const SizedBox(height:8),
    LinearProgressIndicator(value:((puzzleBoard||widget.kind==PuzzleKind.memory?solved.length:step)/total).clamp(0.0,1.0).toDouble()),
    const SizedBox(height:16),
  ]);
  Widget _done()=>Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
    const Icon(Icons.emoji_events_rounded,size:76), const SizedBox(height:12),
    Text('¡Desafío completado!',textAlign:TextAlign.center,style:Theme.of(context).textTheme.headlineMedium),
    Text('Puntuación: $score de $total',textAlign:TextAlign.center),
    if(busy)const Center(child:CircularProgressIndicator()) else ...[
      if(!interstitialShown)RewardOffer(key:ValueKey(source),prefs:widget.prefs,source:source,showUnavailable:true,onChanged:()=>setState((){})),
      FilledButton(onPressed:_new,child:const Text('Siguiente desafío')), if(message.isNotEmpty)Text(message),
      TextButton(onPressed:widget.onExit,child:const Text('Otros desafíos')),
    ],
  ]);
  Widget _grid(WordPuzzle p,{required bool search}){
    final found=solved.expand((i)=>p.placements[i].cells(p.size)).toSet();
    final activeCells=active==null?<int>{}:p.placements[active!].cells(p.size).toSet();
    final colors=Theme.of(context).colorScheme;
    return FittedBox(fit:BoxFit.scaleDown,child:Column(children:List.generate(p.size,(y)=>Row(
      mainAxisSize:MainAxisSize.min,children:List.generate(p.size,(x){
        final i=y*p.size+x, blank=p.grid[i].isEmpty;
        if(blank)return const SizedBox(width:34,height:34);
        final value=search||found.contains(i)?p.grid[i]:'';
        return Semantics(button:true,label:search?'Fila ${y+1}, columna ${x+1}, ${p.grid[i]}':'Fila ${y+1}, columna ${x+1}, ${value.isEmpty?"vacía":value}',
          child:InkWell(onTap:search?()=>_pickSearch(i):()=>_change((){
            final options=List.generate(p.placements.length,(j)=>j).where((j)=>p.placements[j].cells(p.size).contains(i)&&!solved.contains(j)).toList();
            if(options.isNotEmpty){active=options.contains(active)&&options.length>1?options.last:options.first;input.clear();}
          }),child:Container(width:34,height:34,margin:const EdgeInsets.all(0),
            decoration:BoxDecoration(border:Border.all(color:colors.outlineVariant),color:found.contains(i)?colors.primaryContainer:first==i||activeCells.contains(i)?colors.secondaryContainer:colors.surface),
            alignment:Alignment.center,child:Text(value,style:TextStyle(fontSize:17,fontWeight:FontWeight.bold,color:colors.onSurface)))));
      }),
    ))));
  }
  void _pickSearch(int i){
    _change((){
      if(first==null){first=i;message='Toca la última letra de la palabra.';return;}
      final start=first!;first=null;
      final p=board!;
      final a=Point(start%p.size,start~/p.size),b=Point(i%p.size,i~/p.size);
      final dx=b.x-a.x,dy=b.y-a.y;
      if(dx!=0&&dy!=0&&dx.abs()!=dy.abs()){message='Elige una línea recta.';return;}
      final length=max(dx.abs(),dy.abs())+1;
      final cells=List.generate(length,(j)=>(a.y+j*dy.sign)*p.size+a.x+j*dx.sign);
      final guess=cells.map((j)=>p.grid[j]).join();
      final index=p.placements.indexWhere((w)=>w.clue.letters==guess||w.clue.letters==guess.split('').reversed.join());
      if(index>=0&&!solved.contains(index)){solved.add(index);score++;message='¡Palabra encontrada!';}
      else{message='Inténtalo otra vez.';}
    });
  }
  Widget _search()=>Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
    _header('Toca la primera y la última letra de cada palabra. También puedes buscar en diagonal.'),
    _grid(board!,search:true),const SizedBox(height:12),Text(message),
    Wrap(spacing:6,runSpacing:3,children:[
      for(var i=0;i<total;i++) Chip(label:Text(board!.placements[i].clue.letters,style:TextStyle(decoration:solved.contains(i)?TextDecoration.lineThrough:null)),
        avatar:solved.contains(i)?const Icon(Icons.check,size:16):null),
    ]),
  ]);
  void _pickCard(int position){
    if(chosen.length==2||chosen.contains(position)||solved.contains(cards[position]~/2))return;
    _change((){
      chosen.add(position);
      if(chosen.length==2){
        final a=cards[chosen[0]],b=cards[chosen[1]];
        if(a~/2==b~/2){solved.add(a~/2);score++;chosen=[];message='¡Pareja encontrada!';}
        else{message='No coinciden. Vuelve a intentarlo.';}
      }
    });
  }
  Widget _memory()=>Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
    _header('Descubre dos cartas: un personaje y la pista que le corresponde.'),Text(message),
    GridView.builder(shrinkWrap:true,physics:const NeverScrollableScrollPhysics(),gridDelegate:const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount:2,childAspectRatio:1.65,crossAxisSpacing:8,mainAxisSpacing:8),itemCount:cards.length,
      itemBuilder:(context,i){
        final card=cards[i], matched=solved.contains(card~/2), visible=matched||chosen.contains(i);
        final clue=deck[card~/2];
        return OutlinedButton(onPressed:matched||chosen.length==2?null:()=>_pickCard(i),style:OutlinedButton.styleFrom(
          padding:const EdgeInsets.all(7),backgroundColor:matched?Theme.of(context).colorScheme.primaryContainer:visible?Theme.of(context).colorScheme.secondaryContainer:null),
          child:visible?FittedBox(fit:BoxFit.scaleDown,child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:135),child:Text(card.isEven?clue.name:clue.clue,textAlign:TextAlign.center,style:const TextStyle(fontSize:17)))):Semantics(label:'Carta ${i+1}',child:const Icon(Icons.auto_stories_outlined,size:30)));
      }),
    if(chosen.length==2)FilledButton(onPressed:()=>_change((){chosen=[];}),child:const Text('Voltear cartas')),
  ]);
  Widget _verse(GameCatalogue data){
    final verses=data.verseChallenge(challenge.ordinal);
    if(verses.isEmpty)return Column(children:[_header('Has completado todos los desafíos extra disponibles. El próximo día tendrás otro reto.'),TextButton(onPressed:widget.onExit,child:const Text('Otros desafíos'))]);
    final row=verses[step];
    final words=row.text.split(RegExp(r'\s+'));
    final order=List.generate(words.length,(i)=>i)..shuffle(Random(seed+step));
    final answer=chosen.map((i)=>words[i]).join(' ');
    return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      _header('Pregunta ${step+1} de $total · ${row.reference}'),
      Card(child:Padding(padding:const EdgeInsets.all(16),child:Text(answer.isEmpty?'Toca las palabras para reconstruir el versículo.':answer,style:Theme.of(context).textTheme.titleLarge))),
      Wrap(spacing:6,runSpacing:6,children:[
        for(final i in order) FilledButton.tonal(onPressed:checked||chosen.contains(i)?null:()=>_change(()=>chosen.add(i)),child:Text(words[i])),
      ]),
      if(!checked)...[
        TextButton(onPressed:chosen.isEmpty?null:()=>_change(()=>chosen.removeLast()),child:const Text('Deshacer')),
        FilledButton(onPressed:chosen.length!=words.length?null:()=>_change((){
          checked=true;if(answer==words.join(' '))score++;
        }),child:const Text('Comprobar')),
      ]else ...[
        Text(answer==words.join(' ')?'¡Correcto!':'Texto correcto:',style:Theme.of(context).textTheme.titleMedium),
        Text(row.text),
        FilledButton(onPressed:()=>_change((){step++;checked=false;chosen=[];}),child:const Text('Continuar')),
      ],
    ]);
  }
  Widget _who(){
    final clue=deck[step];
    final candidates=clues.where((c)=>c!=clue).toList()..shuffle(Random(seed+step));
    final options=[clue,...candidates.take(1+difficulty)]..shuffle(Random(seed+step+77));
    return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      _header('Personaje ${step+1} de $total · Pistas bíblicas'),
      Card(child:Padding(padding:const EdgeInsets.all(16),child:Text(clue.clue,style:Theme.of(context).textTheme.headlineSmall))),
      if(revealed>=1)Text(clue.second,style:Theme.of(context).textTheme.titleLarge),
      if(revealed>=2)Text(clue.reference),
      TextButton.icon(onPressed:checked||revealed==2?null:()=>_change(()=>revealed++),icon:const Icon(Icons.lightbulb_outline),label:const Text('Otra pista')),
      for(var i=0;i<options.length;i++) OutlinedButton(onPressed:checked?null:()=>_change((){
        chosen=[i];checked=true;if(options[i]==clue)score++;
      }),child:Text(options[i].name)),
      if(checked)...[Text('Respuesta: ${clue.name} · ${clue.reference}'),
        FilledButton(onPressed:()=>_change((){step++;revealed=0;checked=false;chosen=[];}),child:const Text('Continuar'))],
    ]);
  }
  Widget _crossword(){
    final p=board!;
    final selected=active;
    return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      _header('Selecciona una pista y escribe la palabra. Las letras correctas quedan en el tablero.'),
      _grid(p,search:false),
      for(var i=0;i<p.placements.length;i++) ListTile(dense:true,
        selected:selected==i,enabled:!solved.contains(i),
        leading:Icon(solved.contains(i)?Icons.check_circle: i==0?Icons.east:Icons.south),
        title:Text('${i+1}. ${p.placements[i].clue.clue} (${p.placements[i].clue.letters.length})'),
        subtitle:solved.contains(i)?Text(p.placements[i].clue.name):null,
        onTap:()=>_change((){active=i;input.clear();message='';})),
      if(selected!=null&&!solved.contains(selected))...[
        Text('Pista ${selected+1}: ${p.placements[selected].clue.second}'),
        TextField(controller:input,textCapitalization:TextCapitalization.characters,decoration:const InputDecoration(labelText:'Escribe la respuesta',border:OutlineInputBorder()),onSubmitted:(_)=>_submitCrossword()),
        FilledButton(onPressed:_submitCrossword,child:const Text('Comprobar')),
      ],
      Text(message),
    ]);
  }
  void _submitCrossword(){
    if(active==null)return;
    _change((){
      final i=active!;
      if(normalizeWord(input.text)==board!.placements[i].clue.letters){
        solved.add(i);score++;active=null;input.clear();message='¡Correcto!';
      }else{message='Todavía no coincide; intenta de nuevo.';}
    });
  }
  @override Widget build(BuildContext context){
    if(complete)return _done();
    switch(widget.kind){
      case PuzzleKind.wordSearch:return _search();
      case PuzzleKind.memory:return _memory();
      case PuzzleKind.who:return _who();
      case PuzzleKind.crossword:return _crossword();
      case PuzzleKind.verseOrder:return FutureBuilder<GameCatalogue>(future:catalogue,builder:(context,snapshot){
        if(snapshot.hasError)return TextButton(onPressed:widget.onExit,child:const Text('No se pudo cargar. Volver.'));
        if(!snapshot.hasData)return const Center(child:CircularProgressIndicator());
        return _verse(snapshot.data!);
      });
    }
  }
}
