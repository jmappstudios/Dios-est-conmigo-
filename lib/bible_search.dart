import 'package:flutter/material.dart';
import 'bible_paper.dart';
import 'bible.dart';

typedef BibleMatch = (int book, int chapter, BibleVerse verse);

String normalizeBibleText(String text) {
  const accented = 'áéíóúüñ';
  const plain = 'aeiouun';
  var normalized = text.toLowerCase().trim();
  for (var i = 0; i < accented.length; i++) {
    normalized = normalized.replaceAll(accented[i], plain[i]);
  }
  return normalized.replaceAll(RegExp(r'\s+'), ' ');
}

Future<List<BibleMatch>> searchBible(String query) async {
  final normalized = normalizeBibleText(query);
  if (normalized.length < 3) return [];
  final reference = RegExp(r'^(.+?) (\d+)(?::(\d+))?$').firstMatch(normalized);
  final bookIndex = reference == null
      ? -1
      : bibleBookNames.indexWhere((name) => normalizeBibleText(name) == reference[1]);
  final matches = <BibleMatch>[];
  for (final b in bookIndex < 0 ? Iterable<int>.generate(bibleBookNames.length) : [bookIndex]) {
    final book = await BibleBook.load(b);
    for (var c = 0; c < book.chapters.length; c++) {
      if (bookIndex >= 0 && c + 1 != int.tryParse(reference![2]!)) continue;
      for (final verse in book.chapters[c]) {
        final found = bookIndex < 0
            ? normalizeBibleText(verse.text).contains(normalized)
            : reference![3] == null || verse.number == int.tryParse(reference[3]!);
        if (found) matches.add((b, c, verse));
        if (matches.length == 50) return matches;
      }
    }
  }
  return matches;
}

class BibleSearch extends SearchDelegate<BibleMatch> {
  BibleSearch(this.paperTheme) : super(searchFieldLabel: 'Texto o referencia bíblica');
  final ThemeData paperTheme;

  @override
  ThemeData appBarTheme(BuildContext context) => paperTheme;

  Widget paper(Widget child) => CustomPaint(
    painter: BiblePaper(dark: paperTheme.brightness == Brightness.dark),
    child: child,
  );
  @override
  List<Widget> buildActions(BuildContext context) => [
    IconButton(tooltip: 'Borrar búsqueda', onPressed: () => query = '', icon: const Icon(Icons.clear)),
  ];
  @override
  Widget buildLeading(BuildContext context) => BackButton(onPressed: () => Navigator.pop(context));
  @override
  Widget buildSuggestions(BuildContext context) => paper(Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: TextButton(onPressed: () => showResults(context), child: const Text('Buscar en la Biblia')),
    ),
  ));
  @override
  Widget buildResults(BuildContext context) => paper(_SearchResults(key: ValueKey(query), query: query, onSelect: (result) => close(context, result)));
}

class _SearchResults extends StatefulWidget {
  const _SearchResults({super.key, required this.query, required this.onSelect});
  final String query;
  final ValueChanged<BibleMatch> onSelect;
  @override
  State<_SearchResults> createState() => _SearchResultsState();
}

class _SearchResultsState extends State<_SearchResults> {
  late final results = searchBible(widget.query);
  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: results,
    builder: (context, snapshot) {
      if (snapshot.hasError) return const Center(child: Text('No se pudo realizar la búsqueda.'));
      if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
      final matches = snapshot.data!;
      if (matches.isEmpty) return Center(child: Text(widget.query.trim().length < 3 ? 'Escribe al menos tres caracteres.' : 'Sin coincidencias.'));
      return ListView.builder(
        itemCount: matches.length,
        itemBuilder: (context, i) {
          final match = matches[i];
          return ListTile(
            title: Text('${bibleBookNames[match.$1]} ${match.$2 + 1}:${match.$3.number}'),
            subtitle: Text(match.$3.text),
            onTap: () => widget.onSelect(match),
          );
        },
      );
    },
  );
}
