import 'dart:math';
import 'bible.dart';
import 'game_schedule.dart';

class PracticeQuestion {
  final String id, prompt, reference;
  final List<String> options;
  final int correct;
  const PracticeQuestion(this.id, this.prompt, this.options, this.correct, this.reference);
  Map<String, dynamic> toJson() => {'id': id, 'prompt': prompt, 'options': options,
    'correct': correct, 'reference': reference};
  factory PracticeQuestion.fromJson(Map<String, dynamic> json) => PracticeQuestion(
    json['id'] as String, json['prompt'] as String,
    List<String>.from(json['options'] as List), json['correct'] as int,
    json['reference'] as String);
}

PracticeQuestion shuffledQuestion(String id, String prompt, String correct,
    Iterable<String> wrong, String reference, Random random) {
  final options = [correct, ...wrong.where((s) => s != correct).toSet()]..shuffle(random);
  return PracticeQuestion(id, prompt, options, options.indexOf(correct), reference);
}

class GameVerse {
  final int book, chapter, number;
  final String text;
  const GameVerse(this.book, this.chapter, this.number, this.text);
  String get id => '$book-$chapter-$number';
  String get reference => '${bibleBookNames[book]} $chapter:$number';
}

/// A deterministic catalogue using only the integrated RVR 1909.
class GameCatalogue {
  static final words = RegExp(r'[A-Za-zÁÉÍÓÚÜÑáéíóúüñ]{5,}');
  static Future<GameCatalogue>? _instance;
  static GameCatalogue? _cached;
  static Future<GameCatalogue> load() {
    final cached = _cached;
    if (cached != null) return Future.value(cached);
    return _instance ??= _read().then((data) { _cached = data; return data; }, onError: (Object error, StackTrace stack) {
      _instance = null;
      Error.throwWithStackTrace(error, stack);
    });
  }
  final List<GameVerse> entries;
  final List<GameVerse> shortVerses;
  final List<GameVerse> dailyEntries;
  final Map<String, Set<int>> sources;
  final Map<int, List<String>> vocabulary;
  const GameCatalogue(this.entries, this.shortVerses, this.sources, this.vocabulary, this.dailyEntries);

  static Future<GameCatalogue> _read() async {
    final eligible = <GameVerse>[], short = <GameVerse>[];
    final sources = <String, Set<int>>{}, dictionary = <int, Set<String>>{};
    for (var b = 0; b < bibleBookNames.length; b++) {
      final book = await BibleBook.load(b);
      for (var c = 0; c < book.chapters.length; c++) {
        for (final verse in book.chapters[c]) {
          final text = verse.text.trim();
          if (text.length < 30 || text.length > 145) continue;
          final row = GameVerse(b, c + 1, verse.number, text);
          sources.putIfAbsent(text.toLowerCase(), () => {}).add(b);
          final matches = words.allMatches(text).map((m) => m.group(0)!.toLowerCase()).toList();
          if (matches.length >= 3 && text.length >= 40 && text.length <= 130) {
            eligible.add(row);
            for (final token in matches) {
              dictionary.putIfAbsent(token.length, () => {}).add(token);
            }
          }
          final count = text.split(RegExp(r'\s+')).length;
          if (count >= 5 && count <= 12 && text.length <= 85) short.add(row);
        }
      }
    }
    final random = Random(1909);
    eligible.shuffle(random);
    short.shuffle(Random(1910));
    final seen = <String>{};
    final unique = eligible.where((row) => seen.add(row.text.toLowerCase())).toList();
    // Guarantee representation of every book before filling the remaining slots.
    final selected = <GameVerse>[];
    final books = <int>{};
    for (final row in unique) {
      if (books.add(row.book)) selected.add(row);
    }
    final ids = selected.map((v) => v.id).toSet();
    selected.addAll(unique.where((v) => !ids.contains(v.id)).take(5000 - selected.length));
    selected.shuffle(Random(2026));
    if (selected.length != 5000 || books.length != 66) {
      throw StateError('Catálogo bíblico incompleto');
    }
    final shortSeen = <String>{};
    return GameCatalogue(List.unmodifiable(selected),
      List.unmodifiable(short.where((v) => shortSeen.add(v.text.toLowerCase()))),
      sources, dictionary.map((k,v) => MapEntry(k, v.toList()..sort())), List.unmodifiable(unique));
  }

