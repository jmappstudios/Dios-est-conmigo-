import 'dart:math';
import 'package:shared_preferences/shared_preferences.dart';

/// The first 365 ordinals are reserved for calendar days. Extra rounds use a
/// separate increasing sequence, so winning today never consumes tomorrow.
class CalendarChallenge {
  final String group;
  final int day, ordinal, extras, completedToday;
  const CalendarChallenge(this.group,this.day,this.ordinal,this.extras,this.completedToday);
  static int civilDay(DateTime date)=>DateTime.utc(date.year,date.month,date.day)
    .difference(DateTime.utc(1970)).inDays;
  static String _key(String group)=>'calendarGame-v1-$group';
  bool get daily=>completedToday==0;
  String get id=>'$group-$day-$ordinal';
  String get label=>daily?'Desafío de hoy':'Desafío extra ${completedToday}';
  static CalendarChallenge current(SharedPreferences prefs,String group,DateTime date){
    final day=civilDay(date);
    final data=prefs.getStringList(_key(group))??[];
    final previous=data.isNotEmpty?int.tryParse(data[0]):null;
    final extras=data.length>1?max(0,int.tryParse(data[1])??0):0;
    final completed=previous==day&&data.length>2?max(0,int.tryParse(data[2])??0):0;
    return CalendarChallenge(group,day,completed==0?day%365:365+extras,extras,completed);
  }
  Future<bool> finish(SharedPreferences prefs) async {
    final date=DateTime.utc(1970).add(Duration(days:day));
    final now=current(prefs,group,date);
    // Re-opening a saved result cannot advance or award the challenge twice.
    final record=prefs.getStringList(_key(group))??[];
    if(record.isNotEmpty&&(int.tryParse(record[0])??day)>day)return false;
    if(now.ordinal!=ordinal||now.completedToday!=completedToday)return false;
    return prefs.setStringList(_key(group),['$day','${extras+(daily?0:1)}','${completedToday+1}']);
  }
}

/// A one-to-one permutation of combinations. Unlike reshuffling a small deck,
/// this guarantees that each ordinal gets a different unordered clue set
/// until the finite catalogue has been exhausted.
class ChallengeCombinations {
  static int count(int n,int k){
    if(k<0||k>n)return 0;
    k=min(k,n-k);
    var out=1;
    for(var i=1;i<=k;i++){out=out*(n-k+i)~/i;}
    return out;
  }
  static int _gcd(int a,int b){while(b!=0){final t=b;b=a%b;a=t;}return a.abs();}
  static List<T> select<T>(List<T> values,int k,int ordinal,{int salt=0}){
    final total=count(values.length,k);
    if(total<1)throw StateError('Catálogo insuficiente');
    var step=104729;
    while(_gcd(step,total)!=1){step+=2;}
    var rank=(ordinal*step+salt)%total;
    final out=<T>[];
    var start=0;
    for(var remaining=k;remaining>0;remaining--){
      for(var i=start;i<=values.length-remaining;i++){
        final block=count(values.length-i-1,remaining-1);
        if(rank<block){out.add(values[i]);start=i+1;break;}
        rank-=block;
      }
    }
    return out;
  }
}
