
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

const bibleBookNames = <String>["Génesis","Éxodo","Levítico","Números","Deuteronomio","Josué","Jueces","Rut","1 Samuel","2 Samuel","1 Reyes","2 Reyes","1 Crónicas","2 Crónicas","Esdras","Nehemías","Ester","Job","Salmos","Proverbios","Eclesiastés","Cantares","Isaías","Jeremías","Lamentaciones","Ezequiel","Daniel","Oseas","Joel","Amós","Abdías","Jonás","Miqueas","Nahúm","Habacuc","Sofonías","Hageo","Zacarías","Malaquías","Mateo","Marcos","Lucas","Juan","Hechos","Romanos","1 Corintios","2 Corintios","Gálatas","Efesios","Filipenses","Colosenses","1 Tesalonicenses","2 Tesalonicenses","1 Timoteo","2 Timoteo","Tito","Filemón","Hebreos","Santiago","1 Pedro","2 Pedro","1 Juan","2 Juan","3 Juan","Judas","Apocalipsis"];
const bibleVerseCounts = <int>[1533,1213,859,1286,959,658,618,85,809,694,816,719,942,821,280,406,167,1061,2461,915,222,117,1292,1364,154,1273,357,196,73,146,21,47,105,47,56,53,38,211,55,1071,678,1151,879,1006,433,437,256,149,155,104,95,89,47,113,83,46,25,303,108,105,61,105,13,14,25,404];
const bibleChapterCounts = <int>[50,40,27,36,34,24,21,4,31,24,22,25,29,36,10,13,10,42,150,31,12,8,66,52,5,48,12,14,3,9,1,4,7,3,3,3,2,14,4,28,16,24,21,28,16,16,13,6,6,4,4,5,3,6,4,3,1,13,5,5,3,5,1,1,1,22];

