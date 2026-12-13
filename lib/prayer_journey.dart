import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'device_media.dart';
import 'prayers.dart';

class PrayerCover extends StatelessWidget {
  const PrayerCover({super.key, required this.asset, required this.child});

  final String asset;
  final Widget child;

  @override
  Widget build(BuildContext context) => Card(
    clipBehavior: Clip.antiAlias,
    color: const Color(0xff352719),
    child: Stack(
      children: [
        Positioned.fill(
          child: Image.asset(asset, fit: BoxFit.cover, excludeFromSemantics: true),
        ),
        const Positioned.fill(
          child: DecoratedBox(decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft, end: Alignment.bottomRight,
              colors: [Color(0xd926201c), Color(0xa029211b)],
            ),
          )),
        ),
        Padding(
          padding: const EdgeInsets.all(22),
          child: DefaultTextStyle.merge(
            style: const TextStyle(color: Color(0xfffff7e7), fontFamily: 'serif'),
            child: child,
          ),
        ),
      ],
    ),
  );
}

class PrayerJourney extends StatefulWidget {
  const PrayerJourney({
    super.key,
    required this.moment,
    required this.date,
    required this.fontSize,
    required this.soundEnabled,
    required this.readingsOnly,
    required this.completed,
    required this.onAmen,
    required this.onShare,
  });

  final PrayerMoment moment;
  final DateTime date;
  final double fontSize;
  final bool soundEnabled, readingsOnly, completed;
  final VoidCallback onAmen;
  final void Function(String title, String text) onShare;

  @override
  State<PrayerJourney> createState() => _PrayerJourneyState();
}

class _PrayerJourneyState extends State<PrayerJourney> {
  late final reading = loadPrayer(widget.moment, widget.date);
  late final passages = reading.then((reading) => Future.wait([
    loadPrayerPassage(reading.gospel),
    loadPrayerPassage(reading.psalm),
  ]));
  bool audio = false;

  void copy(PrayerReading reading) {
    Clipboard.setData(ClipboardData(
      text: '${widget.moment.title}\n\nMeditación\n${reading.meditation}\n\nOración\n${reading.prayer}',
    ));
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Oración copiada')));
  }

  Widget section(String title, String content, {String? reference}) => Card(
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(title, style: Theme.of(context).textTheme.headlineSmall),
        if (reference != null) Text(reference, style: Theme.of(context).textTheme.labelLarge),
        const SizedBox(height: 12),
        Text(content, style: TextStyle(fontSize: widget.fontSize, height: 1.5)),
      ]),
    ),
  );

  @override
  Widget build(BuildContext context) => FutureBuilder<PrayerReading>(
    future: reading,
    builder: (context, snapshot) {
      if (snapshot.hasError) return const Text('No se pudo abrir la oración.');
      final data = snapshot.data;
      if (data == null) return const Center(child: CircularProgressIndicator());
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        PrayerCover(
          asset: widget.moment == PrayerMoment.evening
              ? 'assets/devotional/velas.jpg' : widget.moment.imageAsset,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Icon(Icons.menu_book_outlined, color: Color(0xffffe5b4)),
            const SizedBox(height: 12),
            Text(widget.readingsOnly ? 'Evangelio y Salmo' : widget.moment.title,
              style: const TextStyle(fontSize: 30, fontWeight: FontWeight.bold)),
            if (widget.readingsOnly) Text(widget.moment.title),
          ]),
        ),
        if (!widget.readingsOnly)
          Wrap(spacing: 8, children: [
            TextButton.icon(
              onPressed: () => widget.onShare('Meditación', data.meditation),
              icon: const Icon(Icons.image_outlined),
              label: const Text('Compartir meditación'),
            ),
            TextButton.icon(
              onPressed: () => widget.onShare('Oración', data.prayer),
              icon: const Icon(Icons.image_outlined),
              label: const Text('Compartir oración'),
            ),
            TextButton.icon(
              onPressed: () => copy(data),
              icon: const Icon(Icons.copy_outlined),
              label: const Text('Copiar oración'),
            ),
            TextButton.icon(
              onPressed: widget.soundEnabled ? () => setState(() => audio = !audio) : null,
              icon: Icon(audio ? Icons.volume_off_outlined : Icons.music_note_outlined),
              label: Text(audio ? 'Ocultar sonidos' : 'Sonidos'),
            ),
          ]),
        if (audio) AmbientControls(soundEnabled: widget.soundEnabled),
        if (widget.readingsOnly)
          FutureBuilder<List<(String, String)>>(
            future: passages,
            builder: (context, snapshot) {
              if (snapshot.hasError) return const Text('No se pudieron cargar las lecturas.');
              final verses = snapshot.data;
              if (verses == null) return const Center(child: CircularProgressIndicator());
              return Column(children: [
                section('Evangelio', verses[0].$2, reference: verses[0].$1),
                section('Salmo', verses[1].$2, reference: verses[1].$1),
              ]);
            },
          )
        else ...[
          section('Meditación', data.meditation),
          section('Oración', data.prayer),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: widget.completed ? null : widget.onAmen,
            icon: Icon(widget.completed ? Icons.check_circle_outline : Icons.favorite_outline),
            label: Text(widget.completed ? 'Oración completada' : 'Amén'),
          ),
        ],
      ]);
    },
  );
}
