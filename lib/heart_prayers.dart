import 'package:flutter/material.dart';

import 'devotionals.dart';
import 'prayers.dart';

// Civil-day cycles: independently authored openings and petitions, paired
// without repeating a full prayer for 365 consecutive calendar days.
enum HeartMood {
  peace('Paz'),
  gratitude('Gratitud'),
  worry('Preocupación'),
  sadness('Tristeza'),
  hope('Esperanza'),
  strength('Fortaleza');

  const HeartMood(this.label);
  final String label;
}

const heartPrayerCycleDays = 365;

const _openings = <HeartMood, List<String>>{
  HeartMood.peace: [
    "Señor, conserva tu paz en mi corazón.",
    "Padre, aquieta mi mente cuando el día se acelera.",
    "Dios mío, recibo este instante de silencio ante ti.",
    "Señor Jesús, acompáñame cuando el ruido me abruma.",
    "Padre bueno, enséñame a encontrar calma en tu presencia.",
    "Dios de paz, ayúdame a no vivir con prisa.",
    "Señor, pongo en tus manos aquello que altera mi tranquilidad.",
    "Padre, que mi corazón no se deje arrastrar por el enojo.",
    "Dios mío, dame serenidad para afrontar lo inesperado.",
    "Señor, quiero llevar tu paz a las personas que me rodean.",
    "Padre, descanso por un momento en tu amor.",
    "Señor Jesús, enséñame a escuchar antes de responder.",
    "Dios de misericordia, que hoy mis palabras transmitan calma.",
    "Padre, ayúdame a aceptar lo que no puedo controlar.",
    "Señor, guarda mi hogar en armonía y comprensión.",
    "Dios mío, que la tranquilidad me acompañe aun en medio del trabajo.",
    "Padre, cuando me sienta impaciente, recuérdame respirar y orar.",
    "Señor, renueva mi espíritu después de un día agotador.",
    "Dios de consuelo, acompáñame cuando necesite descansar.",
    "Padre, quiero caminar con un corazón libre de rencor.",
  ],
  HeartMood.gratitude: [
    "Gracias, Señor, por las bendiciones de hoy.",
    "Padre amado, gracias por la oportunidad de comenzar de nuevo.",
    "Dios mío, agradezco la vida y el aliento de este día.",
    "Señor, gracias por las personas que me sostienen.",
    "Padre, reconozco el valor de las pequeñas alegrías.",
    "Dios de bondad, gracias por el alimento y el cuidado que recibo.",
    "Señor Jesús, agradezco las enseñanzas que encuentro en tu palabra.",
    "Padre, gracias por los momentos en que alguien me escuchó.",
    "Señor, gracias por las oportunidades de hacer el bien.",
    "Dios mío, hoy quiero reconocer todo lo que suelo dar por sentado.",
    "Padre bueno, gracias por la paciencia de quienes me acompañan.",
    "Señor, agradezco las fuerzas que me ayudaron a seguir adelante.",
    "Dios mío, gracias por la belleza que puedo descubrir a mi alrededor.",
    "Padre, agradezco incluso los aprendizajes que nacieron de mis errores.",
    "Señor, gracias por la amistad y el cariño sincero.",
    "Dios de amor, gracias por cada gesto de bondad recibido.",
    "Padre, quiero agradecer por quienes trabajan para cuidar de otros.",
    "Señor, gracias por los momentos de descanso y recogimiento.",
    "Dios mío, hoy reconozco las oportunidades que he tenido para crecer.",
    "Padre, gracias por acompañarme también en lo cotidiano.",
  ],
  HeartMood.worry: [
    "Señor, ayúdame a confiar en ti ante mis preocupaciones.",
    "Padre, pongo delante de ti lo que hoy me inquieta.",
    "Dios mío, acompáñame mientras busco respuestas.",
    "Señor Jesús, cuando mis pensamientos se llenen de dudas, dame claridad.",
    "Padre bueno, conoces las cargas que llevo en silencio.",
    "Dios de sabiduría, guíame cuando deba tomar una decisión difícil.",
    "Señor, entrego en oración los asuntos que aún no puedo resolver.",
    "Padre, cuando tema por el futuro, ayúdame a atender el presente.",
    "Dios mío, quiero poner orden en aquello que me desborda.",
    "Señor, acompáñame cuando una responsabilidad parezca demasiado grande.",
    "Padre, ayúdame a reconocer aquello que sí está en mis manos.",
    "Dios de consuelo, escucha las inquietudes que me cuesta expresar.",
    "Señor, cuando el miedo me quite el descanso, recuérdame cuidar de mí.",
    "Padre, dame prudencia frente a las decisiones que no pueden esperar.",
    "Dios mío, te presento mis preocupaciones por las personas que amo.",
    "Señor Jesús, ayúdame a no confundir una posibilidad con una certeza.",
    "Padre, quiero aprender a esperar sin dejar de actuar con responsabilidad.",
    "Dios mío, acompáñame cuando cambien mis planes.",
    "Señor, dame humildad para reconocer cuándo necesito orientación.",
    "Padre, ayúdame cuando las obligaciones llenen mi mente.",
  ],
  HeartMood.sadness: [
    "Señor, acompáñame en mi tristeza y dame consuelo.",
    "Padre amado, hoy necesito un refugio para mi corazón cansado.",
    "Dios mío, recibes mis lágrimas aunque me falten palabras.",
    "Señor Jesús, permanece cerca cuando me cueste encontrar alegría.",
    "Padre, conozco el peso de las despedidas y lo entrego en oración.",
    "Dios de consuelo, acompáñame en aquello que no logro comprender.",
    "Señor, permíteme reconocer mi dolor sin avergonzarme.",
    "Padre bueno, cuando sienta soledad, ayúdame a buscar compañía.",
    "Dios mío, hoy quiero acercarme a ti con toda sinceridad.",
    "Señor, cuida de mí cuando los recuerdos me duelan.",
    "Padre, escucha mi oración incluso cuando solo pueda guardar silencio.",
    "Dios de misericordia, ayúdame a tratar con ternura mis heridas.",
    "Señor Jesús, acompáñame cuando mi ánimo sea frágil.",
    "Padre, no siempre entiendo lo que siento, pero quiero hablarte.",
    "Dios mío, sostén mi corazón en los cambios que me entristecen.",
    "Señor, cuando extrañe a alguien, ayúdame a recordar su amor.",
    "Padre, acompáñame cuando me cuesta retomar mis actividades.",
    "Dios de amor, que el dolor no me haga olvidar mi dignidad.",
    "Señor, deseo encontrar un momento de calma en medio de esta tristeza.",
    "Padre, escucha lo que guardo en lo más profundo de mi corazón.",
  ],
  HeartMood.hope: [
    "Señor, renueva mi esperanza cada día.",
    "Padre, gracias por la posibilidad de volver a empezar.",
    "Dios mío, ayúdame a mirar más allá de las dificultades presentes.",
    "Señor Jesús, fortalece mi confianza cuando no vea una salida clara.",
    "Padre bueno, deseo descubrir oportunidades donde antes veía obstáculos.",
    "Dios de amor, acompáñame en los proyectos que esperan una respuesta.",
    "Señor, que no olvide los días en que pude superar una dificultad.",
    "Padre, enseña a mi corazón a confiar sin exigir certezas inmediatas.",
    "Dios mío, te presento los sueños que intento construir.",
    "Señor, cuando me desanime, recuérdame por qué decidí comenzar.",
    "Padre, ayúdame a reconocer las posibilidades de este día.",
    "Dios de sabiduría, encamina mis planes hacia lo que es bueno.",
    "Señor Jesús, inspírame a seguir aprendiendo y creciendo.",
    "Padre, acompáñame mientras espero noticias importantes.",
    "Dios mío, quiero cultivar una esperanza que también cuide de otros.",
    "Señor, gracias por quienes me animan cuando mis fuerzas disminuyen.",
    "Padre, cuando una etapa termine, ayúdame a recibir la siguiente.",
    "Dios de misericordia, renueva mi deseo de levantarme después de un tropiezo.",
    "Señor, quiero aprender a celebrar los avances que parecen pequeños.",
    "Padre, pongo en tu presencia aquello que anhelo para mi futuro.",
  ],
  HeartMood.strength: [
    "Señor, dame fuerzas para afrontar este día.",
    "Padre, acompáñame cuando la responsabilidad pese sobre mis hombros.",
    "Dios mío, fortalece mi voluntad para hacer lo que considero correcto.",
    "Señor Jesús, dame valor cuando me cueste defender una decisión justa.",
    "Padre bueno, ayuda a mi corazón a perseverar sin endurecerse.",
    "Dios de sabiduría, recuérdame que pedir ayuda también requiere valentía.",
    "Señor, acompáñame cuando una tarea difícil ponga a prueba mi paciencia.",
    "Padre, quiero enfrentar los cambios sin dejar de cuidar de mí.",
    "Dios mío, fortalece mi ánimo después de una decepción.",
    "Señor, dame firmeza para cumplir mis compromisos con honestidad.",
    "Padre, ayúdame a recuperar el aliento cuando mi jornada sea agotadora.",
    "Dios de misericordia, concédeme valor para reconocer mis errores.",
    "Señor Jesús, inspira en mí la constancia necesaria para aprender.",
    "Padre, guarda mi corazón cuando reciba palabras injustas.",
    "Dios mío, quiero actuar con dignidad aun cuando sienta temor.",
    "Señor, acompáñame en los momentos en que debo comenzar de nuevo.",
    "Padre, fortalece mi capacidad de cuidar a quienes dependen de mí.",
    "Dios mío, ayúdame a mantener mis valores incluso bajo presión.",
    "Señor, cuando me sienta débil, recuérdame mi necesidad de descanso y apoyo.",
    "Padre, permite que mi esfuerzo esté guiado por el amor y no por el orgullo.",
  ],
};

