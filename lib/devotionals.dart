import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import 'bible.dart';
import 'device_media.dart';

enum CardMoment {
  morning('Mañana', 'Buenos días', 'amanecer'),
  afternoon('Tarde', 'Buenas tardes', 'tarde');

  const CardMoment(this.label, this.greeting, this.image);
  final String label, greeting, image;
  String get asset => 'assets/devotional/$image.jpg';
}

class DevotionalText {
  const DevotionalText(this.verse, this.reference);
  final String verse, reference;
}

const devotionalReferences = [
  (18, 23, 1), (19, 3, 5), (22, 41, 10), (39, 5, 9),
  (42, 14, 27), (44, 12, 12), (49, 4, 13), (51, 5, 16),
  (18, 27, 1), (18, 46, 1), (18, 119, 105), (18, 121, 2),
  (18, 118, 24), (19, 16, 3), (22, 26, 3), (22, 40, 31),
  (23, 29, 13), (39, 6, 33), (40, 11, 24), (42, 15, 12),
  (44, 15, 13), (45, 16, 14), (49, 4, 4), (57, 11, 1),
];

Future<DevotionalText> loadDevotional((int, int, int) address) async {
  final (bookIndex, chapter, number) = address;
  final book = await BibleBook.load(bookIndex);
  final verse = book.chapters[chapter - 1].firstWhere((verse) => verse.number == number);
  return DevotionalText(verse.text, '${book.name} $chapter:$number');
}

(int, int, int) devotionalFor(DateTime date, CardMoment moment) {
  final day = DateTime.utc(date.year, date.month, date.day)
      .difference(DateTime.utc(2020)).inDays;
  final half = devotionalReferences.length ~/ 2;
  return devotionalReferences[day % half + moment.index * half];
}

class DevotionalCards extends StatefulWidget {
  const DevotionalCards({
    super.key,
    required this.moment,
    required this.date,
    required this.favorites,
    required this.toggleFavorite,
  });

  final CardMoment moment;
  final DateTime date;
  final Set<String> favorites;
  final ValueChanged<String> toggleFavorite;

  @override
  State<DevotionalCards> createState() => _DevotionalCardsState();
}

class _DevotionalCardsState extends State<DevotionalCards> {
  final boundaryKey = GlobalKey();
  late CardMoment moment = widget.moment;
  late Future<DevotionalText> card = loadDevotional(devotionalFor(widget.date, moment));
  late final Future<List<DevotionalText>> collection =
      Future.wait(devotionalReferences.map(loadDevotional));
  bool sharing = false;

  Future<void> share() async {
    setState(() => sharing = true);
    try {
      await precacheImage(AssetImage(moment.asset), context);
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted) return;
      final boundary = boundaryKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null || boundary.size.width == 0) throw StateError('Card unavailable');
      final image = await boundary.toImage(pixelRatio: 1080 / boundary.size.width);
      try {
        final png = await image.toByteData(format: ui.ImageByteFormat.png);
        if (png == null) throw StateError('PNG unavailable');
        if (!mounted) return;
        await DeviceMedia.channel.invokeMethod<void>('shareCard', png.buffer.asUint8List(
          png.offsetInBytes, png.lengthInBytes,
        ));
      } finally {
        image.dispose();
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No se pudo compartir la tarjeta desde este dispositivo.')),
        );
      }
    } finally {
      if (mounted) setState(() => sharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Tarjetas bíblicas', style: theme.textTheme.headlineSmall),
        Wrap(
          spacing: 8,
          children: [
            for (final option in CardMoment.values)
              ChoiceChip(
                label: Text(option.label),
                selected: moment == option,
                onSelected: sharing ? null : (_) => setState(() {
                  moment = option;
                  card = loadDevotional(devotionalFor(widget.date, moment));
                }),
              ),
          ],
        ),
        const SizedBox(height: 12),
        FutureBuilder<DevotionalText>(
          future: card,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            final verse = snapshot.data;
            if (verse == null) return const Text('No se pudo cargar la tarjeta.');
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 312),
                    child: RepaintBoundary(
                      key: boundaryKey,
                      child: Semantics(
                        image: true,
                        label: '${moment.label}. ${verse.verse} ${verse.reference}',
                        excludeSemantics: true,
                        child: _CardArt(moment: moment, verse: verse),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: sharing ? null : share,
                  icon: const Icon(Icons.share_outlined),
                  label: const Text('Compartir imagen'),
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 20),
        Text('Versículos para guardar', style: theme.textTheme.titleLarge),
        FutureBuilder<List<DevotionalText>>(
          future: collection,
          builder: (context, snapshot) {
            if (snapshot.hasError) return const Text('No se pudieron cargar los versículos.');
            final verses = snapshot.data;
            if (verses == null) return const LinearProgressIndicator();
            return Column(
              children: [
                for (final verse in verses)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(verse.verse),
                    subtitle: Text('${verse.reference} · RVR 1909'),
                    trailing: IconButton(
                      tooltip: 'Favorito',
                      isSelected: widget.favorites.contains('${verse.reference} — ${verse.verse}'),
                      selectedIcon: const Icon(Icons.bookmark),
                      icon: const Icon(Icons.bookmark_outline),
                      onPressed: () => widget.toggleFavorite('${verse.reference} — ${verse.verse}'),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _CardArt extends StatelessWidget {
  const _CardArt({required this.moment, required this.verse});
  final CardMoment moment;
  final DevotionalText verse;

  @override
  Widget build(BuildContext context) => AspectRatio(
    aspectRatio: 9 / 16,
    child: FittedBox(
      fit: BoxFit.cover,
      child: SizedBox(
        width: 360,
        height: 640,
        child: MediaQuery.withNoTextScaling(
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.asset(moment.asset, fit: BoxFit.cover,
                errorBuilder: (context, error, stack) => const ColoredBox(color: Color(0xff14343a))),
              const DecoratedBox(
                decoration: BoxDecoration(gradient: LinearGradient(
                  begin: Alignment.topCenter, end: Alignment.bottomCenter,
                  colors: [Colors.transparent, Color(0x440d1e22), Color(0xee0b181d)],
                  stops: [.15, .43, 1],
                )),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(30, 24, 30, 36),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(moment.greeting, style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.w700, color: Color(0xfff1d999),
                    )),
                    const SizedBox(height: 12),
                    Text(verse.verse, style: const TextStyle(
                      fontFamily: 'serif', fontSize: 26, height: 1.24, color: Colors.white,
                    )),
                    const SizedBox(height: 14),
                    Text('${verse.reference} · RVR 1909', style: const TextStyle(
                      fontSize: 15, fontWeight: FontWeight.w600, color: Color(0xfff1d999),
                    )),
                    const SizedBox(height: 28),
                    const Text('Dios Contigo', style: TextStyle(fontSize: 14, color: Colors.white)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
