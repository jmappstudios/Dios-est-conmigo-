import 'package:flutter/material.dart';

class PracticeQuestion {
  final String prompt;
  final List<String> options;
  final int correct;
  final String reference;
  const PracticeQuestion(this.prompt, this.options, this.correct, this.reference);
}

const trueFalse = <PracticeQuestion>[
  PracticeQuestion('Noé construyó el arca.', ['Verdadero','Falso'], 0,'Génesis 6:14'),
  PracticeQuestion('Jesús nació en Nazaret.', ['Verdadero','Falso'], 1,'Mateo 2:1'),
  PracticeQuestion('David venció a Goliath.', ['Verdadero','Falso'], 0,'1 Samuel 17:50'),
  PracticeQuestion('Daniel fue arrojado al foso de los leones.', ['Verdadero','Falso'], 0,'Daniel 6:16'),
  PracticeQuestion('El primer libro de la Biblia es Éxodo.', ['Verdadero','Falso'], 1,'Génesis 1:1'),
  PracticeQuestion('Juan el Bautista bautizó a Jesús.', ['Verdadero','Falso'], 0,'Mateo 3:13–17'),
];
const fillVerse = <PracticeQuestion>[
  PracticeQuestion('JEHOVÁ es mi pastor; nada me _____.', ['faltará','sobrará','pasará'], 0,'Salmos 23:1'),
  PracticeQuestion('Todo lo puedo en Cristo que me _____.', ['llama','fortalece','busca'], 1,'Filipenses 4:13'),
  PracticeQuestion('EN el principio crió Dios los cielos y la _____.', ['luz','mar','tierra'], 2,'Génesis 1:1'),
  PracticeQuestion('Yo soy el camino, y la verdad, y la _____.', ['vida','paz','gracia'], 0,'Juan 14:6'),
  PracticeQuestion('Bienaventurados los _____: porque ellos serán llamados hijos de Dios.', ['ricos','pacificadores','fuertes'], 1,'Mateo 5:9'),
  PracticeQuestion('Para que todo aquel que en él cree, no se pierda, mas tenga vida _____.', ['nueva','feliz','eterna'], 2,'Juan 3:16'),
];

class PracticeGame extends StatefulWidget {
  const PracticeGame({super.key, required this.questions, required this.fontSize});
  final List<PracticeQuestion> questions;
  final double fontSize;
  @override State<PracticeGame> createState() => _PracticeGameState();
}
class _PracticeGameState extends State<PracticeGame> {
  int index = 0, score = 0;
  int? selected;
  @override Widget build(BuildContext context) {
    final questions = widget.questions;
    if (index == questions.length) return Card(child: Padding(padding: const EdgeInsets.all(20), child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Icon(Icons.emoji_events, size: 48),
        Text('¡Desafío completado! $score de ${questions.length}', style: const TextStyle(fontSize: 25, fontWeight: FontWeight.bold)),
        FilledButton(onPressed: () => setState(() { index=0; score=0; selected=null; }), child: const Text('Volver a jugar')),
      ])));
    final question = questions[index];
    return Card(child: Padding(padding: const EdgeInsets.all(18), child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text('Pregunta ${index+1} de ${questions.length} · $score aciertos'),
      const SizedBox(height: 8),
      LinearProgressIndicator(value: index / questions.length),
      const SizedBox(height: 20),
      Text(question.prompt, style: TextStyle(fontSize: widget.fontSize, height: 1.4)),
      const SizedBox(height: 14),
      for (int i=0; i<question.options.length; i++)
        Padding(padding: const EdgeInsets.only(bottom: 8), child: OutlinedButton(
          onPressed: selected == null ? () => setState(() { selected=i; if (i==question.correct) score++; }) : null,
          child: Text(question.options[i], style: const TextStyle(fontSize: 20)))),
      if (selected != null) ...[
        Text(selected == question.correct ? '¡Muy bien!' : 'Respuesta: ${question.options[question.correct]}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        Text(question.reference),
        FilledButton(onPressed: () => setState(() { index++; selected=null; }), child: const Text('Continuar')),
      ],
    ])));
  }
}
