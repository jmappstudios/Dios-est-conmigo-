import 'package:flutter/foundation.dart';

const storeUrl =
    'https://play.google.com/store/apps/details?id=com.jmappstudios.dios_contigo';

// Enable only after the public store listing has been verified.
const storeLinkEnabled = bool.fromEnvironment('ENABLE_STORE_LINK');

String cardShareCaption({required bool publicLink, required bool preview}) {
  if (publicLink) return 'Dios Contigo · Descarga gratis:\n$storeUrl';
  if (preview) return 'Dios Contigo · Enlace previsto (aún no publicado):\n$storeUrl';
  return 'Dios Contigo · Biblia y devocionales';
}

String get shareCaption => cardShareCaption(
  publicLink: storeLinkEnabled && kReleaseMode,
  preview: !kReleaseMode,
);

bool get canCopyStoreLink => (storeLinkEnabled && kReleaseMode) || !kReleaseMode;
