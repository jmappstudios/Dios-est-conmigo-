import 'package:flutter_test/flutter_test.dart';
import 'package:dios_contigo/bible.dart';
import 'package:dios_contigo/bible_search.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('All 66 offline books have expected chapters and verse numbering', () async {
    int verses = 0;
    int chapters = 0;
    for (int b = 0; b < 66; b++) {
      final book = await BibleBook.load(b);
      expect(book.name, bibleBookNames[b]);
      expect(book.chapters.length, bibleChapterCounts[b]);
      int count = 0;
      for (final chapter in book.chapters) {
        expect(chapter, isNotEmpty);
        for (int i = 0; i < chapter.length; i++) {
          expect(chapter[i].number, i+1);
          expect(chapter[i].text.trim(), isNotEmpty);
        }
        count += chapter.length;
      }
      expect(count, bibleVerseCounts[b]);
      verses += count;
      chapters += book.chapters.length;
    }
    expect(chapters, 1189);
    expect(verses, 31084);
    final genesis = await BibleBook.load(0);
    expect(genesis.chapters.first.first.text, 'EN el principio crió Dios los cielos y la tierra.');
  });
  test('Search finds offline passages by unaccented reference and text', () async {
    final byReference = await searchBible('Genesis 1:1');
    expect(byReference.single.$3.text, 'EN el principio crió Dios los cielos y la tierra.');
    final byText = await searchBible('crio Dios los cielos');
    expect(byText.any((match) => match.$1 == 0 && match.$2 == 0 && match.$3.number == 1), isTrue);
    expect(await searchBible('Génesis 1:999'), isEmpty);
  });
}
