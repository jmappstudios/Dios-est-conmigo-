import 'package:flutter/material.dart';
import 'bible.dart';
import 'games.dart';
import 'reminders.dart';
import 'package:shared_preferences/shared_preferences.dart';
void main() => runApp(const MaterialApp(debugShowCheckedModeBanner:false, home: DiosContigo()));
class DiosContigo extends StatefulWidget {
 const DiosContigo({super.key});
 @override State<DiosContigo> createState()=>_DiosContigoState();
}
class _DiosContigoState extends State<DiosContigo>{
 Widget game()=>GameHub(prefs:prefs!,fontSize:size);
 final moods=['Paz','Gratitud','Preocupación','Tristeza','Esperanza','Fortaleza'];
 final moodPrayers=['Señor, conserva tu paz en mi corazón. Amén.','Gracias, Señor, por las bendiciones de hoy. Amén.','Señor, ayúdame a confiar en ti ante mis preocupaciones. Amén.','Señor, acompáñame en mi tristeza y dame consuelo. Amén.','Señor, renueva mi esperanza cada día. Amén.','Señor, dame fuerzas para afrontar este día. Amén.'];
 int? mood;
 Widget moodPanel()=>Card(child:Padding(padding:const EdgeInsets.all(16),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
 const Text('¿Cómo está tu corazón hoy?',style:TextStyle(fontSize:23,fontWeight:FontWeight.bold)),
 const SizedBox(height:12),
 Wrap(spacing:8,runSpacing:8,children:[for(int i=0;i<moods.length;i++) ChoiceChip(label:Text(moods[i],style:const TextStyle(fontSize:17)),selected:mood==i,onSelected:(v)=>setState(()=>mood=v?i:null))]),
 if(mood!=null) Padding(padding:const EdgeInsets.only(top:16),child:Text(moodPrayers[mood!],style:TextStyle(fontSize:size,height:1.5)))
 ])));
 SharedPreferences? prefs;
 int streak=0;
 @override void initState(){super.initState();restore();loadDailyVerse();}
 Future<void> restore() async {
 final p=await SharedPreferences.getInstance();
 if(!mounted)return;
 final now=DateTime.now();
 final today=DateTime.utc(now.year,now.month,now.day).millisecondsSinceEpoch~/86400000;
 final last=p.getInt('lastDay');
 final old=p.getInt('streak')??0;
 setState((){
 prefs=p;
 streak=last==today?old:last==today-1?old+1:1;
 favorites.addAll(p.getStringList('favorites')??[]);
 size=(p.getDouble('fontSize')??22).clamp(16.0,36.0).toDouble();
 });
 await p.setInt('lastDay',today);
 await p.setInt('streak',streak);
 }
 void toggleFavorite(String text){setState(()=>favorites.contains(text)?favorites.remove(text):favorites.add(text));prefs?.setStringList('favorites',favorites.toList());}
 int page=0; double size=22; final favorites=<String>{};
 String? dailyVerse, dailyReference;
 Future<void> loadDailyVerse() async {
   try {
     final book = await BibleBook.load(day % bibleBookNames.length);
     final chapterIndex = (day ~/ bibleBookNames.length) % book.chapters.length;
     final chapter = book.chapters[chapterIndex];
     final verse = chapter[(day ~/ 11) % chapter.length];
     if (!mounted) return;
     setState(() { dailyVerse = verse.text; dailyReference = '${book.name} ${chapterIndex+1}:${verse.number}'; });
   } catch (_) {
     if (mounted) setState(() { dailyVerse = null; dailyReference = null; });
   }
 }
 final prayers=['Señor, gracias por un nuevo amanecer. Guía mis pasos y bendice a mi familia. Amén.','Señor, gracias por este día. Concédenos una noche de paz. Amén.'];
 final phrases=['Que la paz de Dios acompañe cada paso de tu camino.','Hoy es una nueva oportunidad para agradecer.','Que Dios bendiga tu hogar y a toda tu familia.'];
 int get day=>DateTime.now().difference(DateTime(2020)).inDays;
 Widget entry(String text)=>Card(child:Padding(padding:const EdgeInsets.all(16),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(text,style:TextStyle(fontSize:size,height:1.5)),Align(alignment:Alignment.centerRight,child:IconButton(tooltip:'Favorito',onPressed:()=>toggleFavorite(text),icon:Icon(favorites.contains(text)?Icons.favorite:Icons.favorite_border)))])));
 Widget link(String label,int target,IconData icon)=>Card(child:ListTile(contentPadding:const EdgeInsets.symmetric(horizontal:16,vertical:9),leading:Container(width:48,height:48,decoration:BoxDecoration(color:const Color(0xffe4eee6),borderRadius:BorderRadius.circular(14)),child:Icon(icon,color:const Color(0xff234638),size:26)),title:Text(label,style:const TextStyle(fontSize:19,fontWeight:FontWeight.w600)),trailing:const Icon(Icons.chevron_right),onTap:()=>setState(()=>page=target)));
 Widget streakCard()=>Card(child:Padding(padding:const EdgeInsets.all(18),child:Row(children:[const Icon(Icons.local_fire_department_rounded,color:Color(0xffa66a20),size:38),const SizedBox(width:14),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text('$streak días de constancia',style:const TextStyle(fontSize:21,fontWeight:FontWeight.bold)),const Text('Un momento con Dios cada día.',style:TextStyle(fontSize:16))]))])));
 Widget verseCard() {
  final verse = dailyVerse;
  final reference = dailyReference;
  final favorite = '$reference — $verse';
  return Card(color:const Color(0xff234638),child:Padding(padding:const EdgeInsets.all(22),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    const Text('PALABRA DEL DÍA',style:TextStyle(color:Color(0xfff0d99c),fontWeight:FontWeight.bold,letterSpacing:1.5)),
    const SizedBox(height:14),
    Text(verse ?? 'Cargando palabra del día…',style:TextStyle(color:Colors.white,fontSize:size+2,height:1.5,fontFamily:'serif')),
    if (verse != null && reference != null) Row(children:[Expanded(child:Text('$reference · RVR 1909',style:const TextStyle(color:Color(0xfff0d99c),fontSize:16))),
      IconButton(tooltip:'Guardar versículo',onPressed:()=>toggleFavorite(favorite),icon:Icon(favorites.contains(favorite)?Icons.favorite:Icons.favorite_border,color:Colors.white))])
  ])));
 }
 void changeSize(double v){setState(()=>size=v);prefs?.setDouble('fontSize',v);}
 @override Widget build(BuildContext context){
 final titles=['Inicio','Biblia','Oraciones','Frases','Favoritos','Ajustes','Aprende jugando'];
 final children=<Widget>[
 if(page==0)...[Container(padding:const EdgeInsets.all(24),decoration:BoxDecoration(gradient:const LinearGradient(colors:[Color(0xff163e3c),Color(0xff356a61)]),borderRadius:BorderRadius.circular(24)),child:const Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Icon(Icons.menu_book,color:Color(0xffe5c477),size:36),SizedBox(height:12),Text('Dios bendiga tu día',style:TextStyle(color:Colors.white,fontSize:30,fontWeight:FontWeight.bold)),SizedBox(height:8),Text('Lee, aprende y crece en la Palabra.',style:TextStyle(color:Color(0xffe5c477),fontSize:18))])),const SizedBox(height:12),verseCard(),streakCard(),moodPanel(),const Padding(padding:EdgeInsets.fromLTRB(4,18,4,6),child:Text('Tu espacio de fe',style:TextStyle(fontSize:24,fontWeight:FontWeight.bold))),link('Santa Biblia',1,Icons.menu_book),link('Aprende jugando',6,Icons.emoji_events),link('Oraciones de mañana y noche',2,Icons.wb_sunny),link('Frases de fe',3,Icons.auto_awesome)],
 if(page==2)...[const Text('Buenos días'),entry(prayers[0]),const Text('Buenas noches'),entry(prayers[1])],
 if(page==3)...[const Text('Frase del día'),entry(phrases[day%phrases.length]),for(final p in phrases)entry(p)],
 if(page==4)...[if(favorites.isEmpty)const Text('Aún no tienes favoritos.'),for(final f in favorites.toList())entry(f)],
 if(page==6 && prefs!=null)game(),
 if(page==5)...[Text('Tamaño de letra: ${size.round()}'),Slider(value:size,min:16,max:36,onChanged:changeSize),const Divider(),const ReminderSettings()]];
 return Theme(data:ThemeData(colorScheme:ColorScheme.fromSeed(seedColor:const Color(0xff234638)),useMaterial3:true,scaffoldBackgroundColor:const Color(0xfffaf7ef),cardTheme:CardThemeData(elevation:0,margin:const EdgeInsets.symmetric(vertical:6),color:Colors.white,shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(20))),appBarTheme:const AppBarTheme(backgroundColor:Color(0xfffaf7ef),foregroundColor:Color(0xff183c32),centerTitle:false,titleTextStyle:TextStyle(color:Color(0xff183c32),fontSize:21,fontWeight:FontWeight.bold)),navigationBarTheme:const NavigationBarThemeData(backgroundColor:Colors.white,indicatorColor:Color(0xffdce9df),height:76)),child:page==1 && prefs!=null ? Scaffold(body:SafeArea(child:BibleReader(fontSize:size,favorites:favorites,onFavorite:toggleFavorite,onExit:()=>setState(()=>page=0),onFontSize:changeSize,prefs:prefs!))) : Scaffold(appBar:AppBar(title:Text(page==0?'Dios Contigo':titles[page]),actions:[IconButton(tooltip:'Ajustes y recordatorios',onPressed:()=>setState(()=>page=5),icon:const Icon(Icons.notifications_none_rounded))]),body:SafeArea(child:ListView(padding:const EdgeInsets.all(16),children:prefs==null?[const Center(child:CircularProgressIndicator())]:children)),bottomNavigationBar:NavigationBar(labelBehavior: MediaQuery.textScalerOf(context).scale(12)>16?NavigationDestinationLabelBehavior.alwaysHide:NavigationDestinationLabelBehavior.alwaysShow,selectedIndex:page==6?3:page==4?4:page==2?2:0,onDestinationSelected:(i)=>setState(()=>page=[0,1,2,6,4][i]),destinations:const [NavigationDestination(icon:Icon(Icons.home),label:'Inicio'),NavigationDestination(icon:Icon(Icons.menu_book),label:'Biblia'),NavigationDestination(icon:Icon(Icons.wb_sunny),label:'Orar'),NavigationDestination(icon:Icon(Icons.emoji_events_outlined),label:'Juegos'),NavigationDestination(icon:Icon(Icons.favorite_border),label:'Favoritos')])));}
}
