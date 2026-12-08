import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dios_contigo/main.dart';
import 'package:dios_contigo/reminders.dart';

void main() {
  test('app entry point is present', () { expect(const DiosContigo(),isA<StatefulWidget>()); });
  testWidgets('reminders request permission and save a morning schedule',(tester)async{
    const channel=MethodChannel('com.jmappstudios.dios_contigo/reminders');
    var enabled=false;
    final calls=<String>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel,(call)async{
      calls.add(call.method);
      if(call.method=='status')return {'allowed':true,'morning':enabled,'evening':false,'morningHour':6,'morningMinute':0,'eveningHour':21,'eveningMinute':0};
      if(call.method=='permission')return true;
      if(call.method=='configure'){
        expect(call.arguments,{'slot':0,'enabled':true,'hour':6,'minute':0});
        enabled=true;
      }
      return null;
    });
    await tester.pumpWidget(const MaterialApp(home:Scaffold(body:SingleChildScrollView(child:ReminderSettings()))));
    await tester.pumpAndSettle();
    expect(find.byType(SwitchListTile),findsNWidgets(3));
    await tester.tap(find.byType(SwitchListTile).first);
    await tester.pumpAndSettle();
    expect(calls,containsAllInOrder(['status','permission','configure','status']));
    expect(tester.widget<SwitchListTile>(find.byType(SwitchListTile).first).value,isTrue);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel,null);
  });
}
