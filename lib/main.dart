import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'device_media.dart';
import 'devotionals.dart';
import 'expandable_verse.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'bible.dart';
import 'bible_paper.dart';
import 'bible_theme.dart';
import 'bible_welcome.dart';
import 'prayers.dart';
import 'prayer_journey.dart';
import 'games.dart';
import 'ads.dart';
import 'daily_growth.dart';
import 'growth_progress.dart';
import 'prayer_journal.dart';
import 'reminders.dart';
import 'package:shared_preferences/shared_preferences.dart';
void main() => runApp(const MaterialApp(
  debugShowCheckedModeBanner: false,
  locale: Locale('es'),
  supportedLocales: [Locale('es')],
  localizationsDelegates: GlobalMaterialLocalizations.delegates,
  home: DiosContigo(),
));
class DiosContigo extends StatefulWidget {
 const DiosContigo({super.key});
 @override State<DiosContigo> createState()=>_DiosContigoState();
}
class _DiosContigoState extends State<DiosContigo> with WidgetsBindingObserver {
 bool gamePlaying = false;
 Widget game()=>GameHub(prefs:prefs!,fontSize:size,onPlayingChanged:(value) {
   if (mounted && gamePlaying != value) setState(() => gamePlaying = value);
 });
 final moods=['Paz','Gratitud','Preocupación','Tristeza','Esperanza','Fortaleza'];
 final moodPrayers=['Señor, conserva tu paz en mi corazón. Amén.','Gracias, Señor, por las bendiciones de hoy. Amén.','Señor, ayúdame a confiar en ti ante mis preocupaciones. Amén.','Señor, acompáñame en mi tristeza y dame consuelo. Amén.','Señor, renueva mi esperanza cada día. Amén.','Señor, dame fuerzas para afrontar este día. Amén.'];
 int? mood;
 Widget moodPanel()=>Card(child:Padding(padding:const EdgeInsets.all(16),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
 const Text('¿Cómo está tu corazón hoy?',style:TextStyle(fontSize:23,fontWeight:FontWeight.bold)),
 const SizedBox(height:12),
 Wrap(spacing:8,runSpacing:8,children:[for(int i=0;i<moods.length;i++) ChoiceChip(label:Text(moods[i],style:const TextStyle(fontSize:17)),selected:mood==i,onSelected:(v)=>setState(()=>mood=v?i:null))]),
 if(mood!=null)...[
   Padding(padding:const EdgeInsets.only(top:16),child:Text(moodPrayers[mood!],style:TextStyle(fontSize:size,height:1.5))),
   TextButton.icon(
     onPressed: () => openCard(DevotionalText(
       moodPrayers[mood!], moods[mood!], isScripture: false, heading: 'Oración',
     )),
     icon: const Icon(Icons.image_outlined),
     label: const Text('Compartir oración'),
   ),
 ]
 ])));
 SharedPreferences? prefs;
 int streak=0;
 ThemeMode appearance = ThemeMode.light;
 CardMoment cardMoment = CardMoment.morning;
 DateTime? cardDate;
 DevotionalText? cardVerse;
 int returnFromCard = 0;
 PrayerMoment activePrayer = PrayerMoment.morning;
 DateTime prayerDate = DateTime.now();
 DateTime dailyDate = DateTime.now();
 Timer? dailyRefresh;
 final completedPrayers = <String>{};
 bool soundEnabled = true;
 bool easyMode = false;
 int notificationSerial = 0;
 DateTime? welcomeDate;

 void leaveWelcome(int target) {
   final date = welcomeDate;
   if (date == null) return;
   setState(() {
     welcomeDate = null;
     page = target;
   });
   prefs?.setInt('bibleWelcomeDay', localPrayerDay(date));
 }

 @override
 void initState() {
   super.initState();
   WidgetsBinding.instance.addObserver(this);
   WidgetsBinding.instance.addPostFrameCallback((_) { if (mounted) AdsRuntime.start(); });
   reminderChannel.setMethodCallHandler((call) async {
     if (call.method == 'cardAvailable') await readNotificationCard();
   });
   restore();
   loadDailyVerse(dailyDate);
   scheduleDailyRefresh();
 }

 @override
 void dispose() {
   dailyRefresh?.cancel();
   WidgetsBinding.instance.removeObserver(this);
   reminderChannel.setMethodCallHandler(null);
   super.dispose();
 }

 Future<void> readNotificationCard() async {
   try {
     final request = await reminderChannel.invokeMapMethod<String, int>('takeCard');
     final date = request?['date'];
     final slot = request?['slot'];
     if (!mounted || date == null || slot == null ||
         slot < 0 || slot >= PrayerMoment.values.length) return;
     final fixedDay = request?['day'];
     final civil = fixedDay == null ? null :
         DateTime.fromMillisecondsSinceEpoch(fixedDay * 86400000, isUtc: true);
     openPrayer(PrayerMoment.values[slot], date: civil == null
         ? DateTime.fromMillisecondsSinceEpoch(date)
         : DateTime(civil.year, civil.month, civil.day));
   } on MissingPluginException {
     // The Android notification bridge is unavailable on other hosts.
   } on PlatformException {
     // The cards are still available through Frases.
   }
 }

 @override
 void didChangeAppLifecycleState(AppLifecycleState state) {
   if (state != AppLifecycleState.resumed || !mounted) return;
   refreshDailyContent();
 }

 void scheduleDailyRefresh() {
   dailyRefresh?.cancel();
   final now = DateTime.now();
   final midnight = DateTime(now.year, now.month, now.day + 1);
   dailyRefresh = Timer(midnight.difference(now), refreshDailyContent);
 }

 void refreshDailyContent() {
   final now = DateTime.now();
   final changed = localPrayerDay(dailyDate) != localPrayerDay(now);
   setState(() {
     dailyDate = now;
     if (changed) {
       dailyVerse = null;
       dailyReference = null;
       if (welcomeDate != null) welcomeDate = now;
     }
   });
   if (changed) loadDailyVerse(now);
   scheduleDailyRefresh();
 }

 void openPrayer(PrayerMoment moment, {bool readings = false, DateTime? date}) {
   setState(() {
     welcomeDate = null;
     page = readings ? 8 : 7;
     activePrayer = moment;
     prayerDate = date ?? DateTime.now();
     notificationSerial++;
   });
 }

 void openCard(DevotionalText verse, {DateTime? date}) {
   setState(() {
     returnFromCard = page;
     page = 3;
     cardMoment = CardMoment.morning;
     cardDate = date;
     cardVerse = verse;
     notificationSerial++;
   });
 }

 String get prayerCompletion => '${localPrayerDay(prayerDate)}-${activePrayer.name}';

 void completePrayer() {
   setState(() => completedPrayers.add(prayerCompletion));
   prefs?.setStringList('completedPrayers', completedPrayers.toList().reversed.take(90).toList().reversed.toList());
 }

 void setAppearance(ThemeMode? mode) {
   if (mode == null) return;
   setState(() => appearance = mode);
   prefs?.setString('appearance', mode.name);
 }
 Future<void> restore() async {
 final p=await SharedPreferences.getInstance();
 if(!mounted)return;
 final now=DateTime.now();
 final today=DateTime.utc(now.year,now.month,now.day).millisecondsSinceEpoch~/86400000;
 final last=p.getInt('lastDay');
 final old=p.getInt('streak')??0;
 setState((){
 prefs=p;
 appearance = ThemeMode.values.asNameMap()[p.getString('appearance')] ?? ThemeMode.light;
 soundEnabled = p.getBool('soundEnabled') ?? true;
 easyMode = p.getBool('easyReadingMode') ?? false;
 streak=last==today?old:last==today-1?old+1:1;
 favorites.addAll(p.getStringList('favorites')??[]);
 completedPrayers.addAll(p.getStringList('completedPrayers') ?? []);
 size=(p.getDouble('fontSize')??22).clamp(16.0,36.0).toDouble();
 });
 DeviceMedia.setSoundEnabled(soundEnabled);
 await readNotificationCard();
 if (!mounted) return;
 if (page == 0 && p.getInt('bibleWelcomeDay') != today) {
   setState(() => welcomeDate = now);
 }
 await p.setInt('lastDay',today);
 await p.setInt('streak',streak);
 }
 void toggleFavorite(String text){setState(()=>favorites.contains(text)?favorites.remove(text):favorites.add(text));prefs?.setStringList('favorites',favorites.toList());}
 int page=0; double size=22; final favorites=<String>{};
 String? dailyVerse, dailyReference;
 Future<void> loadDailyVerse(DateTime date) async {
   final day = localPrayerDay(date);
   try {
     final verse = await loadDevotional(homeVerseFor(date));
     if (!mounted || localPrayerDay(dailyDate) != day) return;
     setState(() {
       dailyVerse = verse.verse;
       dailyReference = verse.reference;
     });
   } catch (_) {
     if (!mounted || localPrayerDay(dailyDate) != day) return;
     setState(() {
       dailyVerse = null;
       dailyReference = null;
     });
   }
 }
 Widget entry(String text)=>Card(child:Padding(padding:const EdgeInsets.all(16),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(text,style:TextStyle(fontSize:size,height:1.5)),Align(alignment:Alignment.centerRight,child:IconButton(tooltip:'Favorito',onPressed:()=>toggleFavorite(text),icon:Icon(favorites.contains(text)?Icons.favorite:Icons.favorite_border)))])));
 Widget link(String label,int target,IconData icon)=>Builder(builder: (context) {
   final colors = Theme.of(context).colorScheme;
   return Card(child:ListTile(contentPadding:const EdgeInsets.symmetric(horizontal:16,vertical:9),leading:Container(width:48,height:48,decoration:BoxDecoration(color:colors.primaryContainer,borderRadius:BorderRadius.circular(14)),child:Icon(icon,color:colors.onPrimaryContainer,size:26)),title:Text(label,style:TextStyle(fontSize:easyMode?22:19,fontWeight:FontWeight.w600)),trailing:const Icon(Icons.chevron_right),onTap:()=>setState(() {
   page=target;
   if (target == 3) {
     cardDate = null;
     cardVerse = null;
     returnFromCard = 0;
   }
 })));
 });
 Widget verseCard(PrayerMoment moment) {
   final verse = dailyVerse;
   final reference = dailyReference;
   final text = verse != null && reference != null ? DevotionalText(verse, reference) : null;
   const ivory = Color(0xfffff7e7);
   return PrayerCover(asset: moment.imageAsset, child: Column(
     crossAxisAlignment: CrossAxisAlignment.start,
     children: [
       Row(children: [
         const Icon(Icons.local_fire_department_outlined, color: Color(0xffffd291)),
         const SizedBox(width: 7),
         Expanded(child: Text('$streak ${streak == 1 ? 'día' : 'días'} de racha')),
       ]),
       const SizedBox(height: 20),
       const Text('Palabra del día', style: TextStyle(fontWeight: FontWeight.w700)),
       const SizedBox(height: 8),
       ExpandableVerse(verse ?? 'Cargando palabra del día…',
         key: ValueKey((localPrayerDay(dailyDate), reference)),
         style: TextStyle(fontSize: size + 2, height: 1.42)),
       if (text != null) ...[
         const SizedBox(height: 8),
         Text('${text.reference} · RVR 1909', style: const TextStyle(color: Color(0xffffe1a6))),
         Wrap(children: [
           IconButton(tooltip: 'Compartir versículo', color: ivory,
             onPressed: () => openCard(text), icon: const Icon(Icons.share_outlined)),
           IconButton(tooltip: 'Copiar versículo', color: ivory,
             onPressed: () => Clipboard.setData(ClipboardData(text: text.favorite)),
             icon: const Icon(Icons.copy_outlined)),
           IconButton(tooltip: 'Guardar versículo', color: ivory,
             onPressed: () => toggleFavorite(text.favorite),
             icon: Icon(favorites.contains(text.favorite) ? Icons.favorite : Icons.favorite_border)),
         ]),
       ],
     ],
   ));
 }

 Widget startReading(String title, IconData icon, String action, VoidCallback onPressed) =>
   Card(child: Padding(padding: const EdgeInsets.all(18),
     child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
       Row(children: [
         Icon(icon),
         const SizedBox(width: 10),
         Expanded(child: Text(title, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.bold))),
       ]),
       const SizedBox(height: 12),
       FilledButton(onPressed: onPressed, child: Text(action)),
     ]),
   ));

 Widget bibleFact() => Builder(builder: (context) {
   final (fact, reference) = bibleFactFor(dailyDate);
   final colors = Theme.of(context).colorScheme;
   return Card(
     color: colors.primaryContainer,
     child: Padding(padding: const EdgeInsets.all(20), child: Column(
       crossAxisAlignment: CrossAxisAlignment.start,
       children: [
         Text('¿Sabías esto?', style: Theme.of(context).textTheme.titleLarge),
         const SizedBox(height: 8),
         Text(fact, style: const TextStyle(fontSize: 18, height: 1.4)),
         Text(reference, style: Theme.of(context).textTheme.labelLarge),
         TextButton(onPressed: () => setState(() => page = 6), child: const Text('Ir a juegos')),
       ],
     )),
   );
 });
 void changeSize(double v){setState(()=>size=v);prefs?.setDouble('fontSize',v);}
 void setEasyMode(bool enabled) {
   setState(() {
     easyMode = enabled;
     if (enabled && size < 28) size = 28;
   });
   prefs?.setBool('easyReadingMode', enabled);
   prefs?.setDouble('fontSize', size);
 }
 @override Widget build(BuildContext context){
 final welcome = welcomeDate;
 if (welcome != null) {
   return PopScope(
     canPop: false,
     onPopInvokedWithResult: (didPop, _) {
       if (!didPop) leaveWelcome(0);
     },
     child: BibleWelcome(
       date: welcome,
       onBible: () => leaveWelcome(1),
       onContinue: () => leaveWelcome(0),
     ),
   );
 }
 final titles=['Inicio','Biblia','Oraciones','Frases','Favoritos','Ajustes','Aprende jugando','Oración guiada','Lectura bíblica','Mi lectura diaria','Biblia por temas','Mi diario de oración','Reto semanal','Más recursos'];
 final moment = PrayerMoment.forTime(DateTime.now());
 final children=<Widget>[
 if(page==0)...[
   verseCard(moment),
   if (prefs != null && dailyVerse != null && moment != PrayerMoment.afternoon)
     RewardOffer(key:ValueKey('home-${moment.name}'),prefs:prefs!,source:'prayer-${moment.name}'),
   const SizedBox(height: 12),
   startReading('Cinco minutos con Dios', Icons.auto_stories_outlined,
     prefs != null && GrowthProgress.completed(prefs!, dailyDate) ? 'Volver a mi lectura' : 'Mi lectura de hoy',
     () => setState(() => page = 9)),
   link('Santa Biblia',1,Icons.menu_book),
   link('Biblia por temas',10,Icons.search),
   link('Mi diario de oración',11,Icons.edit_note),
   link('Reto semanal',12,Icons.flag_outlined),
   link('Aprende jugando',6,Icons.emoji_events),
   link('Oraciones del día',2,Icons.wb_sunny),
   if (easyMode)
     link('Más recursos',13,Icons.more_horiz)
   else ...[
     startReading(moment.title, Icons.favorite_outline, 'Comenzar oración', () => openPrayer(moment)),
     startReading('Evangelio y Salmo', Icons.menu_book_outlined, 'Abrir lecturas', () => openPrayer(moment, readings: true)),
     link('Frases y tarjetas bíblicas',3,Icons.auto_awesome),
     bibleFact(),
     moodPanel(),
   ],
 ],
 if(page==13)...[
   startReading(moment.title, Icons.favorite_outline, 'Comenzar oración', () => openPrayer(moment)),
   startReading('Evangelio y Salmo', Icons.menu_book_outlined, 'Abrir lecturas', () => openPrayer(moment, readings: true)),
   link('Frases y tarjetas bíblicas',3,Icons.auto_awesome),
   bibleFact(),
   moodPanel(),
 ],
 if(page==2)...[
   AmbientControls(soundEnabled: soundEnabled),
   for (final option in [PrayerMoment.morning, PrayerMoment.afternoon, PrayerMoment.evening])
     startReading(option.title, Icons.favorite_outline, 'Comenzar', () => openPrayer(option)),
 ],
 if(page==3)...[
   DevotionalCards(key: ValueKey(notificationSerial), moment: cardMoment, date: cardDate, initialVerse: cardVerse,
     favorites: favorites, toggleFavorite: toggleFavorite),
 ],
 if(page==7 || page==8) PrayerJourney(
   key: ValueKey((page, notificationSerial)),
   moment: activePrayer,
   date: prayerDate,
   fontSize: size,
   soundEnabled: soundEnabled,
   readingsOnly: page == 8,
   completed: completedPrayers.contains(prayerCompletion),
   onAmen: completePrayer,
   onShare: (title, text) => openCard(
     DevotionalText(text, activePrayer.title, isScripture: false, heading: title),
     date: prayerDate,
   ),
 ),
 if(page==7 && prefs!=null && completedPrayers.contains(prayerCompletion) &&
     localPrayerDay(prayerDate)==localPrayerDay(dailyDate) && activePrayer!=PrayerMoment.afternoon)
   RewardOffer(key:ValueKey(prayerCompletion),prefs:prefs!,source:'prayer-${activePrayer.name}'),
 if(page==4)...[if(favorites.isEmpty)const Text('Aún no tienes favoritos.'),for(final f in favorites.toList())entry(f)],
 if(page==6 && prefs!=null)game(),
 if(page==9 && prefs!=null) DailyFiveMinutePlan(
   key: ValueKey(localPrayerDay(dailyDate)), prefs:prefs!, date:dailyDate, fontSize:size,
   onCompleted: () => setState(() {})),
 if(page==10) TopicalScripture(fontSize:size,favorites:favorites,onFavorite:toggleFavorite),
 if(page==11 && prefs!=null) PrayerJournal(prefs:prefs!,fontSize:size),
 if(page==12 && prefs!=null) WeeklyChallenge(prefs:prefs!,date:dailyDate,
   onPlan: () => setState(() => page=9),
   onGames: () => setState(() => page=6)),
 if(page==5)...[
   DropdownButtonFormField<ThemeMode>(
     initialValue: appearance,
     decoration: const InputDecoration(labelText: 'Apariencia', border: OutlineInputBorder()),
     items: const [
       DropdownMenuItem(value: ThemeMode.system, child: Text('Como el sistema')),
       DropdownMenuItem(value: ThemeMode.light, child: Text('Claro')),
       DropdownMenuItem(value: ThemeMode.dark, child: Text('Oscuro')),
     ],
     onChanged: setAppearance,
   ),
   const SizedBox(height: 12),
   SwitchListTile(
     title: const Text('Sonidos de la aplicación'),
     subtitle: const Text('Música celestial, ambiente y efectos de juego'),
     value: soundEnabled,
     onChanged: (value) {
       setState(() => soundEnabled = value);
       prefs?.setBool('soundEnabled', value);
       DeviceMedia.setSoundEnabled(value);
     },
   ),
   Text('Tamaño de letra: ${size.round()}'),Slider(value:size,min:16,max:36,onChanged:changeSize),const Divider(),const ReminderSettings(),
   const Divider(),
   const AdsPrivacyOptions(),
   SwitchListTile(title: const Text('Modo lectura fácil'),
     subtitle: const Text('Letra más grande, botones amplios e inicio simplificado.'),
     value: easyMode, onChanged: setEasyMode),
 ]];
 final dark = appearance == ThemeMode.dark ||
     (appearance == ThemeMode.system && MediaQuery.platformBrightnessOf(context) == Brightness.dark);
 final baseTheme = bibleTheme(dark ? Brightness.dark : Brightness.light);
 final theme = easyMode ? baseTheme.copyWith(
   textTheme: baseTheme.textTheme.apply(fontSizeFactor: 1.12),
   filledButtonTheme: FilledButtonThemeData(style: (baseTheme.filledButtonTheme.style ?? const ButtonStyle()).copyWith(
     minimumSize: const WidgetStatePropertyAll(Size(64, 56)))),
 ) : baseTheme;
 return PopScope(
   canPop: page == 0,
   onPopInvokedWithResult: (didPop, _) {
     if (!didPop && page != 0) setState(() => page = page == 3 ? returnFromCard : 0);
   },
   child: Theme(data:theme,child:page==1 && prefs!=null ? Scaffold(body:SafeArea(child:Column(children:[const FixedBanner(),Expanded(child:BibleReader(fontSize:size,favorites:favorites,onFavorite:toggleFavorite,onExit:()=>setState(()=>page=0),onFontSize:changeSize,prefs:prefs!))]))) : Scaffold(appBar:AppBar(leading: page >= 7 || (page == 3 && returnFromCard != 0) ? BackButton(onPressed: () => setState(() => page = page == 3 ? returnFromCard : 0)) : null,title:Text(page==0?'Dios Contigo':titles[page]),actions:[IconButton(tooltip:'Ajustes y recordatorios',onPressed:()=>setState(()=>page=5),icon:const Icon(Icons.notifications_none_rounded))]),body:SafeArea(child:CustomPaint(
   painter: BiblePaper(dark: dark),
   child: Column(children:[
     if (page==0 || page==2 || page==4 || (page==6 && !gamePlaying)) const FixedBanner(),
     Expanded(child:ListView(key:ValueKey((page,notificationSerial)),padding:const EdgeInsets.fromLTRB(22, 16, 16, 16),children:prefs==null?[const Center(child:CircularProgressIndicator())]:children)),
   ]),
 )),bottomNavigationBar:NavigationBar(labelBehavior: MediaQuery.textScalerOf(context).scale(12)>16?NavigationDestinationLabelBehavior.alwaysHide:NavigationDestinationLabelBehavior.alwaysShow,selectedIndex:(page==6||page==12)?3:page==4?4:(page==2||page==7||page==8)?2:0,onDestinationSelected:(i)=>setState(()=>page=[0,1,2,6,4][i]),destinations:const [NavigationDestination(icon:Icon(Icons.home),label:'Inicio'),NavigationDestination(icon:Icon(Icons.menu_book),label:'Biblia'),NavigationDestination(icon:Icon(Icons.wb_sunny),label:'Orar'),NavigationDestination(icon:Icon(Icons.emoji_events_outlined),label:'Juegos'),NavigationDestination(icon:Icon(Icons.favorite_border),label:'Favoritos')]))));}
}
