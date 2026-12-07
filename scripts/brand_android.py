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
tree.write(manifest, encoding="utf-8", xml_declaration=True)
