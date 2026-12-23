import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

const reminderChannel = MethodChannel('com.jmappstudios.dios_contigo/reminders');

class ReminderSettings extends StatefulWidget {
  const ReminderSettings({super.key});
  @override State<ReminderSettings> createState()=>_ReminderSettingsState();
}
class _ReminderSettingsState extends State<ReminderSettings> with WidgetsBindingObserver {
  static const slots = [
    ('morning', 'Oración de la mañana', Icons.wb_sunny_outlined, 6),
    ('evening', 'Oración de la noche', Icons.nightlight_round, 21),
    ('afternoon', 'Oración de la tarde', Icons.wb_twilight, 15),
  ];
  final times = slots.map((slot) => TimeOfDay(hour: slot.$4, minute: 0)).toList();
  final enabled = List.filled(slots.length, false);
  bool loading=true,busy=false,allowed=false;
  String? error;
  @override void initState(){super.initState();WidgetsBinding.instance.addObserver(this);refresh();}
  @override void dispose(){WidgetsBinding.instance.removeObserver(this);super.dispose();}
  @override void didChangeAppLifecycleState(AppLifecycleState state){if(state==AppLifecycleState.resumed&&!busy)refresh();}
  Future<void> refresh() async {
    try{
      final data=await reminderChannel.invokeMapMethod<String,dynamic>('status');
      if(!mounted)return;
      setState((){
        allowed=data?['allowed']==true;
        for(int i=0;i<slots.length;i++){
          final key = slots[i].$1;
          enabled[i]=data?[key]==true;
          times[i]=TimeOfDay(hour:data?['${key}Hour'] as int? ?? slots[i].$4,minute:data?['${key}Minute'] as int? ?? 0);
        }
        loading=false;error=null;
      });
    }catch(_){if(mounted)setState((){loading=false;error='No se pudieron consultar los recordatorios.';});}
  }
  Future<void> change(int i,bool on,TimeOfDay t) async {
    setState(()=>busy=true);
    try{
      if(on && await reminderChannel.invokeMethod<bool>('permission')!=true)throw PlatformException(code:'PERMISSION',message:'Permite las notificaciones en Ajustes de Android para recibir recordatorios.');
      await reminderChannel.invokeMethod<void>('configure',{'slot':i,'enabled':on,'hour':t.hour,'minute':t.minute});
      await refresh();
    }catch(e){if(mounted)setState(()=>error=e is PlatformException?e.message:'No se pudo guardar el recordatorio.');}
    finally{if(mounted)setState(()=>busy=false);}
  }
  Future<void> pick(int i) async {
    final t=await showTimePicker(context:context,initialTime:times[i]);
    if(t!=null&&mounted)await change(i,enabled[i],t);
  }
  Future<void> test(int slot)async{
    setState(()=>busy=true);
    try{
      if(await reminderChannel.invokeMethod<bool>('permission')!=true)throw PlatformException(code:'PERMISSION',message:'Activa las notificaciones en Ajustes de Android.');
      final sent=await reminderChannel.invokeMethod<bool>('test', slot);
      if(mounted){await refresh();if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(sent==true?'Notificación de prueba solicitada.':'No se pudo enviar la prueba.')));}
    }catch(e){if(mounted)setState(()=>error=e is PlatformException?e.message:'No se pudo enviar la prueba.');}
    finally{if(mounted)setState(()=>busy=false);}
  }
  @override Widget build(BuildContext context){
    return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      Text('Un momento con Dios',style:Theme.of(context).textTheme.headlineSmall),
      const Text('Tú decides cuándo recibir una invitación a la oración. Sin internet, sin publicidad en los avisos.'),
      const SizedBox(height:12),
      if(loading)const Center(child:CircularProgressIndicator()) else ...[
        for(final i in [0, 2, 1])Card(child:Column(children:[
          SwitchListTile(secondary:Icon(slots[i].$3),title:Text(slots[i].$2),subtitle:Text(enabled[i]?'Activado':'Desactivado'),value:enabled[i],onChanged:busy?null:(v)=>change(i,v,times[i])),
          ListTile(title:const Text('Hora local'),trailing:Text(times[i].format(context)),onTap:busy?null:()=>pick(i)),
        ])),
        OutlinedButton.icon(onPressed:busy?null:()=>test(0),icon:const Icon(Icons.notifications_active_outlined),label:const Text('Probar notificación ahora')),
        TextButton(onPressed:busy?null:()=>test(2),child:const Text('Probar la tarjeta de la tarde')),
        TextButton(onPressed:busy?null:()=>test(1),child:const Text('Probar la oración nocturna')),
        if(!allowed)const Text('Las notificaciones necesitan permiso de Android.'),
        const Text('La hora es aproximada: Android puede retrasar avisos por ahorro de batería. No requiere alarmas exactas.'),
      ],
      if(error!=null)Padding(padding:const EdgeInsets.only(top:12),child:Text(error!,style:TextStyle(color:Theme.of(context).colorScheme.error))),
    ]);
  }
}
