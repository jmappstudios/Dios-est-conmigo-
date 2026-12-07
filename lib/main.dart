import 'package:flutter/material.dart';
void main() => runApp(const MaterialApp(debugShowCheckedModeBanner:false, home: DiosContigo()));
class DiosContigo extends StatefulWidget {
 const DiosContigo({super.key});
 @override State<DiosContigo> createState()=>_DiosContigoState();
}
class _DiosContigoState extends State<DiosContigo>{
 int page=0; double size=22; final favorites=<String>{};
 TimeOfDay morning=const TimeOfDay(hour:6,minute:0), evening=const TimeOfDay(hour:21,minute:0);
 final verses=['Jehová es mi pastor; nada me faltará.','En lugares de delicados pastos me hará yacer: Junto á aguas de reposo me pastoreará.','Confortará mi alma; Guiárame por sendas de justicia por amor de su nombre.'];
 final prayers=['Señor, gracias por un nuevo amanecer. Guía mis pasos y bendice a mi familia. Amén.','Señor, gracias por este día. Concédenos una noche de paz. Amén.'];
 final phrases=['Que la paz de Dios acompañe cada paso de tu camino.','Hoy es una nueva oportunidad para agradecer.','Que Dios bendiga tu hogar y a toda tu familia.'];
 int get day=>DateTime.now().difference(DateTime(2020)).inDays;
 Widget entry(String text)=>Card(child:Padding(padding:const EdgeInsets.all(16),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(text,style:TextStyle(fontSize:size,height:1.5)),Align(alignment:Alignment.centerRight,child:IconButton(tooltip:'Favorito',onPressed:()=>setState(()=>favorites.contains(text)?favorites.remove(text):favorites.add(text)),icon:Icon(favorites.contains(text)?Icons.favorite:Icons.favorite_border)))])));
 Widget link(String label,int target,IconData icon)=>Card(child:ListTile(leading:Icon(icon),title:Text(label,style:const TextStyle(fontSize:20)),trailing:const Icon(Icons.chevron_right),onTap:()=>setState(()=>page=target)));
 Future<void> time(bool am) async {final t=await showTimePicker(context:context,initialTime:am?morning:evening);if(t!=null&&mounted)setState((){if(am){morning=t;}else{evening=t;}});}
 @override Widget build(BuildContext context){
 final titles=['Inicio','Biblia','Oraciones','Frases','Favoritos','Ajustes'];
 final children=<Widget>[
 if(page==0)...[const Text('¡Dios bendiga tu día!',style:TextStyle(fontSize:28,fontWeight:FontWeight.bold)),const Text('Versículo del día · muestra'),entry(verses[day%verses.length]),link('Santa Biblia',1,Icons.menu_book),link('Oraciones de mañana y noche',2,Icons.wb_sunny),link('Frases de fe',3,Icons.auto_awesome)],
 if(page==1)...[const Text('Salmos 23:1–3 · RVR 1909 (muestra)'),for(final v in verses)entry(v)],
 if(page==2)...[const Text('Buenos días'),entry(prayers[0]),const Text('Buenas noches'),entry(prayers[1])],
 if(page==3)...[const Text('Frase del día'),entry(phrases[day%phrases.length]),for(final p in phrases)entry(p)],
 if(page==4)...[if(favorites.isEmpty)const Text('Aún no tienes favoritos.'),for(final f in favorites.toList())entry(f)],
 if(page==5)...[Text('Tamaño de letra: ${size.round()}'),Slider(value:size,min:16,max:36,onChanged:(v)=>setState(()=>size=v)),ListTile(title:const Text('Hora de la mañana'),subtitle:Text(morning.format(context)),onTap:()=>time(true)),ListTile(title:const Text('Hora de la noche'),subtitle:Text(evening.format(context)),onTap:()=>time(false)),const Text('Ajustes de muestra: las notificaciones y el guardado permanente todavía no están activos.')]];
 return Theme(data:ThemeData(colorScheme:ColorScheme.fromSeed(seedColor:const Color(0xff234638)),useMaterial3:true,scaffoldBackgroundColor:const Color(0xfffaf7ef)),child:Scaffold(appBar:AppBar(title:Text('Dios Contigo · ${titles[page]}'),actions:[IconButton(tooltip:'Ajustes',onPressed:()=>setState(()=>page=5),icon:const Icon(Icons.settings))]),body:SafeArea(child:ListView(padding:const EdgeInsets.all(16),children:children)),bottomNavigationBar:NavigationBar(selectedIndex:page==5?0:page,onDestinationSelected:(i)=>setState(()=>page=i),destinations:const [NavigationDestination(icon:Icon(Icons.home),label:'Inicio'),NavigationDestination(icon:Icon(Icons.menu_book),label:'Biblia'),NavigationDestination(icon:Icon(Icons.wb_sunny),label:'Orar'),NavigationDestination(icon:Icon(Icons.auto_awesome),label:'Frases'),NavigationDestination(icon:Icon(Icons.favorite_border),label:'Favoritos')])));}
}
