
import 'dart:convert';
import 'bible_paper.dart';
import 'bible_theme.dart';
import 'bible_search.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

const bibleBookNames = <String>["Génesis","Éxodo","Levítico","Números","Deuteronomio","Josué","Jueces","Rut","1 Samuel","2 Samuel","1 Reyes","2 Reyes","1 Crónicas","2 Crónicas","Esdras","Nehemías","Ester","Job","Salmos","Proverbios","Eclesiastés","Cantares","Isaías","Jeremías","Lamentaciones","Ezequiel","Daniel","Oseas","Joel","Amós","Abdías","Jonás","Miqueas","Nahúm","Habacuc","Sofonías","Hageo","Zacarías","Malaquías","Mateo","Marcos","Lucas","Juan","Hechos","Romanos","1 Corintios","2 Corintios","Gálatas","Efesios","Filipenses","Colosenses","1 Tesalonicenses","2 Tesalonicenses","1 Timoteo","2 Timoteo","Tito","Filemón","Hebreos","Santiago","1 Pedro","2 Pedro","1 Juan","2 Juan","3 Juan","Judas","Apocalipsis"];
const bibleVerseCounts = <int>[1533,1213,859,1286,959,658,618,85,809,694,816,719,942,821,280,406,167,1061,2461,915,222,117,1292,1364,154,1273,357,196,73,146,21,47,105,47,56,53,38,211,55,1071,678,1151,879,1006,433,437,256,149,155,104,95,89,47,113,83,46,25,303,108,105,61,105,13,14,25,404];
const bibleChapterCounts = <int>[50,40,27,36,34,24,21,4,31,24,22,25,29,36,10,13,10,42,150,31,12,8,66,52,5,48,12,14,3,9,1,4,7,3,3,3,2,14,4,28,16,24,21,28,16,16,13,6,6,4,4,5,3,6,4,3,1,13,5,5,3,5,1,1,1,22];

class BibleVerse {
  final int number;
  final String text;
  const BibleVerse(this.number, this.text);
}
class BibleBook {
  final String name;
  final List<List<BibleVerse>> chapters;
  const BibleBook(this.name, this.chapters);
  static Future<BibleBook> load(int index) async {
    final file = (index + 1).toString().padLeft(2, '0');
    final data = jsonDecode(await rootBundle.loadString('assets/bible/$file.json')) as Map<String, dynamic>;
    final chapters = (data['chapters'] as List).map((chapter) =>
      (chapter as List).map((verse) => BibleVerse(verse[0] as int, verse[1] as String)).toList()
    ).toList();
    return BibleBook(data['name'] as String, chapters);
  }
}
class VerseAudio {
  static const channel = MethodChannel('com.jmappstudios.dios_contigo/verse_audio');
  static Future<void> speak(String text) => channel.invokeMethod<void>('speak', {'text': text});
  static Future<void> stop() async {
    try { await channel.invokeMethod<void>('stop'); } catch (_) { /* no active native engine */ }
  }
}
class BibleReader extends StatefulWidget {
  const BibleReader({super.key, required this.fontSize, required this.favorites, required this.onFavorite, required this.onExit, required this.onFontSize, required this.prefs});
  final double fontSize;
  final Set<String> favorites;
  final ValueChanged<String> onFavorite;
  final VoidCallback onExit;
  final ValueChanged<double> onFontSize;
  final SharedPreferences prefs;
  @override State<BibleReader> createState() => _BibleReaderState();
}
class _BibleReaderState extends State<BibleReader> {
  late int bookIndex = (widget.prefs.getInt('readerBook') ?? 0).clamp(0,65).toInt();
  late int chapterIndex = (widget.prefs.getInt('readerChapter') ?? 0).clamp(0,bibleChapterCounts[bookIndex]-1).toInt();
  late Future<BibleBook> book = BibleBook.load(bookIndex);
  bool? paperOverride;
  bool get darkPage => paperOverride ?? widget.prefs.getBool('readerDark') ?? (Theme.of(context).brightness == Brightness.dark);
  final scroll = ScrollController();
  int? highlighted;
  int? searchVerse;

