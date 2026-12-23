import argparse
import os
import re
from pathlib import Path
import shutil
import xml.etree.ElementTree as ET

parser = argparse.ArgumentParser()
parser.add_argument("--production", action="store_true")
parser.add_argument("--enable-ads", action="store_true")
args = parser.parse_args()
production = args.production
live_ads = args.enable_ads
if live_ads and not production:
    parser.error("Live ads require a signed production build; previews use sample IDs.")
signing_variables = ("ANDROID_UPLOAD_STORE", "ANDROID_UPLOAD_STORE_PASSWORD",
                     "ANDROID_UPLOAD_KEY_ALIAS", "ANDROID_UPLOAD_KEY_PASSWORD")
if production and (not all(os.environ.get(key) for key in signing_variables)
                   or not Path(os.environ.get("ANDROID_UPLOAD_STORE", "")).is_file()):
    parser.error("Production requires an existing upload keystore and its signing environment variables.")

res = Path("android/app/src/main/res/drawable-nodpi")
res.mkdir(parents=True, exist_ok=True)
shutil.copyfile("branding/ic_bible.png", res / "ic_bible.png")
manifest = Path("android/app/src/main/AndroidManifest.xml")
ns = "http://schemas.android.com/apk/res/android"
ET.register_namespace("android", ns)
tree = ET.parse(manifest)
application = tree.getroot().find("application")
assert application is not None
application.set("{" + ns + "}label", "Dios Contigo" if production else "Dios Contigo 1.1.0 Pruebas")
application.set("{" + ns + "}icon", "@drawable/ic_bible")
application.set("{" + ns + "}roundIcon", "@drawable/ic_bible")
activity = application.find("activity")
assert activity is not None and activity.get("{" + ns + "}name", "").endswith("MainActivity")
activity.set("{" + ns + "}name", "com.jmappstudios.dios_contigo.MainActivity")
queries = tree.getroot().find("queries")
if queries is None:
    queries = ET.SubElement(tree.getroot(), "queries")
ET.SubElement(application, "meta-data", {
    f"{{{ns}}}name": "com.google.android.gms.ads.APPLICATION_ID",
    f"{{{ns}}}value": "ca-app-pub-2945913298554024~2041715995" if live_ads else "ca-app-pub-3940256099942544~3347511713",
})
ET.SubElement(application, "meta-data", {
    f"{{{ns}}}name": "com.google.android.gms.ads.DELAY_APP_MEASUREMENT_INIT",
    f"{{{ns}}}value": "true",
})
if production and not live_ads:
    tools_ns = "http://schemas.android.com/tools"
    ET.register_namespace("tools", tools_ns)
    ET.SubElement(application, "provider", {
        f"{{{ns}}}name": "com.google.android.gms.ads.MobileAdsInitProvider",
        f"{{{tools_ns}}}node": "remove",
    })
    for permission in ("android.permission.INTERNET", "android.permission.ACCESS_NETWORK_STATE", "com.google.android.gms.permission.AD_ID", "android.permission.ACCESS_ADSERVICES_AD_ID",
                       "android.permission.ACCESS_ADSERVICES_ATTRIBUTION", "android.permission.ACCESS_ADSERVICES_TOPICS"):
        ET.SubElement(tree.getroot(), "uses-permission", {
            f"{{{ns}}}name": permission, f"{{{tools_ns}}}node": "remove",
        })
intent = ET.SubElement(queries, "intent")
ET.SubElement(intent, "action", {"{" + ns + "}name": "android.intent.action.TTS_SERVICE"})
activities = list(Path("android/app/src/main/kotlin").rglob("MainActivity.kt"))
assert len(activities) == 1, activities
shutil.copyfile("branding/MainActivity.kt", activities[0])
for name in ("ReminderReceiver.kt", "DeviceMedia.kt"):
    shutil.copyfile(Path("branding") / name, activities[0].parent / name)
provider = ET.SubElement(application, "provider", {
    f"{{{ns}}}name": "androidx.core.content.FileProvider",
    f"{{{ns}}}authorities": "${applicationId}.cards",
    f"{{{ns}}}exported": "false",
    f"{{{ns}}}grantUriPermissions": "true",
})
ET.SubElement(provider, "meta-data", {
    f"{{{ns}}}name": "android.support.FILE_PROVIDER_PATHS",
    f"{{{ns}}}resource": "@xml/devotional_share",
})
share_paths = Path("android/app/src/main/res/xml/devotional_share.xml")
share_paths.parent.mkdir(parents=True, exist_ok=True)
share_paths.write_text('<paths><cache-path name="cards" path="devotional_share/"/></paths>', encoding="utf-8")
for permission in ("android.permission.POST_NOTIFICATIONS", "android.permission.RECEIVE_BOOT_COMPLETED"):
    ET.SubElement(tree.getroot(), "uses-permission", {"{" + ns + "}name": permission})
receiver = ET.SubElement(application, "receiver", {"{" + ns + "}name": "com.jmappstudios.dios_contigo.ReminderReceiver", "{" + ns + "}exported": "false"})
intent_filter = ET.SubElement(receiver, "intent-filter")
for action in ("android.intent.action.BOOT_COMPLETED", "android.intent.action.TIME_SET", "android.intent.action.TIMEZONE_CHANGED", "android.intent.action.MY_PACKAGE_REPLACED"):
    ET.SubElement(intent_filter, "action", {"{" + ns + "}name": action})
tree.write(manifest, encoding="utf-8", xml_declaration=True)

# Apply the selected identity to the generated Gradle Kotlin scaffold.
gradle = Path("android/app/build.gradle.kts")
source = gradle.read_text(encoding="utf-8")
if not production:
    source, count = re.subn(
        r'applicationId = "com\.jmappstudios\.dios_contigo"',
        'applicationId = "com.jmappstudios.dios_contigo.preview.v110"',
        source,
    )
    assert count == 1, "Expected exactly one applicationId"
else:
    source = source.replace("    buildTypes {", """    signingConfigs {
        create("upload") {
            storeFile = file(System.getenv("ANDROID_UPLOAD_STORE"))
            storePassword = System.getenv("ANDROID_UPLOAD_STORE_PASSWORD")
            keyAlias = System.getenv("ANDROID_UPLOAD_KEY_ALIAS")
            keyPassword = System.getenv("ANDROID_UPLOAD_KEY_PASSWORD")
        }
    }

    buildTypes {""")
source = source.replace(
    "            // TODO: Add your own signing config for the release build.\n"
    "            // Signing with the debug keys for now, so `flutter run --release` works.\n",
    "",
)
assert source.count('signingConfig = signingConfigs.getByName("debug")') == 1
source = source.replace(
    'signingConfig = signingConfigs.getByName("debug")',
    'signingConfig = signingConfigs.getByName("upload")' if production
    else '// Preview release output is disabled below.'
)
if not production:
    source += """
androidComponents {
    beforeVariants(selector().withBuildType("release")) { it.enable = false }
}
"""
gradle.write_text(source, encoding="utf-8")
