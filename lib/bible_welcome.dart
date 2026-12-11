import 'package:flutter/material.dart';

import 'prayers.dart';

(String, String) bibleFactFor(DateTime date) {
  const facts = [
    (
      'El Salmo 117 tiene dos versículos y ambos invitan a alabar a Dios.',
      'Salmos 117',
    ),
    ('Rut decidió acompañar a Noemí y hacer suyo su pueblo.', 'Rut 1:16'),
    (
      'Jesús comparó el reino de los cielos con una semilla de mostaza.',
      'Mateo 13:31–32',
    ),
    (
      'Lucas cuenta que un samaritano se detuvo para atender a un herido.',
      'Lucas 10:33–34',
    ),
    (
      'Un proverbio compara la alegría con una medicina y la tristeza con la pérdida de fuerzas.',
      'Proverbios 17:22',
    ),
  ];
  return facts[localPrayerDay(date) % facts.length];
}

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
    const ink = Color(0xFF191410);
    const gold = Color(0xFFE8C682);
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
                  color: const Color(0xFF261E17),
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(color: const Color(0xFF927449)),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 30,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Icon(
                      Icons.auto_stories_outlined,
                      color: gold,
                      size: 52,
                    ),
                    const SizedBox(height: 14),
                    const Text(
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
                      style: const TextStyle(color: gold, fontSize: 16),
                    ),
                    const SizedBox(height: 26),
                    const Divider(color: Color(0xFF927449)),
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