  PracticeQuestion question(GameVerse row, int kind, Random random, {bool advanced = false}) {
    final id = 'rvr-${row.id}-$kind';
    if (kind == 0) {
      final wrong = <String>[];
      final start = random.nextInt(entries.length);
      for (var i = 0; i < entries.length && wrong.length < 3; i++) {
        final other = entries[(start + i) % entries.length];
        if (other.id != row.id && other.text.toLowerCase() != row.text.toLowerCase() &&
            (!advanced || (other.book < 39) == (row.book < 39))) wrong.add(other.text);
      }
      return shuffledQuestion(id, '¿Cuál de estos versículos corresponde a ${row.reference}?',
        row.text, wrong, row.reference, random);
    }
    final wrongBooks = List.generate(66, (i) => i).where((i) =>
      !sources[row.text.toLowerCase()]!.contains(i) &&
      (!advanced || (i < 39) == (row.book < 39))).toList()..shuffle(random);
    if (kind == 1) {
      final truth = random.nextBool();
      final claimed = truth ? row.book : wrongBooks.first;
      return PracticeQuestion(id, 'Este pasaje aparece en ${bibleBookNames[claimed]}:\n\n${row.text}',
        const ['Verdadero', 'Falso'], truth ? 0 : 1, row.reference);
    }
    if (kind == 3) {
      return shuffledQuestion(id, '¿En qué libro aparece?\n\n${row.text}', bibleBookNames[row.book],
        wrongBooks.take(3).map((i) => bibleBookNames[i]), row.reference, random);
    }
    final matches = words.allMatches(row.text).toList();
    final match = matches[matches.length ~/ 2];
    final word = match.group(0)!;
    final lower = row.text.toLowerCase();
    final wrong = <String>{};
    // Sample from similar-length words without shuffling the entire dictionary.
    for (final offset in [0, 1, -1, 2, -2, 3, -3]) {
      final candidates = vocabulary[word.length + offset] ?? const <String>[];
      if (candidates.isEmpty) continue;
      final start = random.nextInt(candidates.length);
      for (var i = 0; i < candidates.length && wrong.length < 3; i++) {
        final candidate = candidates[(start + i) % candidates.length];
        if (!lower.contains(candidate)) wrong.add(candidate);
      }
      if (wrong.length == 3) break;
    }
    if (wrong.length < 3) throw StateError('No hay distractores: ${row.reference}');
    return shuffledQuestion(id, row.text.replaceRange(match.start, match.end, '_____'),
      word, wrong, row.reference, random);
  }

  List<PracticeQuestion> pool(int kind, Random random, {bool advanced = false}) =>
    entries.skip(kind * 1250).take(1250)
      .map((row) => question(row, kind, random, advanced: advanced)).toList();

  static int day(DateTime date) => DateTime.utc(date.year, date.month, date.day)
      .difference(DateTime.utc(1970)).inDays;
  List<PracticeQuestion> daily(DateTime date) {
    final slot = day(date) % 365;
    return List.generate(10, (i) {
      final index = slot * 10 + i;
      // Stable content for a local calendar day, 365 nonoverlapping rounds.
      return question(entries[index], i % 4, Random(1909 + index));
    });
  }

  /// Each of the five quiz styles and the mixed daily challenge receives an
  /// exclusive date-based set. Extra rounds use a disjoint reserved section.
  bool quizExhausted(int mode, int ordinal) =>
      mode != 4 && ordinal >= 365 &&
      3650 + (ordinal - 365) * 40 >= dailyEntries.length;

  List<PracticeQuestion> quizChallenge(int mode,int ordinal,int count,{bool advanced=false}) {
    if(mode==4){
      final n=ordinal<365?10:count;
      return List.generate(n,(i){
        final number=ordinal*40+i;
        final all=advanced?(number.isEven?List.generate(39,(i)=>i):List.generate(27,(i)=>39+i)):List.generate(66,(i)=>i);
        final books=ChallengeCombinations.select(all,4,advanced?number~/2:number,salt:1909)..sort();
        final last=number.isOdd;
        final correct=last?books.last:books.first;
        return shuffledQuestion('order-${books.join("-")}', '¿Cuál de estos libros aparece ${last?"al final":"primero"} en la RVR 1909?',
          bibleBookNames[correct],books.where((b)=>b!=correct).map((b)=>bibleBookNames[b]),
          books.map((b)=>bibleBookNames[b]).join(' → '),Random(number+4));
      });
    }
    if(quizExhausted(mode,ordinal))return [];
    final start=ordinal<365?ordinal*10:3650+(ordinal-365)*40;
    final length=min(ordinal<365?10:count,dailyEntries.length-start);
    final rotation=(mode==5?4:mode)*3650;
    return List.generate(length,(i){
      final index=(start+i+rotation)%dailyEntries.length;
      final kind=mode==5?i%4:mode;
      return question(dailyEntries[index],kind,Random(index+mode*100000),advanced:advanced);
    });
  }

  List<GameVerse> verseChallenge(int ordinal){
    final start=ordinal*5;
    if(start+5>shortVerses.length)return [];
    return shortVerses.sublist(start,start+5);
  }

  List<PracticeQuestion> adventure(int level,{int? diversification}) {
    final b = (level - 1) * 66 ~/ 100;
    final primary = entries.where((v) => v.book == b).toList();
    final remainder = entries.where((v) => v.book != b && (v.book < 39) == (b < 39)).toList();
    if(diversification!=null){
      final length=8+(level-1)~/20;
      final anchor=primary.isNotEmpty?primary[diversification%primary.length]:remainder.first;
      final options=[...primary,...remainder].where((v)=>v.id!=anchor.id).take(45).toList();
      final rows=[anchor,...ChallengeCombinations.select(options,length-1,diversification,salt:level*901)];
      return List.generate(rows.length,(i)=>question(rows[i],i%4,Random(diversification+level*100+i),advanced:level>50));
    }
    primary.shuffle(Random(level * 23));
    remainder.shuffle(Random(level * 47));
    final rows = [...primary, ...remainder].take(8 + (level - 1) ~/ 20).toList();
    return List.generate(rows.length, (i) => question(rows[i], i % 4,
      Random(level * 100 + i), advanced: level > 50));
  }
}