class BibleVerse {
  final int number;
  final String text;
  const BibleVerse(this.number, this.text);
}
class BibleBook {
  final String name;
  final List<List<BibleVerse>> chapters;
  const BibleBook(this.name, this.chapters);
  static Future<BibleBook> load(int index) async {
    final file = (index + 1).toString().padLeft(2, '0');
    final data = jsonDecode(await rootBundle.loadString('assets/bible/$file.json')) as Map<String, dynamic>;
    final chapters = (data['chapters'] as List).map((chapter) =>
      (chapter as List).map((verse) => BibleVerse(verse[0] as int, verse[1] as String)).toList()
    ).toList();
    return BibleBook(data['name'] as String, chapters);
  }
}
class VerseAudio {
  static const channel = MethodChannel('com.jmappstudios.dios_contigo/verse_audio');
  static Future<void> speak(String text) => channel.invokeMethod<void>('speak', {'text': text});
  static Future<void> stop() async {
    try { await channel.invokeMethod<void>('stop'); } catch (_) { /* no active native engine */ }
  }
}
class BibleReader extends StatefulWidget {
  const BibleReader({super.key, required this.fontSize, required this.favorites, required this.onFavorite});
  final double fontSize;
  final Set<String> favorites;
  final ValueChanged<String> onFavorite;
  @override State<BibleReader> createState() => _BibleReaderState();
}
class _BibleReaderState extends State<BibleReader> {
  int bookIndex = 0;
  int chapterIndex = 0;
  late Future<BibleBook> book = BibleBook.load(0);
  @override void dispose() {
    VerseAudio.stop();
    super.dispose();
  }
  Future<void> speak(String text) async {
    try {
      await VerseAudio.speak(text);
    } on PlatformException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message ?? 'No se pudo reproducir el versículo.')));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Audio no disponible en este dispositivo.')));
    }
  }
  void selectBook(int index, {bool lastChapter = false}) {
    VerseAudio.stop();
    setState(() {
      bookIndex = index;
      chapterIndex = lastChapter ? bibleChapterCounts[index] - 1 : 0;
      book = BibleBook.load(index);
    });
  }
  void moveChapter(int delta) {
    VerseAudio.stop();
    final next = chapterIndex + delta;
    if (next < 0 && bookIndex > 0) {
      selectBook(bookIndex - 1, lastChapter: true);
    } else if (next >= bibleChapterCounts[bookIndex] && bookIndex < 65) {
      selectBook(bookIndex + 1);
    } else if (next >= 0 && next < bibleChapterCounts[bookIndex]) {
      setState(() => chapterIndex = next);
    }
  }
  @override Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const Text('Santa Biblia', style: TextStyle(fontSize: 29, fontWeight: FontWeight.bold)),
      const Text('Reina-Valera 1909 · Sin conexión'),
      const SizedBox(height: 12),
      Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Text('Libro'),
        DropdownButton<int>(isExpanded: true, value: bookIndex,
          items: [for (int i=0; i<bibleBookNames.length; i++) DropdownMenuItem(value: i, child: Text(bibleBookNames[i]))],
          onChanged: (i) { if (i != null) selectBook(i); }),
        Text(bookIndex < 39 ? 'Antiguo Testamento' : 'Nuevo Testamento'),
        const SizedBox(height: 12),
        const Text('Capítulo'),
        DropdownButton<int>(isExpanded: true, value: chapterIndex,
          items: [for (int i=0; i<bibleChapterCounts[bookIndex]; i++) DropdownMenuItem(value: i, child: Text('Capítulo ${i+1}'))],
          onChanged: (i) { if (i != null) { VerseAudio.stop(); setState(() => chapterIndex = i); } }),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          IconButton(tooltip: 'Capítulo anterior', onPressed: bookIndex==0 && chapterIndex==0 ? null : () => moveChapter(-1), icon: const Icon(Icons.chevron_left)),
          Expanded(child: Text('${bibleBookNames[bookIndex]} ${chapterIndex+1}', textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.bold))),
          IconButton(tooltip: 'Capítulo siguiente', onPressed: bookIndex==65 && chapterIndex==bibleChapterCounts[65]-1 ? null : () => moveChapter(1), icon: const Icon(Icons.chevron_right)),
        ]),
      ]))),
      FutureBuilder<BibleBook>(future: book, builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
        if (snapshot.hasError || !snapshot.hasData) return Column(children: [
          const Text('No se pudo abrir este libro.'),
          TextButton(onPressed: () => setState(() => book = BibleBook.load(bookIndex)), child: const Text('Reintentar'))
        ]);
        final data = snapshot.data!;
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          for (final verse in data.chapters[chapterIndex])
            Builder(builder: (context) {
              final reference = '${data.name} ${chapterIndex+1}:${verse.number}';
              final favorite = '$reference — ${verse.text}';
              return Card(child: Padding(padding: const EdgeInsets.all(14), child: Column(
                crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(reference, style: TextStyle(color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                SelectableText(verse.text, style: TextStyle(fontFamily: 'serif', fontSize: widget.fontSize, height: 1.5)),
                Wrap(alignment: WrapAlignment.end, children: [
                  IconButton(tooltip: 'Escuchar $reference', onPressed: () => speak(verse.text), icon: const Icon(Icons.volume_up)),
                  IconButton(tooltip: 'Detener audio', onPressed: () => VerseAudio.stop(), icon: const Icon(Icons.stop_circle_outlined)),
                  IconButton(tooltip: 'Guardar $reference', onPressed: () => widget.onFavorite(favorite),
                    icon: Icon(widget.favorites.contains(favorite) ? Icons.favorite : Icons.favorite_border)),
                ]),
              ])));
            }),
        ]);
      }),
      const Padding(padding: EdgeInsets.symmetric(vertical: 16), child: Text(
        'Audio: requiere una voz en español descargada en el dispositivo.\nTexto: Reina-Valera 1909, dominio público. Edición digital: BibleAquifer / ReinaValera1909.', style: TextStyle(fontSize: 13))),
    ]);
  }
}
