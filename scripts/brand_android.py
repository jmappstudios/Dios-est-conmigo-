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
application.set("{" + ns + "}label", "Dios Contigo")
application.set("{" + ns + "}icon", "@drawable/ic_bible")
application.set("{" + ns + "}roundIcon", "@drawable/ic_bible")
queries = tree.getroot().find("queries")
if queries is None:
    queries = ET.SubElement(tree.getroot(), "queries")
intent = ET.SubElement(queries, "intent")
ET.SubElement(intent, "action", {"{" + ns + "}name": "android.intent.action.TTS_SERVICE"})
activities = list(Path("android/app/src/main/kotlin").rglob("MainActivity.kt"))
assert len(activities) == 1, activities
shutil.copyfile("branding/MainActivity.kt", activities[0])
tree.write(manifest, encoding="utf-8", xml_declaration=True)
