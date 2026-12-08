import 'dart:convert';

import 'package:flutter/services.dart';

enum PrayerMoment {
  morning('Oración de la mañana'),
  evening('Oración nocturna'),
  afternoon('Oración de la tarde');

  const PrayerMoment(this.title);
  final String title;
}

Future<Map<PrayerMoment, String>> loadPrayers() async {
  final data = jsonDecode(await rootBundle.loadString('assets/prayers.json'))
      as Map<String, dynamic>;
  return {for (final moment in PrayerMoment.values) moment: data[moment.name] as String};
}
