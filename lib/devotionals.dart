import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';

import 'bible.dart';
import 'bible_paper.dart';
import 'daily_verse_references.dart';
import 'device_media.dart';
import 'daily_reflections.dart';
import 'share_links.dart';

enum CardMoment {
  morning('Mañana', 'Buenos días', 'amanecer'),
  afternoon('Tarde', 'Buenas tardes', 'tarde');

  const CardMoment(this.label, this.greeting, this.image);
  final String label, greeting, image;
  String get asset => 'assets/devotional/$image.jpg';
}

class DevotionalText {
  const DevotionalText(this.verse, this.reference, {this.isScripture = true, this.heading = 'Página de la Biblia'});
  final String verse, reference;
  final bool isScripture;
  final String heading;

  String get favorite => isScripture ? '$reference — $verse' : verse;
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

int devotionalDay(DateTime date) => DateTime.utc(date.year, date.month, date.day)
    .difference(DateTime.utc(2020)).inDays;

(int, int, int) devotionalFor(DateTime date, CardMoment moment) {
  final references = switch (moment) {
    CardMoment.morning => morningDevotionals,
    CardMoment.afternoon => afternoonDevotionals,
  };
  return references[devotionalDay(date) % references.length];
}

(int, int, int) homeVerseFor(DateTime date) =>
    homeDailyVerses[devotionalDay(date) % homeDailyVerses.length];

DevotionalText reflectionFor(DateTime date) => DevotionalText(
  dailyReflections[devotionalDay(date) % dailyReflections.length],
  'Reflexión de fe',
  isScripture: false,
  heading: 'Reflexión del día',
);

int devotionalArtFor(DateTime date, CardMoment moment) =>
    (devotionalDay(date) + 3 * moment.index) % 14;

class DevotionalCards extends StatefulWidget {
  const DevotionalCards({
    super.key,
    required this.moment,
    required this.date,
    required this.favorites,
    required this.toggleFavorite,
    this.initialVerse,
  });

  final CardMoment moment;
  final DevotionalText? initialVerse;
  final DateTime? date;
  final Set<String> favorites;
  final ValueChanged<String> toggleFavorite;

  @override
  State<DevotionalCards> createState() => _DevotionalCardsState();
}

class _DevotionalCardsState extends State<DevotionalCards> with WidgetsBindingObserver {
  final boundaryKey = GlobalKey();
  final titleKey = GlobalKey();
  late CardMoment moment = widget.moment;
  late DateTime date = widget.date ?? DateTime.now();
  late Future<DevotionalText> card = widget.initialVerse == null
      ? dailyCard() : Future.value(widget.initialVerse!);
  Timer? midnight;
  bool reflection = false;
  late bool fromCollection = widget.initialVerse != null;

  Future<DevotionalText> dailyCard() => reflection
      ? Future.value(reflectionFor(date))
      : loadDevotional(devotionalFor(date, moment));

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    refreshDate();
  }

