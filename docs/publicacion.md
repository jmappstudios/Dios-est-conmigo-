# Publicación y pruebas Android

## Firma y Google Play

El identificador de producción es `com.jmappstudios.dios_contigo`. Confirma su disponibilidad en Play Console y el código de versión antes de subir. Si ya existe allí, usa el registro de la app y la clave de subida autorizada para ese registro. Usa Play App Signing y conserva una copia segura y separada de la clave de subida. Para una primera publicación, la persona titular puede seguir el asistente de Play Console para registrar su clave de subida.

En un checkout limpio genera el proyecto Android como indica el README. En una terminal privada configura `ANDROID_UPLOAD_STORE` con la ruta absoluta al keystore existente y `ANDROID_UPLOAD_STORE_PASSWORD`, `ANDROID_UPLOAD_KEY_ALIAS` y `ANDROID_UPLOAD_KEY_PASSWORD` mediante un gestor de secretos. Ejecuta:

```sh
python3 scripts/brand_android.py --production
flutter pub get
flutter build appbundle --release
jarsigner -verify build/app/outputs/bundle/release/app-release.aab
```

Comprueba por separado que el certificado incluido coincide con el certificado de subida de Play Console. La edición de producción estándar deja los anuncios desactivados y excluye permisos de identificadores publicitarios y Privacy Sandbox del manifiesto combinado. La variante con AdMob requiere una decisión explícita del titular y la preparación descrita abajo.

Si se autoriza automatizar la firma, guarda `ANDROID_UPLOAD_STORE_BASE64`, `ANDROID_UPLOAD_STORE_PASSWORD`, `ANDROID_UPLOAD_KEY_ALIAS` y `ANDROID_UPLOAD_KEY_PASSWORD` como secretos del entorno protegido de GitHub **Settings → Environments**. Base64 es solo la codificación del archivo. Restringe el entorno a una rama de publicación y a ejecuciones manuales aprobadas. Decodifica el archivo a una ruta privada bajo `RUNNER_TEMP` sin imprimirlo, con permisos de lectura exclusivos del runner. Exporta esa ruta como `ANDROID_UPLOAD_STORE` en el paso de firma y borra el archivo en un paso de limpieza que se ejecute incluso cuando falle la compilación. Mantén ese flujo separado de los PR y de la compilación de vista previa.

Una actualización Android mantiene datos cuando coinciden el identificador y el certificado de firma. Las vistas previas 0.4, 0.5 y 0.6 tienen identificadores separados. Favoritos, progreso y recordatorios se conservan en su instalación de origen. Una transferencia futura requeriría exportación e importación explícitas en las dos ediciones. Evita desinstalar el origen mientras se necesiten esos datos.

En Play Console prepara ficha, imágenes, clasificación de contenido, público objetivo, período de pruebas aplicable a la cuenta, declaración de anuncios y Seguridad de los datos. Incluye una URL pública de la política de privacidad y revisa los requisitos vigentes de API objetivo y bibliotecas nativas. Verifica en una pista interna que el paquete existe, arranca y lee offline antes de solicitar publicación.

## Tamaño y enlaces al compartir

La vista previa universal presenta tres ABI; el artefacto ARM64 omite las bibliotecas que no necesita un teléfono compatible. Ambos incluyen la misma Biblia, audios y tarjetas. Para la distribución definitiva usa el AAB firmado en modo release: Google Play entrega los APK optimizados por dispositivo, sin el motor de depuración. Mide el tamaño de descarga desde Play Console o bundletool; no deduzcas el peso final a partir de la APK debug.

Una vez comprobada públicamente la ficha de `com.jmappstudios.dios_contigo`, añade `--dart-define=ENABLE_STORE_LINK=true` al comando de compilación release (también al comando con anuncios, si corresponde). Se activa el texto «Descarga gratis» junto con la imagen, sin prometer un enlace antes de publicar. Algunos receptores omiten el texto asociado a imágenes; la tarjeta tiene un botón para copiar el enlace.

## AdMob

La vista previa usa identificadores de muestra y solicitudes no personalizadas. La variante con anuncios de producción tiene configurados los identificadores facilitados por Juan para Dios Contigo. Una vez confirmados público objetivo, mensajes de privacidad UMP en AdMob, consentimiento, declaraciones de Seguridad de los datos, política de privacidad, verificación app-ads.txt y ficha de Google Play, en un checkout limpio con firma autorizada ejecuta:

```sh
python3 scripts/brand_android.py --production --enable-ads
flutter pub get
flutter build appbundle --release --dart-define=ENABLE_PRODUCTION_ADS=true
```

No ejecutar una compilación con solicitudes reales para probarla fuera de las pruebas autorizadas; usar unidades de muestra en debug y dispositivos de prueba registrados al verificar producción. El código comprueba UMP canRequestAds antes de inicializar y solicitar anuncios, consulta las opciones de privacidad y aplica categoría general y solicitudes no personalizadas. No se declara al usuario como mayor de edad de forma automática. La revisión de la política de familias y del público objetivo puede requerir un flujo de edad adicional o mantener los anuncios desactivados. La funcionalidad offline no depende de los anuncios. Verificar que cada recompensa sea opcional, entrega una pista local tras la confirmación del SDK y tiene límite de tres visualizaciones diarias, además del límite remoto configurado en AdMob. No se habilitan anuncios intersticiales obligatorios.

## Pruebas en Android

- Instala la APK, abre Biblia, busca «Juan 3:16» y abre el resultado. Guarda el versículo, cierra la app y verifica el capítulo y el favorito tras volver a abrir. Repite sin red.
- Con TalkBack y letra al 200 %, recorre el lector y activa Buscar, Escuchar y Detener audio por sus etiquetas. Prueba sin voz española instalada y luego con voz offline instalada y red apagada. Escucha un capítulo largo, cambia de capítulo y comprueba que se detiene.
- En Android 13 o posterior rechaza el permiso primero, prueba la notificación, concede el permiso desde Android y vuelve a probar. Activa ambos horarios, edita uno y desactiva el otro. Comprueba que solo el habilitado queda programado.
- Reinicia y desbloquea el teléfono. Cambia la zona horaria y la hora local y comprueba que el aviso se vuelve a programar en el horario local elegido. Prueba con ahorro de batería y registra la hora real de entrega. Los avisos son aproximados.
- Termina una ronda con y sin red. Con la opción de compilación de anuncios de prueba, comprueba que el banner aparece solo en resultados si Google lo sirve. Abre Inicio, Biblia, Orar, Juegos y Favoritos con un anuncio de prueba disponible; comprueba que aparece como máximo un banner, separado de los botones. Verifica que la partida, la oración guiada y el diario no contienen banners. Completa una ronda y una lectura de mañana o noche, verifica que la recompensa es voluntaria, y que el crédito solo se concede al confirmar el SDK. Repite con red apagada y con anuncios rechazados.

- En 0.6, prueba ambos avisos ilustrados desde Ajustes. Toca cada aviso y comprueba que abre la tarjeta de su horario. Abre **Compartir imagen** y elige una aplicación instalada. La opción de publicar un estado depende de la aplicación de destino.
- En Orar, inicia lluvia u olas, cambia de sonido y comprueba que se detiene al salir o poner la app en segundo plano. En Juegos, comprueba los sonidos de acierto e intento, el interruptor de audio y la persistencia de un nivel desbloqueado.
- Elige tema oscuro en Ajustes, vuelve a abrir la app y revisa el lector y los controles del juego.
