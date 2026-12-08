# Entrega a Codex — Dios Contigo

## Objetivo
Terminar una aplicación Android gratuita, en español, profesional, ligera y poco invasiva. Trabajar sobre la versión 0.4.0 de pruebas, no sobre la versión 0.1 ni únicamente la rama main antigua. No sustituir el proyecto ni perder sus funciones existentes.

## Punto de partida verificado
- Repositorio: jmappstudios/Dios-est-conmigo-
- Base: feature/audio-minijuegos, commit d6b6b2d5228e7d4ae9a800a72579eeb6d9ae4d64.
- Flutter/Dart; Android nativo Kotlin para voz y notificaciones; assets offline.
- Versión 0.4.0+5. CI #11 exitosa, cinco pruebas pasaron: https://github.com/jmappstudios/Dios-est-conmigo-/actions/runs/47962772021
- APK de pruebas: https://github.com/jmappstudios/Dios-est-conmigo-/actions/runs/47962772021/artifacts/16124326951
- Biblia Reina-Valera 1909, dominio público, 66 libros, 1.189 capítulos, 31.084 registros de versículos; fuente digital BibleAquifer/ReinaValera1909. Conservar integridad, atribución y funcionamiento offline.
- Icono de Biblia negra. Lector editorial con letra serif, capítulo guardado, modos claro/oscuro, audio por versículo o capítulo (requiere voz offline española instalada).
- Juegos: trivia, verdadero/falso, completar versículos, localizar libro; rondas 15/25/40, historial local y más de 800 preguntas únicas en cada uno de los dos modos derivados del texto.
- Recordatorios Android de mañana/noche, opcionales, locales, con permiso y prueba inmediata. No se verificó entrega en teléfono real.
- La APK de pruebas usa com.jmappstudios.dios_contigo.preview.v04, firma debug. Identificador distinto evita conflicto con APK previas, pero no comparte datos. No está lista para Google Play.

## Prioridades de finalización
1. Revisar el código, ejecutar las pruebas, análisis estático y compilar. Añadir pruebas de interfaz en tamaños pequeños y letra grande, navegación, persistencia del lector, accesibilidad (TalkBack), audio, juegos y recordatorios. Corregir fallos reales. Probar instalación y navegación en emulador si está disponible, distinguir pruebas simuladas de pruebas físicas.
2. Refinar una interfaz original, llamativa y tranquila: Biblia de aspecto editorial, texto amplio, navegación discreta sin tarjetas por versículo; libro/capítulo, favoritos, búsqueda offline y controles de lectura accesibles. No copiar exactamente una interfaz propietaria. Evitar anuncios o diálogos durante lectura o oración.
3. Ampliar diversificación y profundidad de juegos: banco de preguntas revisadas con referencias bíblicas, modos con retos más variados, dificultad, progresión, resultados y evitar repetir preguntas ya contestadas hasta agotar el banco. Mantener juego offline y no presentar texto bíblico alterado como cita.
4. Verificar notificaciones en Android 13+, reinicio, cambios de zona/horario y ahorro de batería. Horarios editables, consentimiento previo y desactivación fácil. No prometer exactitud de alarmas inexactas. Audio offline requiere voz instalada, informar cuando no esté.
5. Preparar la versión de publicación: fijar applicationId definitivo, definir firma estable y una estrategia de migración de datos si es viable; no crear ni publicar claves privadas en el repositorio, no pedir contraseñas por chat. Documentar configuración segura de GitHub Secrets; si no existen credenciales de firma, generar instrucciones y una compilación de pruebas identificada como tal, no fingir una release firmada.
6. Preparar monetización discreta con AdMob, usando IDs de prueba durante desarrollo; no inventar IDs de producción ni colocar anuncios invasivos en Biblia, oración o notificaciones. Mantener las funciones esenciales gratuitas y offline. Preparar política de privacidad según comportamiento real, requisitos de consentimiento y configuración Play Console; no publicar ni activar anuncios reales sin aprobación del titular.
7. Actualizar README, instrucciones de compilación y pruebas y versión. Generar APK de pruebas y AAB de release cuando exista firma/configuración apropiada. Entregar un PR con cambios revisables, resultados concretos de pruebas, artefactos y limitaciones; no hacer merge ni publicar en Google Play sin aprobación.

## Entrega
Trabaja desde la rama codex/finalizar-app; conserva la rama anterior y main. La CI actual se dispara en main y feature/audio-minijuegos: ajustar de forma acotada para probar ramas/PRs nuevos si es necesario. No modificar servicios externos ni secretos sin autorización. Prioriza cambios verificables; si faltan credenciales o un dispositivo físico, deja el trabajo técnico completo hasta el bloqueo y explica qué queda.
