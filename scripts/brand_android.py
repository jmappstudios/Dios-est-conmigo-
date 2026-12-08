from pathlib import Path
import shutil
import xml.etree.ElementTree as ET

res = Path("android/app/src/main/res/drawable")
res.mkdir(parents=True, exist_ok=True)
shutil.copyfile("branding/ic_bible.xml", res / "ic_bible.xml")
manifest = Path("android/app/src/main/AndroidManifest.xml")
ns = "http://schemas.android.com/apk/res/android"
ET.register_namespace("android", ns)
tree = ET.parse(manifest)
application = tree.getroot().find("application")
assert application is not None
application.set("{" + ns + "}label", "Dios Contigo 0.4 Pruebas")
application.set("{" + ns + "}icon", "@drawable/ic_bible")
application.set("{" + ns + "}roundIcon", "@drawable/ic_bible")
activity = application.find("activity")
assert activity is not None and activity.get("{" + ns + "}name", "").endswith("MainActivity")
activity.set("{" + ns + "}name", "com.jmappstudios.dios_contigo.MainActivity")
queries = tree.getroot().find("queries")
if queries is None:
    queries = ET.SubElement(tree.getroot(), "queries")
intent = ET.SubElement(queries, "intent")
ET.SubElement(intent, "action", {"{" + ns + "}name": "android.intent.action.TTS_SERVICE"})
activities = list(Path("android/app/src/main/kotlin").rglob("MainActivity.kt"))
assert len(activities) == 1, activities
shutil.copyfile("branding/MainActivity.kt", activities[0])
shutil.copyfile("branding/ReminderReceiver.kt", activities[0].parent / "ReminderReceiver.kt")
for permission in ("android.permission.POST_NOTIFICATIONS", "android.permission.RECEIVE_BOOT_COMPLETED"):
    ET.SubElement(tree.getroot(), "uses-permission", {"{" + ns + "}name": permission})
receiver = ET.SubElement(application, "receiver", {"{" + ns + "}name": "com.jmappstudios.dios_contigo.ReminderReceiver", "{" + ns + "}exported": "false"})
intent_filter = ET.SubElement(receiver, "intent-filter")
for action in ("android.intent.action.BOOT_COMPLETED", "android.intent.action.TIME_SET", "android.intent.action.TIMEZONE_CHANGED", "android.intent.action.MY_PACKAGE_REPLACED"):
    ET.SubElement(intent_filter, "action", {"{" + ns + "}name": action})
tree.write(manifest, encoding="utf-8", xml_declaration=True)

# Keep the Kotlin namespace and method channel unchanged; use an independent
# application ID for preview installations so old debug signatures cannot conflict.
import re
gradle = Path("android/app/build.gradle.kts")
if not gradle.exists():
    gradle = Path("android/app/build.gradle")
source = gradle.read_text(encoding="utf-8")
source, count = re.subn(r'(applicationId\s*(?:=\s*)?["\'])com\.jmappstudios\.dios_contigo(["\'])',
                        r'\g<1>com.jmappstudios.dios_contigo.preview.v04\2', source)
assert count == 1, "Expected exactly one applicationId"
gradle.write_text(source, encoding="utf-8")
