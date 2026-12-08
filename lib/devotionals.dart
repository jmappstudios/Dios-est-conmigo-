import 'dart:async';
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
  const DevotionalText(this.verse, this.reference, {this.isScripture = true});
  final String verse, reference;
  final bool isScripture;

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
  final half = devotionalReferences.length ~/ 2;
  return devotionalReferences[devotionalDay(date) % half + moment.index * half];
}

const dailyReflections = [
  'Que la paz de Dios acompañe cada paso de tu camino.',
  'Hoy es una nueva oportunidad para agradecer.',
  'Que Dios bendiga tu hogar y a toda tu familia.',
  'Haz una pausa y confía a Dios lo que hoy te preocupa.',
  'La gratitud te ayuda a reconocer el bien en los días sencillos.',
  'Que tus palabras traigan consuelo a quien hoy lo necesita.',
  'Recibe este día con esperanza y comparte la paz que buscas.',
  'En la prisa del día, reserva un momento para escuchar.',
  'Una palabra amable puede acompañar a quien se siente solo.',
  'Pide sabiduría para elegir lo que construye paz.',
  'Al terminar el día, da gracias por el bien que pudiste hacer.',
];

DevotionalText reflectionFor(DateTime date) => DevotionalText(
  dailyReflections[devotionalDay(date) % dailyReflections.length],
  'Reflexión de fe',
  isScripture: false,
);

int devotionalArtFor(DateTime date, CardMoment moment) =>
    (devotionalDay(date) + 3 * moment.index) % 7;

class DevotionalCards extends StatefulWidget {
  const DevotionalCards({
    super.key,
    required this.moment,
    required this.date,
    required this.favorites,
    required this.toggleFavorite,
  });

  final CardMoment moment;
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
  late Future<DevotionalText> card = dailyCard();
  Timer? midnight;
  bool reflection = false;
  bool fromCollection = false;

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
                        label: 'Página de la Biblia. ${verse.verse} ${verse.reference}',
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

  static const ink = Color(0xff241b10);
  static const olive = Color(0xff59582d);

  @override
  Widget build(BuildContext context) => AspectRatio(
    aspectRatio: 9 / 16,
    child: FittedBox(
      child: SizedBox(
        width: 360,
        height: 640,
        child: MediaQuery.withNoTextScaling(
          child: Stack(
            fit: StackFit.expand,
            children: [
              CustomPaint(painter: _BiblePaper(variant)),
              Positioned(
                top: 176, left: 76, right: 76,
                child: Icon(ornaments[variant], size: 210, color: const Color(0x10704b2b)),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(49, 48, 40, 40),
                child: Column(
                  children: [
                    const Text(
                      'Página de la Biblia',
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
                        const SizedBox(width: 44, child: Divider(color: olive)),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          child: Icon(
                            ornaments[variant],
                            size: 20, color: olive,
                          ),
                        ),
                        const SizedBox(width: 44, child: Divider(color: olive)),
                      ],
                    ),
                    Expanded(
                      child: Center(
                        child: Text(
                          verse.verse,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontFamily: 'serif', fontSize: 30, height: 1.21,
                            fontWeight: FontWeight.w600, color: ink,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 132, child: Divider(color: olive)),
                    const SizedBox(height: 12),
                    Text(
                      verse.reference,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontFamily: 'serif', fontStyle: FontStyle.italic,
                        fontSize: 24, color: ink,
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (verse.isScripture) const Text('Reina-Valera 1909', style: TextStyle(
                      fontFamily: 'serif', fontSize: 14, color: olive,
                    )),
                    const SizedBox(height: 16),
                    Text(verse.isScripture ? '${moment.greeting} · Dios Contigo' : 'Dios Contigo', style: const TextStyle(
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

class _BiblePaper extends CustomPainter {
  const _BiblePaper(this.variant);
  final int variant;
  static const paperTones = [
    Color(0xfff3dfb8), Color(0xffeadcba), Color(0xffefd3b8), Color(0xffe9d5b0),
    Color(0xfff1d5ad), Color(0xffe7ddbb), Color(0xffefdbbf),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    canvas.drawRect(bounds, Paint()..shader = RadialGradient(
      center: Alignment(0.16, -0.12),
      radius: 0.98,
      colors: [const Color(0xfffff4d9), paperTones[variant], const Color(0xffb48a59)],
      stops: [0, 0.70, 1],
    ).createShader(bounds));

    final fleck = Paint()..color = const Color(0x17794d24);
    // A fixed grain keeps the printed texture identical in the preview and PNG.
    var seed = 741 + 251 * variant;
    double fraction() {
      seed = (1664525 * seed + 1013904223) & 0xffffffff;
      return seed / 4294967296;
    }

    for (var i = 0; i < 6800; i++) {
      final point = Offset(fraction() * size.width, fraction() * size.height);
      canvas.drawCircle(point, 0.12 + fraction() * 0.36, fleck);
    }
    final binding = Rect.fromLTWH(0, 0, 33, size.height);
    canvas.drawRect(binding, Paint()..shader = const LinearGradient(
      colors: [Color(0xff523218), Color(0x9b754822), Color(0x1687653e), Color(0x0087653e)],
      stops: [0, 0.24, 0.65, 1],
    ).createShader(binding));
    final edge = Paint()
      ..color = const Color(0x70704b2b)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(15, 9, size.width - 10, size.height - 9),
        const Radius.circular(5),
      ),
      edge,
    );
  }

  @override
  bool shouldRepaint(_BiblePaper oldDelegate) => oldDelegate.variant != variant;
}