  @override
  void dispose() {
    midnight?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) refreshDate();
  }

  void refreshDate() {
    midnight?.cancel();
    if (widget.date != null) return;
    final now = DateTime.now();
    if (!sharing && devotionalDay(date) != devotionalDay(now)) {
      setState(() {
        date = now;
        if (!fromCollection) card = dailyCard();
      });
    }
    final tomorrow = DateTime(now.year, now.month, now.day + 1);
    midnight = Timer(tomorrow.difference(now), refreshDate);
  }

  void pickMoment(CardMoment option) {
    setState(() {
      moment = option;
      reflection = false;
      fromCollection = false;
      card = dailyCard();
    });
  }

  void openVerse(DevotionalText verse) {
    setState(() {
      reflection = false;
      fromCollection = true;
      card = Future.value(verse);
    });
    final headingContext = titleKey.currentContext;
    if (headingContext != null) {
      Scrollable.ensureVisible(headingContext, duration: const Duration(milliseconds: 220));
    }
  }
  late final Future<List<DevotionalText>> collection =
      Future.wait(devotionalReferences.map(loadDevotional));
  bool sharing = false;

  Future<void> share() async {
    setState(() => sharing = true);
    try {
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted) return;
      final boundary = boundaryKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null || boundary.size.width == 0) throw StateError('Card unavailable');
      final image = await boundary.toImage(pixelRatio: 1080 / boundary.size.width);
      try {
        final png = await image.toByteData(format: ui.ImageByteFormat.png);
        if (png == null) throw StateError('PNG unavailable');
        if (!mounted) return;
        await DeviceMedia.channel.invokeMethod<void>('shareCard', {
          'bytes': png.buffer.asUint8List(png.offsetInBytes, png.lengthInBytes),
          'caption': shareCaption,
        });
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
      if (mounted) {
        setState(() => sharing = false);
        refreshDate();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Tarjetas bíblicas', key: titleKey, style: theme.textTheme.headlineSmall),
        Wrap(
          spacing: 8,
          children: [
            for (final option in CardMoment.values)
              ChoiceChip(
                label: Text(option.label),
                selected: !reflection && !fromCollection && moment == option,
                onSelected: sharing ? null : (_) => pickMoment(option),
              ),
            ChoiceChip(
              label: const Text('Reflexión del día'),
              selected: reflection,
              onSelected: sharing ? null : (_) => setState(() {
                reflection = true;
                fromCollection = false;
                card = dailyCard();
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
                        label: '${verse.heading}. ${verse.verse} ${verse.reference}',
                        excludeSemantics: true,
                        child: _CardArt(moment: moment, verse: verse, variant: devotionalArtFor(date, moment)),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(children: [
                  Expanded(child: FilledButton.icon(
                    onPressed: sharing ? null : share,
                    icon: const Icon(Icons.share_outlined),
                    label: const Text('Compartir imagen'),
                  )),
                  IconButton(
                    tooltip: 'Favorito',
                    isSelected: widget.favorites.contains(verse.favorite),
                    selectedIcon: const Icon(Icons.bookmark),
                    icon: const Icon(Icons.bookmark_outline),
                    onPressed: () => widget.toggleFavorite(verse.favorite),
                  ),
                ]),
                if (canCopyStoreLink)
                  TextButton.icon(
                    icon: const Icon(Icons.link),
                    label: Text(storeLinkEnabled ? 'Copiar enlace de descarga' : 'Copiar enlace previsto'),
                    onPressed: () async {
                      await Clipboard.setData(ClipboardData(text: storeUrl));
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                          content: Text(storeLinkEnabled ? 'Enlace copiado' : 'Enlace previsto copiado; todavía no publicado.'),
                        ));
                      }
                    },
                  ),
              ],
            );
          },
        ),
        const SizedBox(height: 20),
        Text('Otros versículos', style: theme.textTheme.titleLarge),
        const Text('Toca un versículo para abrir su tarjeta.'),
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
                    onTap: sharing ? null : () => openVerse(verse),
                    trailing: IconButton(
                      tooltip: 'Favorito',
                      isSelected: widget.favorites.contains(verse.favorite),
                      selectedIcon: const Icon(Icons.bookmark),
                      icon: const Icon(Icons.bookmark_outline),
                      onPressed: () => widget.toggleFavorite(verse.favorite),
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
  const _CardArt({required this.moment, required this.verse, required this.variant});
  final CardMoment moment;
  final DevotionalText verse;
  final int variant;

  static const ornaments = [
    Icons.eco_outlined, Icons.wb_twilight, Icons.spa_outlined, Icons.water_outlined,
    Icons.star_outline, Icons.terrain_outlined, Icons.nightlight_outlined,
  ];

  static const paperInk = Color(0xff241b10);
  static const paperAccent = Color(0xff59582d);
  static const palettes = [
    (Color(0xff152c27), Color(0xff43674d), Color(0xfff6dda8)),
    (Color(0xff192d4b), Color(0xff426481), Color(0xffdceafb)),
    (Color(0xff4a2431), Color(0xff895466), Color(0xffffd9b0)),
    (Color(0xff34304d), Color(0xff5b5980), Color(0xffeadcff)),
    (Color(0xff3c2919), Color(0xff785d38), Color(0xffffe3ad)),
    (Color(0xff15393f), Color(0xff386e70), Color(0xffc6ece7)),
    (Color(0xff362d40), Color(0xff756074), Color(0xffffe3e4)),
  ];

  @override
  Widget build(BuildContext context) {
    final index = variant % ornaments.length;
    final modern = variant.isOdd;
    final (start, end, accent) = palettes[index];
    final ink = modern ? const Color(0xfffff7e7) : paperInk;
    final olive = modern ? accent : paperAccent;
    return AspectRatio(
    aspectRatio: 9 / 16,
    child: FittedBox(
      child: SizedBox(
        width: 360,
        height: 640,
        child: MediaQuery.withNoTextScaling(
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (modern)
                DecoratedBox(decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft, end: Alignment.bottomRight,
                    colors: [start, end, start],
                  ),
                ))
              else
                CustomPaint(painter: BiblePaper(variant: index, ornate: true)),
              if (modern)
                Positioned.fill(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: DecoratedBox(decoration: BoxDecoration(
                      border: Border.all(color: accent.withValues(alpha: 0.48)),
                      borderRadius: BorderRadius.circular(80),
                    )),
                  ),
                ),
              Positioned(
                top: 176, left: 76, right: 76,
                child: Icon(ornaments[index], size: 210, color: modern ? accent.withValues(alpha: 0.13) : const Color(0x10704b2b)),
              ),
              Padding(
                padding: modern ? const EdgeInsets.fromLTRB(40, 56, 40, 48) : const EdgeInsets.fromLTRB(49, 48, 40, 40),
                child: Column(
                  children: [
                    Text(
                      verse.heading,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'serif', fontStyle: FontStyle.italic,
                        fontSize: 27, color: ink,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SizedBox(width: 44, child: Divider(color: olive)),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          child: Icon(
                            ornaments[index],
                            size: 20, color: olive,
                          ),
                        ),
                        SizedBox(width: 44, child: Divider(color: olive)),
                      ],
                    ),
                    Expanded(
                      child: LayoutBuilder(
                        builder: (context, constraints) => FittedBox(
                          fit: BoxFit.scaleDown,
                          child: SizedBox(
                            width: constraints.maxWidth,
                            child: Text(
                              verse.verse,
                              textAlign: modern ? TextAlign.left : TextAlign.center,
                              style: TextStyle(
                                fontFamily: 'serif', fontSize: 30, height: 1.21,
                                fontWeight: FontWeight.w600, color: ink,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    SizedBox(width: 132, child: Divider(color: olive)),
                    const SizedBox(height: 12),
                    Text(
                      verse.reference,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'serif', fontStyle: FontStyle.italic,
                        fontSize: 24, color: ink,
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (verse.isScripture) Text('Reina-Valera 1909', style: TextStyle(
                      fontFamily: 'serif', fontSize: 14, color: olive,
                    )),
                    const SizedBox(height: 16),
                    Text(verse.isScripture ? '${moment.greeting} · Dios Contigo' : 'Dios Contigo', style: TextStyle(
                      fontFamily: 'serif', fontSize: 13, color: olive,
                    )),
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
}
