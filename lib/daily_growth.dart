import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'bible.dart';
import 'devotionals.dart';
import 'growth_progress.dart';
import 'prayers.dart';

class DailyFiveMinutePlan extends StatefulWidget {
  const DailyFiveMinutePlan({super.key, required this.prefs, required this.date,
    required this.fontSize, required this.onCompleted});

  final SharedPreferences prefs;
  final DateTime date;
  final double fontSize;
  final VoidCallback onCompleted;

  @override
  State<DailyFiveMinutePlan> createState() => _DailyFiveMinutePlanState();
}

class _DailyFiveMinutePlanState extends State<DailyFiveMinutePlan> {
  late final verse = loadDevotional(homeVerseFor(widget.date));
  late final prayer = loadPrayer(PrayerMoment.morning, widget.date);
  late bool completed = GrowthProgress.completed(widget.prefs, widget.date);
  final checked = <int>{};
  bool saving = false;

  Future<void> finish() async {
    setState(() => saving = true);
    var saved = false;
    try {
      saved = await GrowthProgress.complete(widget.prefs, widget.date);
    } catch (_) {
      // Leave the session available to retry if local storage fails.
    }
    if (!mounted) return;
    setState(() {
      completed = saved;
      saving = false;
    });
    if (saved) {
      widget.onCompleted();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudo guardar. Inténtalo de nuevo.')),
      );
    }
  }

  Widget step(int index, String title, String content, {String? reference}) =>
      Card(child: Padding(padding: const EdgeInsets.all(18),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(title, style: Theme.of(context).textTheme.titleLarge),
          if (reference != null) Text(reference, style: Theme.of(context).textTheme.labelLarge),
          const SizedBox(height: 12),
          Text(content, style: TextStyle(fontFamily: 'serif', fontSize: widget.fontSize, height: 1.55)),
          const SizedBox(height: 12),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Listo'),
            value: completed || checked.contains(index),
            onChanged: completed || saving ? null : (value) => setState(() {
              if (value == true) { checked.add(index); } else { checked.remove(index); }
            }),
          ),
        ]),
      ));

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text('Cinco minutos con Dios', style: Theme.of(context).textTheme.headlineSmall),
      const Text('Lee, reflexiona y ora a tu ritmo. No necesitas conexión.'),
      const SizedBox(height: 16),
      LinearProgressIndicator(value: completed ? 1 : checked.length / 3,
        semanticsLabel: 'Progreso de la lectura diaria'),
      const SizedBox(height: 12),
      FutureBuilder<DevotionalText>(future: verse, builder: (context, snapshot) {
        if (snapshot.hasError) return const Text('No se pudo abrir el versículo.');
        final data = snapshot.data;
        if (data == null) return const Center(child: CircularProgressIndicator());
        return step(0, 'Lee la Palabra', data.verse, reference: '${data.reference} · RVR 1909');
      }),
      FutureBuilder<PrayerReading>(future: prayer, builder: (context, snapshot) {
        if (snapshot.hasError) return const Text('No se pudo abrir la reflexión y la oración.');
        final data = snapshot.data;
        if (data == null) return const Center(child: CircularProgressIndicator());
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          step(1, 'Reflexiona', data.meditation),
          step(2, 'Ora', data.prayer),
        ]);
      }),
      const SizedBox(height: 12),
      if (completed)
        const Card(child: ListTile(leading: Icon(Icons.check_circle_outline),
          title: Text('Lectura de hoy completada'), subtitle: Text('Mañana habrá una nueva lectura.')))
      else
        FilledButton.icon(onPressed: checked.length == 3 && !saving ? finish : null,
          icon: const Icon(Icons.check), label: const Text('Completar mi momento con Dios')),
    ],
  );
}

class WeeklyChallenge extends StatelessWidget {
  const WeeklyChallenge({super.key, required this.prefs, required this.date,
    required this.onPlan, required this.onGames});

  final SharedPreferences prefs;
  final DateTime date;
  final VoidCallback onPlan, onGames;