  Future<void> search() async {
    await VerseAudio.stop();
    if (!mounted) return;
    final match = await showSearch(context: context, delegate: BibleSearch(bibleTheme(darkPage ? Brightness.dark : Brightness.light)));
    if (match != null && mounted) {
      navigate(match.$1, match.$2);
      setState(() => searchVerse = match.$3.number);
    }
  }
  @override void dispose() { VerseAudio.stop(); scroll.dispose(); super.dispose(); }
  void navigate(int b,int c) {
    VerseAudio.stop();
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    setState(() {
      if (b != bookIndex) book = BibleBook.load(b);
      bookIndex=b; chapterIndex=c; highlighted=null; searchVerse=null;
    });
    widget.prefs.setInt('readerBook',b);
    widget.prefs.setInt('readerChapter',c);
    if(scroll.hasClients) scroll.jumpTo(0);
  }
  void move(int delta) {
    final next=chapterIndex+delta;
    if(next<0 && bookIndex>0) {navigate(bookIndex-1,bibleChapterCounts[bookIndex-1]-1);}
    else if(next>=bibleChapterCounts[bookIndex] && bookIndex<65) {navigate(bookIndex+1,0);}
    else if(next>=0 && next<bibleChapterCounts[bookIndex]) {navigate(bookIndex,next);}
  }
  Future<void> speak(String text) async {
    try { await VerseAudio.speak(text); }
    catch (error) {
      if (!mounted) return;
      final message = error is PlatformException ? error.message : null;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.fromLTRB(12, 0, 12, 72),
          content: Text(message ?? 'Audio no disponible'),
        ));
    }
  }
  Future<void> choose() async {
    int b=bookIndex;
    final result=await showModalBottomSheet<(int,int)>(context:context,isScrollControlled:true,builder:(context)=>StatefulBuilder(builder:(context,change)=>SafeArea(child:Padding(
      padding:const EdgeInsets.all(20),child:SizedBox(height:MediaQuery.sizeOf(context).height*.70,child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Text('Explora la Biblia',style:Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height:12),
        DropdownButtonFormField<int>(initialValue:b,isExpanded:true,decoration:const InputDecoration(labelText:'Libro',border:OutlineInputBorder()),items:[for(int i=0;i<66;i++) DropdownMenuItem(value:i,child:Text(bibleBookNames[i]))],onChanged:(i){if(i!=null)change(()=>b=i);}),
        const SizedBox(height:14),Text(b<39?'Antiguo Testamento':'Nuevo Testamento'),const SizedBox(height:8),
        Expanded(child:GridView.builder(gridDelegate:const SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent:62,mainAxisSpacing:8,crossAxisSpacing:8),itemCount:bibleChapterCounts[b],itemBuilder:(context,i)=>OutlinedButton(style:OutlinedButton.styleFrom(padding:EdgeInsets.zero,backgroundColor:b==bookIndex&&i==chapterIndex?Theme.of(context).colorScheme.primaryContainer:null),onPressed:()=>Navigator.pop(context,(b,i)),child:Text('${i+1}')))),
      ]))))));
    if(result!=null&&mounted)navigate(result.$1,result.$2);
  }
  Future<void> settings() async {
    await showModalBottomSheet<void>(context:context,isScrollControlled:true,builder:(context)=>StatefulBuilder(builder:(context,change)=>SafeArea(child:SingleChildScrollView(child:Padding(padding:const EdgeInsets.all(20),child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.start,children:[
      Text('Tu lectura',style:Theme.of(context).textTheme.headlineSmall),
      Text('Tamaño de letra: ${widget.fontSize.round()}'),Slider(value:widget.fontSize,min:16,max:36,onChanged:(v){widget.onFontSize(v);change((){});}),
      SwitchListTile(title:const Text('Papel oscuro'),value:darkPage,onChanged:(v){setState(()=>paperOverride=v);widget.prefs.setBool('readerDark',v);change((){});}),
      if(paperOverride != null || widget.prefs.containsKey('readerDark'))
        TextButton(onPressed:() {
          widget.prefs.remove('readerDark');
          setState(()=>paperOverride=null);
          change((){});
        },child:const Text('Usar apariencia de la aplicación')),

      const Text('Reina-Valera 1909 · 66 libros sin conexión. Audio: voz española instalada en Android. Texto de dominio público, edición digital BibleAquifer.'),
    ]))))));
  }
  @override Widget build(BuildContext context) {
    final theme = bibleTheme(darkPage ? Brightness.dark : Brightness.light);
    final ink = theme.colorScheme.onSurface;
    final accent = theme.colorScheme.primary;
    return Theme(data: theme, child: CustomPaint(
      painter: BiblePaper(dark: darkPage),
      child: Column(children: [
      Padding(padding:const EdgeInsets.fromLTRB(8,8,8,4),child:Row(children:[
        IconButton(tooltip:'Volver a inicio',onPressed:widget.onExit,icon:Icon(Icons.arrow_back,color:ink)),
        Expanded(child:InkWell(onTap:choose,borderRadius:BorderRadius.circular(12),child:Padding(padding:const EdgeInsets.symmetric(vertical:8),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Text('${bibleBookNames[bookIndex]} ${chapterIndex+1}  ▾',style:TextStyle(color:ink,fontSize:19,fontWeight:FontWeight.bold),maxLines:1,overflow:TextOverflow.ellipsis),
          Text('RVR 1909 · Sin conexión',style:TextStyle(color:accent,fontSize:11)),
        ])))),
        IconButton(tooltip:'Buscar en la Biblia',onPressed:search,icon:Icon(Icons.search,color:ink)),
        IconButton(tooltip:'Opciones de lectura',onPressed:settings,icon:Icon(Icons.tune,color:ink)),
      ])),
      Divider(height:1,color:accent.withValues(alpha:.25)),
      Expanded(child:FutureBuilder<BibleBook>(future:book,builder:(context,snapshot){
        if(snapshot.connectionState!=ConnectionState.done)return const Center(child:CircularProgressIndicator());
        if(snapshot.hasError||!snapshot.hasData)return Center(child:TextButton(onPressed:()=>setState(()=>book=BibleBook.load(bookIndex)),child:const Text('Reintentar lectura')));
        final data=snapshot.data!;
        final chapter=data.chapters[chapterIndex];
        final start = searchVerse == null ? 0 : chapter.indexWhere((verse) => verse.number == searchVerse);
        final verses = start > 0 ? chapter.sublist(start) : chapter;
        return ListView.builder(controller:scroll,padding:const EdgeInsets.fromLTRB(22,22,22,26),itemCount:verses.length+1+(start>0?1:0),itemBuilder:(context,position){
          if(start>0 && position==0) return TextButton(
            onPressed:()=>setState((){searchVerse=null; highlighted=null;}),
            child:const Text('Ver desde el inicio del capítulo'),
          );
          final i = start>0 ? position-1 : position;
          if(i==verses.length)return Padding(padding:const EdgeInsets.only(top:16),child:Text('FIN DEL CAPÍTULO',textAlign:TextAlign.center,style:TextStyle(color:accent,letterSpacing:2,fontSize:11)));
          final verse=verses[i];
          final reference='${data.name} ${chapterIndex+1}:${verse.number}';
          final favorite='$reference — ${verse.text}';
          final saved=widget.favorites.contains(favorite);
          return InkWell(onTap:()=>setState(()=>highlighted=highlighted==i?null:i),borderRadius:BorderRadius.circular(8),child:Padding(padding:const EdgeInsets.symmetric(vertical:10),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
            Text.rich(TextSpan(style:TextStyle(fontFamily:'serif',color:ink,fontSize:widget.fontSize,height:1.75),children:[
              TextSpan(text:'${verse.number}  ',style:TextStyle(fontFamily:'sans-serif',fontSize:widget.fontSize*.68,fontWeight:FontWeight.w700,color:accent)),
              TextSpan(text:verse.text),
              if(saved)TextSpan(text:'  ◆',style:TextStyle(fontSize:12,color:accent)),
            ])),
            if(highlighted==i)Wrap(spacing:8,children:[
              TextButton.icon(onPressed:()=>widget.onFavorite(favorite),icon:Icon(saved?Icons.bookmark:Icons.bookmark_border),label:Text(saved?'Guardado':'Guardar')),
              TextButton.icon(onPressed:()=>speak(verse.text),icon:const Icon(Icons.volume_up_outlined),label:const Text('Escuchar')),
              TextButton.icon(onPressed:()=>Clipboard.setData(ClipboardData(text:favorite)),icon:const Icon(Icons.copy),label:const Text('Copiar')),
            ]),
          ])));
        });
      })),
      Divider(height:1,color:accent.withValues(alpha:.25)),
      Padding(padding:const EdgeInsets.fromLTRB(8,6,8,8),child:Row(children:[
        IconButton(tooltip:'Capítulo anterior',onPressed:bookIndex==0&&chapterIndex==0?null:()=>move(-1),icon:Icon(Icons.arrow_back_ios_new,color:ink,size:19)),
        Expanded(child:FutureBuilder<BibleBook>(future:book,builder:(context,s){
          final ready=s.connectionState==ConnectionState.done&&s.hasData;
          return Row(mainAxisAlignment:MainAxisAlignment.center,children:[
            IconButton.filledTonal(tooltip:'Escuchar capítulo',onPressed:ready?()=>speak(s.data!.chapters[chapterIndex].map((v)=>v.text).join(' ')):null,icon:const Icon(Icons.play_arrow)),
            IconButton(tooltip:'Detener audio',onPressed:()=>VerseAudio.stop(),icon:Icon(Icons.stop_circle_outlined,color:ink)),
          ]);
        })),
        IconButton(tooltip:'Capítulo siguiente',onPressed:bookIndex==65&&chapterIndex==21?null:()=>move(1),icon:Icon(Icons.arrow_forward_ios,color:ink,size:19)),
      ])),
    ])));
  }
}
