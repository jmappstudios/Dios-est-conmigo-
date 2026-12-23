import 'package:flutter/material.dart';

import 'daily_bible_facts.dart';
import 'prayers.dart';

(String, String) bibleFactFor(DateTime date) =>
    dailyBibleFacts[localPrayerDay(date) % dailyBibleFacts.length];

// A different accessible dark palette and icon on each local day.
int bibleFactArtFor(DateTime date) => localPrayerDay(date) % 7;

class BibleWelcome extends StatelessWidget {
  const BibleWelcome({
    super.key,
    required this.date,
    required this.onContinue,
    required this.onBible,
  });

  final DateTime date;
  final VoidCallback onContinue, onBible;

  @override
  Widget build(BuildContext context) {
    const styles = [
      (Color(0xff191410), Color(0xff261e17), Color(0xffe8c682), Icons.auto_stories_outlined),
      (Color(0xff10231e), Color(0xff20362d), Color(0xffc6dfac), Icons.eco_outlined),
      (Color(0xff142333), Color(0xff243a4d), Color(0xffb7daef), Icons.lightbulb_outline),
      (Color(0xff311b2b), Color(0xff452b3d), Color(0xfff0c2c9), Icons.menu_book_outlined),
      (Color(0xff2d2517), Color(0xff433721), Color(0xfff5d99a), Icons.wb_sunny_outlined),
      (Color(0xff172d31), Color(0xff29454a), Color(0xffb9e1da), Icons.water_drop_outlined),
      (Color(0xff252037), Color(0xff3d344f), Color(0xffd9ccf2), Icons.star_outline),
    ];
    final (ink, surface, gold, symbol) = styles[bibleFactArtFor(date)];
    const cream = Color(0xFFF7EBDC);
    final (fact, reference) = bibleFactFor(date);
    return Scaffold(
      backgroundColor: ink,
      body: SafeArea(
        minimum: const EdgeInsets.all(16),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: SingleChildScrollView(
              child: Container(
                decoration: BoxDecoration(
                  color: surface,
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(color: gold.withValues(alpha: 0.55)),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 30,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Icon(
                      symbol,
                      color: gold,
                      size: 52,
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Dios Contigo',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: gold,
                        fontFamily: 'serif',
                        fontSize: 20,
                      ),
                    ),
                    const SizedBox(height: 24),
                    const Text(
                      '¿Sabías esto?',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: cream,
                        fontFamily: 'serif',
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      fact,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: cream,
                        fontFamily: 'serif',
                        fontSize: 22,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      reference,
                      textAlign: TextAlign.center,
                      style: TextStyle(color: gold, fontSize: 16),
                    ),
                    const SizedBox(height: 26),
                    Divider(color: gold.withValues(alpha: 0.55)),
                    const SizedBox(height: 12),
                    const Text(
                      'Reina-Valera 1909 · 66 libros sin conexión',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: cream, fontSize: 15),
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: gold,
                        foregroundColor: ink,
                      ),
                      onPressed: onBible,
                      child: const Text('Abrir la Biblia'),
                    ),
                    TextButton(
                      style: TextButton.styleFrom(foregroundColor: gold),
                      onPressed: onContinue,
                      child: const Text('Continuar al inicio'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