  Widget goal(BuildContext context, String title, int progress, int target, IconData icon,
      String action, VoidCallback onPressed) => Card(child: Padding(
    padding: const EdgeInsets.all(20),
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        Icon(icon),
        const SizedBox(width: 12),
        Expanded(child: Text(title, style: Theme.of(context).textTheme.titleMedium)),
        Text('${progress.clamp(0, target)}/$target'),
      ]),
      const SizedBox(height: 12),
      LinearProgressIndicator(value: (progress / target).clamp(0.0, 1.0).toDouble(),
        semanticsLabel: title),
      const SizedBox(height: 12),
      if (progress >= target)
        const Text('Meta alcanzada. ¡Buen trabajo!')
      else FilledButton.tonal(onPressed: onPressed, child: Text(action)),
    ]),
  ));

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text('Crece a tu ritmo', style: Theme.of(context).textTheme.headlineSmall),
      const Text('Metas personales y opcionales. Cada lunes comienza una nueva semana.'),
      goal(context, 'Completa tres lecturas diarias',
        GrowthProgress.sessionsThisWeek(prefs, date), GrowthProgress.dayGoal,
        Icons.menu_book_outlined, 'Ir a mi lectura', onPlan),
      goal(context, 'Termina tres rondas de juegos',
        GrowthProgress.roundsThisWeek(prefs, date), GrowthProgress.gameGoal,
        Icons.emoji_events_outlined, 'Ir a juegos', onGames),
      const Padding(padding: EdgeInsets.all(12),
        child: Text('Tu progreso es personal. No hay clasificación ni penalizaciones por descansar.')),
    ],
  );
}

const scriptureTopics = <String, List<List<int>>>{
  'Paz': [[42,14,27,27], [49,4,6,7], [18,4,8,8]],
  'Esperanza': [[44,15,13,13], [22,40,31,31], [18,42,11,11]],
  'Gratitud': [[51,5,18,18], [18,100,4,4], [18,107,1,1]],
  'Familia': [[48,6,1,4], [19,22,6,6], [50,3,13,13]],
  'Fortaleza': [[49,4,13,13], [22,41,10,10], [18,46,1,1]],
  'Consuelo': [[18,34,18,18], [39,5,4,4], [46,1,3,4]],
  'Perdón': [[48,4,32,32], [39,6,14,14], [61,1,9,9]],
};

Future<List<(String, String)>> loadTopic(String topic) =>
    Future.wait(scriptureTopics[topic]!.map(loadPrayerPassage));

class TopicalScripture extends StatefulWidget {
  const TopicalScripture({super.key, required this.fontSize,
    required this.favorites, required this.onFavorite});
  final double fontSize;
  final Set<String> favorites;
  final ValueChanged<String> onFavorite;

  @override
  State<TopicalScripture> createState() => _TopicalScriptureState();
}

class _TopicalScriptureState extends State<TopicalScripture> {
  String topic = scriptureTopics.keys.first;
  late Future<List<(String, String)>> passages = loadTopic(topic);

  @override
  void dispose() {
    unawaited(VerseAudio.stop());
    super.dispose();
  }

  Future<void> listen(String text) async {
    try {
      await VerseAudio.stop();
      if (!mounted) return;
      await VerseAudio.speak(text);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('No se pudo iniciar el audio. Revisa la voz española offline de Android.')));
      }
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const Text('Encuentra pasajes de la Reina-Valera 1909 según lo que necesitas hoy.'),
      const SizedBox(height: 12),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final key in scriptureTopics.keys)
          ChoiceChip(label: Text(key), selected: topic == key,
            onSelected: (_) {
              unawaited(VerseAudio.stop());
              setState(() { topic = key; passages = loadTopic(key); });
            }),
      ]),
      const SizedBox(height: 12),
      FutureBuilder<List<(String, String)>>(future: passages, builder: (context, snapshot) {
        if (snapshot.hasError) return const Text('No se pudieron abrir los pasajes.');
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          for (final (reference, text) in snapshot.data!) Card(child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(reference, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              Text(text, style: TextStyle(fontFamily: 'serif', fontSize: widget.fontSize, height: 1.55)),
              Wrap(spacing: 8, children: [
                IconButton(tooltip: 'Guardar pasaje', onPressed: () => widget.onFavorite('$reference — $text'),
                  icon: Icon(widget.favorites.contains('$reference — $text') ? Icons.favorite : Icons.favorite_border)),
                IconButton(tooltip: 'Copiar pasaje', onPressed: () {
                  Clipboard.setData(ClipboardData(text: '$reference — $text'));
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Pasaje copiado')));
                }, icon: const Icon(Icons.copy_outlined)),
                IconButton(tooltip: 'Escuchar pasaje', onPressed: () => listen(text), icon: const Icon(Icons.volume_up_outlined)),
                IconButton(tooltip: 'Detener audio', onPressed: VerseAudio.stop, icon: const Icon(Icons.stop_circle_outlined)),
              ]),
            ]),
          )),
        ]);
      }),
    ],
  );
}
