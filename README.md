# Dios Contigo

Aplicación Flutter en español: Biblia Reina-Valera 1909 offline, devocionales, oraciones, frases, favoritos, racha y desafío de fe.

## Versión en desarrollo: 0.3.1+4
- Biblia de 66 libros y 1.189 capítulos empaquetada como recursos locales; 31.084 registros de versículos, según la edición digital referenciada. No se necesita acceso a Internet para leerlos.
- Selección de libro y capítulo, navegación y favoritos por versículo.
- Icono de Biblia negra en Android.
- APK de depuración para pruebas, no firmada para Google Play. Audio por versículo con voz local en español; requiere una voz instalada en Android. Dos minijuegos adicionales (verdadero/falso y completa el versículo). Anuncios y notificaciones reales aún no integrados.

## Texto y procedencia
Reina-Valera 1909 es de dominio público. Datos digitales de [BibleAquifer/ReinaValera1909](https://github.com/BibleAquifer/ReinaValera1909/tree/04af3a44ba26524e18197fe6ba9042a3dd62a8ba), versión v2026-06-15. El README de la fuente indica [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/); se atribuye la edición digital aquí y en la app. Se conservaron el texto, los números de versículo y los nombres de libros; se eliminaron solamente las etiquetas HTML de presentación y el espacio de separación.
Los números y el orden son los de la fuente, no se rellena ningún versículo con otra traducción.

## Instalación de pruebas
La edición 0.3.1 tiene identificador Android independiente `com.jmappstudios.dios_contigo.preview` y nombre Dios Contigo Pruebas. Puede coexistir con la edición anterior `com.jmappstudios.dios_contigo`; los datos no se comparten entre ambas. La firma sigue siendo de depuración y no garantiza actualizaciones entre runners. Para futuras actualizaciones de esta edición es imprescindible configurar una clave de pruebas persistente y privada; para Google Play se mantendrá el identificador original y su firma de producción.

## Compilación
GitHub Actions ejecuta las pruebas de datos y verifica el empaquetado antes de subir la APK. El flujo genera el proyecto Android y aplica el icono. La prueba física de instalación y lectura sin datos móviles sigue siendo necesaria.

## Vista previa 0.4.0

- Lectura editorial sin tarjetas por versículo; selector de capítulos, modo papel oscuro, letra ajustable, posición de capítulo guardada, acciones al tocar un versículo y audio de capítulo completo con voz española instalada.
- Cuatro juegos con rondas de 15, 25 o 40 preguntas, respuestas mezcladas, historial local, récords y rachas. Los retos de versículos y libros usan el texto incluido; las preguntas vuelven a aparecer al agotar el banco.
- Recordatorios diarios de mañana y noche opcionales, con horarios locales, permiso del sistema y prueba inmediata. Alarmas inexactas de Android: el ahorro de batería puede retrasarlas; tras forzar detención puede ser necesario abrir de nuevo la app.
- Identidad independiente `com.jmappstudios.dios_contigo.preview.v04` para evitar conflicto con las APK de prueba anteriores. No comparte favoritos ni progreso con ellas. Firma debug; no es una versión de publicación.