const _petitions = <HeartMood, List<String>>{
  HeartMood.peace: [
    "Regálame paciencia para escuchar con atención.",
    "Que pueda responder con bondad incluso en los desacuerdos.",
    "Guía mis pensamientos hacia lo que construye armonía.",
    "Enséñame a hacer una pausa y confiar en ti.",
    "Que mis decisiones nazcan de la serenidad y no de la prisa.",
    "Permíteme reconocer tus bendiciones en los momentos tranquilos.",
    "Dame sabiduría para dejar ir las pequeñas ofensas.",
    "Que encuentre tiempo para compartir una conversación sin prisas.",
    "Ayúdame a dar descanso a mi cuerpo y a mi mente.",
    "Que mi presencia sea amable con quienes buscan consuelo.",
    "Muéstrame cómo resolver los conflictos sin lastimar.",
    "Dame un corazón dispuesto a perdonar con prudencia.",
    "Que hoy sepa poner límites con respeto.",
    "Permite que mi oración me devuelva claridad.",
    "Que pueda valorar el silencio sin sentir que pierdo el tiempo.",
    "Guía mi camino cuando cambien mis planes.",
    "Que aprenda a reconocer mis límites sin culpa.",
    "Ayúdame a cuidar la paz que comparto con mi familia.",
    "Que recuerde que no tengo que resolverlo todo de inmediato.",
  ],
  HeartMood.gratitude: [
    "Enséñame a valorar lo sencillo sin compararme con otros.",
    "Ayúdame a expresar mi agradecimiento a quienes lo merecen.",
    "Que recuerde compartir lo bueno que recibo.",
    "Dame generosidad para ofrecer mi tiempo con alegría.",
    "Que mis palabras reconozcan el esfuerzo ajeno.",
    "Guíame para cuidar responsablemente lo que tengo.",
    "Permite que mi gratitud se convierta en acciones concretas.",
    "Que pueda celebrar los logros de los demás sin envidia.",
    "Abre mis ojos a los detalles que antes ignoraba.",
    "Ayúdame a agradecer sin negar aquello que me cuesta.",
    "Que no olvide la ayuda que recibí en días difíciles.",
    "Enséñame a aprovechar las oportunidades con humildad.",
    "Que reconozca una bendición al terminar el día.",
    "Permíteme transmitir a mi familia una actitud agradecida.",
    "Que use con sabiduría los recursos que están a mi alcance.",
    "Guárdame de exigir siempre más sin apreciar lo presente.",
    "Dame sensibilidad hacia quienes tienen necesidades.",
    "Que sea capaz de recibir sin orgullo y de dar sin presumir.",
    "Ayúdame a honrar tu amor con mi forma de vivir.",
  ],
  HeartMood.worry: [
    "Dame valentía para pedir apoyo si lo necesito.",
    "Que pueda concentrarme en el siguiente paso posible.",
    "Ayúdame a distinguir lo que puedo cambiar de lo que debo aceptar.",
    "Guíame hacia decisiones prudentes, no impulsivas.",
    "Que encuentre tiempo para descansar sin dejar de cuidar mis deberes.",
    "Enséñame a hablar con alguien de confianza.",
    "Dame paciencia cuando las soluciones requieran tiempo.",
    "Que mis preocupaciones no me impidan valorar lo bueno de hoy.",
    "Permíteme poner mis pensamientos por escrito y ordenar mis prioridades.",
    "Ayúdame a evitar conclusiones precipitadas.",
    "Que pueda tratarme con compasión cuando me equivoque.",
    "Guía mis palabras cuando deba pedir ayuda o expresar una necesidad.",
    "Dame serenidad para respirar antes de reaccionar.",
    "Que no pierda la esperanza cuando algo no salga según lo previsto.",
    "Enséñame a resolver una dificultad a la vez.",
    "Que encuentre personas capaces de acompañarme con respeto.",
    "Permíteme tomar un momento de silencio y oración.",
    "Dame sabiduría para reconocer mis límites.",
    "Que mi fe me inspire a actuar con responsabilidad y cuidado.",
  ],
  HeartMood.sadness: [
    "Permíteme sentir sin juzgarme ni apresurar mi proceso.",
    "Dame confianza para buscar a alguien que sepa escucharme.",
    "Que encuentre el descanso que mi cuerpo y mi espíritu necesitan.",
    "Ayúdame a recordar que no tengo que fingir estar bien.",
    "Guíame hacia pequeños pasos de cuidado y esperanza.",
    "Que pueda aceptar el apoyo de las personas que me quieren.",
    "Enséñame a hablar de mi dolor cuando esté preparado.",
    "Permíteme conservar con cariño los recuerdos que me hacen bien.",
    "Que encuentre palabras sinceras para expresar lo que necesito.",
    "Ayúdame a tener paciencia conmigo durante este tiempo.",
    "Que no me aísle de quienes pueden ofrecerme compañía.",
    "Dame sensibilidad para reconocer un instante de alivio.",
    "Permíteme recordar que mis emociones merecen respeto.",
    "Que pueda reconocer mis límites y pedir orientación cuando haga falta.",
    "Dame serenidad para atravesar un día a la vez.",
    "Que encuentre consuelo en gestos sencillos de cariño.",
    "Ayúdame a cuidarme sin sentir culpa.",
    "Guía a las personas que me acompañan para que lo hagan con comprensión.",
    "Que mi fe me permita expresar incluso aquello que me resulta difícil.",
  ],
  HeartMood.hope: [
    "Dame paciencia para cuidar lo que todavía está creciendo.",
    "Que pueda dar un paso responsable hacia lo que deseo.",
    "Ayúdame a reconocer el valor de cada aprendizaje.",
    "Que mis expectativas no me impidan agradecer el presente.",
    "Permíteme compartir palabras de ánimo con quien las necesite.",
    "Guía mis decisiones con sabiduría y humildad.",
    "Que recuerde que cambiar de rumbo también puede ser necesario.",
    "Dame constancia para seguir haciendo el bien.",
    "Ayúdame a aceptar la incertidumbre sin perder la confianza.",
    "Que encuentre motivos para perseverar incluso en los días ordinarios.",
    "Permíteme aprender de quienes han recorrido caminos distintos.",
    "Dame creatividad para descubrir alternativas ante una dificultad.",
    "Que mi esperanza se exprese en acciones y no solo en deseos.",
    "Enséñame a vivir con gratitud mientras espero.",
    "Que conserve un corazón abierto a recibir apoyo.",
    "Dame discernimiento para reconocer cuándo continuar y cuándo descansar.",
    "Que pueda imaginar nuevos comienzos con prudencia.",
    "Ayúdame a valorar las oportunidades que hoy sí están disponibles.",
    "Que mi fe me impulse a tratar a los demás con bondad.",
  ],
  HeartMood.strength: [
    "Dame disciplina para avanzar sin descuidar mi bienestar.",
    "Que pueda tomar decisiones valientes sin perder la prudencia.",
    "Enséñame a establecer límites cuando sea necesario.",
    "Ayúdame a levantarme después de equivocarme.",
    "Que no confunda la fortaleza con tener que soportarlo todo.",
    "Guía mis actos hacia aquello que protege mi dignidad y la de otros.",
    "Permíteme reconocer un esfuerzo honesto, aunque aún no vea resultados.",
    "Dame paciencia para aprender de las dificultades.",
    "Que encuentre personas con quienes compartir mis responsabilidades.",
    "Enséñame a usar mis fuerzas para servir con alegría.",
    "Ayúdame a descansar cuando mis recursos se agoten.",
    "Que pueda hablar con respeto y firmeza ante los desacuerdos.",
    "Dame claridad para elegir mis prioridades.",
    "Que sea constante en mis compromisos sin exigirme perfección.",
    "Permíteme celebrar cada avance con humildad.",
    "Que encuentre valor para pedir disculpas cuando haga falta.",
    "Ayúdame a afrontar las decisiones difíciles con serenidad.",
    "Que recuerde el valor de actuar con integridad.",
    "Dame un corazón dispuesto a apoyar a quienes luchan a mi lado.",
  ],
};

/// Stable throughout a civil date, independent of the network or selection count.
String heartPrayerFor(HeartMood mood, DateTime date) {
  final day = (localPrayerDay(date) + mood.index * 53) % heartPrayerCycleDays;
  final openings = _openings[mood]!;
  final petitions = _petitions[mood]!;
  // 20 and 19 are coprime, so the first 365 pairs cannot repeat.
  return '${openings[day % openings.length]} '
      '${petitions[day % petitions.length]} Amén.';
}

class HeartPrayerPanel extends StatelessWidget {
  const HeartPrayerPanel({
    super.key,
    required this.date,
    required this.selection,
    required this.onSelected,
    required this.onShare,
    required this.fontSize,
  });

  final DateTime date;
  final HeartMood? selection;
  final ValueChanged<HeartMood?> onSelected;
  final ValueChanged<DevotionalText> onShare;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final selected = selection;
    final prayer = selected == null ? null : heartPrayerFor(selected, date);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('¿Cómo está tu corazón hoy?',
              style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final mood in HeartMood.values)
                  ChoiceChip(
                    label: Text(mood.label, style: const TextStyle(fontSize: 17)),
                    selected: selected == mood,
                    onSelected: (value) => onSelected(value ? mood : null),
                  ),
              ],
            ),
            if (selected != null && prayer != null) ...[
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Text(prayer, style: TextStyle(fontSize: fontSize, height: 1.5)),
              ),
              TextButton.icon(
                onPressed: () => onShare(DevotionalText(
                  prayer, selected.label, isScripture: false, heading: 'Oración',
                )),
                icon: const Icon(Icons.image_outlined),
                label: const Text('Compartir oración'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
