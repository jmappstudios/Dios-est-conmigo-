"""Install the CI APK and exercise the reader offline on an Android emulator."""
from datetime import date
import json
import re
import subprocess
import sys
import time
import xml.etree.ElementTree as ET
import zipfile

PACKAGE = "com.jmappstudios.dios_contigo.preview.v111"
ACTIVITY = f"{PACKAGE}/com.jmappstudios.dios_contigo.MainActivity"


def adb(*args):
    return subprocess.check_output(["adb", *args], text=True, timeout=45)


def wait_for(label, timeout=60, checked=None, exact=False):
    deadline = time.monotonic() + timeout
    while time.monotonic() < deadline:
        try:
            adb("shell", "rm", "-f", "/sdcard/dios-smoke.xml")
            adb("shell", "uiautomator", "dump", "/sdcard/dios-smoke.xml")
            tree = ET.fromstring(adb("shell", "cat", "/sdcard/dios-smoke.xml"))
        except (ET.ParseError, subprocess.CalledProcessError):
            time.sleep(1)
            continue
        for node in tree.iter("node"):
            names = [node.get(key, "") for key in ("text", "content-desc")]
            matches = label in names if exact else any(label in name for name in names)
            if matches and (checked is None or node.get("checked") == checked):
                return node
        time.sleep(1)
    raise AssertionError(f"Android UI did not show {label!r}")


def reveal(label, scroll=False, exact=False):
    if scroll:
        for _ in range(3):
            try:
                return wait_for(label, timeout=6, exact=exact)
            except AssertionError:
                adb("shell", "input", "swipe", "240", "775", "240", "330", "350")
    return wait_for(label, exact=exact)


def tap(label, scroll=False, exact=False):
    bounds = reveal(label, scroll, exact).attrib["bounds"]
    x1, y1, x2, y2 = map(int, re.findall(r"\d+", bounds))
    adb("shell", "input", "tap", str((x1 + x2) // 2), str((y1 + y2) // 2))


def launch():
    result = adb("shell", "am", "start", "-n", ACTIVITY)
    if "Error" in result or "Exception" in result:
        raise AssertionError(result)


def verify_notification(catalogue):
    # Return to a known home screen before locating the settings action.
    adb("shell", "am", "force-stop", PACKAGE)
    launch()
    wait_for("Dios Contigo")
    tap("Ajustes y recordatorios")
    tap("Sonidos de la aplicación")
    wait_for("Sonidos de la aplicación", checked="false")
    reveal("Las notificaciones necesitan permiso", scroll=True)
    adb("shell", "pm", "grant", PACKAGE, "android.permission.POST_NOTIFICATIONS")
    tap("Probar notificación ahora", scroll=True)
    check_notification("Oración de la mañana", catalogue["morning"])
    adb("shell", "cmd", "statusbar", "expand-notifications")
    tap("Oración de la mañana")
    wait_for("Meditación")
    wait_for("Oración de la mañana")
    for action, title in [("Compartir meditación", "Meditación"), ("Compartir oración", "Oración")]:
        tap(action, exact=True)
        wait_for(f"{title}. ")
        tap("Compartir imagen", scroll=True, exact=True)
        # Wait until Android is ready to accept the Back key.
        wait_for("Sharing image", timeout=30, exact=True)
        adb("shell", "input", "keyevent", "KEYCODE_BACK")
        wait_for("Tarjetas bíblicas")
        adb("shell", "input", "keyevent", "KEYCODE_BACK")
        wait_for("Compartir meditación")
    tap("Ajustes y recordatorios")
    tap("Probar la tarjeta de la tarde", scroll=True)
    check_notification("Oración de la tarde", catalogue["afternoon"])
    adb("shell", "cmd", "statusbar", "expand-notifications")
    tap("Oración de la tarde")
    wait_for("Meditación")
    wait_for("Oración de la tarde")
    tap("Ajustes y recordatorios")
    tap("Probar la oración nocturna", scroll=True)
    check_notification("Oración nocturna", catalogue["evening"])
    adb("shell", "cmd", "statusbar", "expand-notifications")
    tap("Oración nocturna")
    wait_for("Oración nocturna")
    wait_for("Meditación")
    tap("Amén", scroll=True, exact=True)
    wait_for("Oración completada")
    print("Three illustrated notifications opened guided prayers; individual meditation and prayer images and Amén were verified.")


def check_notification(greeting, entries):
    local_date = date.fromisoformat(adb("shell", "date", "+%Y-%m-%d").strip())
    day = (local_date - date(1970, 1, 1)).days
    prayer = entries[day % len(entries)]["prayer"]
    # Posting crosses the Flutter channel and Android notification service.
    deadline = time.monotonic() + 20
    while time.monotonic() < deadline:
        report = adb("shell", "dumpsys", "notification", "--noredact")
        if (f"pkg={PACKAGE}" in report and greeting in report
                and prayer in report and "BigPictureStyle" in report and ("Orar" in report or "actions=1" in report)):
            print(f"Android 35 reported the optional test notification: {greeting}.")
            return
        time.sleep(1)
    print("\n".join(line for line in report.splitlines() if PACKAGE in line))
    raise AssertionError("Android did not post the test notification within 20 seconds")


def finish_quiz(length):
    for index in range(length):
        for _ in range(3):
            adb("shell", "input", "swipe", "240", "300", "240", "820", "250")
        wait_for(f"Pregunta {index+1} / {length}", timeout=30)
        tap("Opción 1", scroll=True)
        tap("Ver resultados" if index==length-1 else "Continuar", scroll=True, exact=True)


def verify_online_game_ad():
    # The preview uses Google's test interstitial unit, never a live ad unit.
    adb("shell", "svc", "wifi", "enable")
    adb("shell", "svc", "data", "enable")
    adb("shell", "am", "force-stop", PACKAGE)
    adb("logcat", "-c")
    launch()
    tap("Pestaña 4 de 5")
    wait_for("Aventura de fe")
    tap("Verdadero o falso", scroll=True)
    wait_for("Pregunta 1 / 10", timeout=90)
    finish_quiz(10)
    deadline=time.monotonic()+15
    while time.monotonic()<deadline:
        log=adb("logcat","-d","-s","flutter:I")
        if "Dios Contigo game interstitial displayed" in log:
            print("Observed automatic test interstitial after completing an online game.")
            return
        time.sleep(1)
    wait_for("Siguiente desafío",timeout=30)
    print("No test interstitial inventory was observed; result and next challenge remained available.")


def main():
    with zipfile.ZipFile(sys.argv[1]) as apk:
        catalogue = json.loads(apk.read("assets/flutter_assets/assets/prayers.json"))
    print(adb("install", sys.argv[1]), end="")
    adb("shell", "input", "keyevent", "KEYCODE_WAKEUP")
    adb("shell", "wm", "dismiss-keyguard")
    # Give the scrollable settings and action buttons a phone-sized viewport.
    adb("shell", "wm", "size", "480x960")
    adb("shell", "wm", "density", "160")
    adb("shell", "svc", "wifi", "disable")
    adb("shell", "svc", "data", "disable")
    try:
        launch()
        wait_for("Dios Contigo")
        wait_for("¿Sabías esto?")
        tap("Abrir la Biblia", scroll=True, exact=True)
        wait_for("Génesis 1")
        wait_for("EN el principio")
        tap("Capítulo siguiente")
        wait_for("Génesis 2")
        adb("shell", "am", "force-stop", PACKAGE)
        launch()
        tap("Pestaña 2 de 5")
        wait_for("Génesis 2")
        print("Installed, opened Bible offline, changed chapter and restored it after force-stop.")
        adb("shell", "input", "keyevent", "KEYCODE_BACK")
        tap("Pestaña 4 de 5")
        wait_for("Aventura de fe")
        tap("Reto diario", scroll=True)
        wait_for("Pregunta 1 / 10", timeout=90)
        tap("Guardar y volver")
        tap("Continuar partida guardada", scroll=True)
        wait_for("Pregunta 1 / 10")
        print("Opened an offline daily game and resumed the saved round.")
        finish_quiz(10)
        wait_for("¡Camino completado!")
        tap("Siguiente desafío", scroll=True)
        wait_for("Desafío extra 1")
        wait_for("Pregunta 1 / 25")
        print("Completed an offline date-based challenge; the next round was a new extra challenge.")
        verify_notification(catalogue)
        verify_online_game_ad()
    except Exception:
        print(adb("logcat", "-d", "-t", "250", "AndroidRuntime:E", "flutter:V", "ActivityTaskManager:W", "*:S"), flush=True)
        print(adb("shell", "cat", "/sdcard/dios-smoke.xml"), flush=True)
        raise
    finally:
        adb("shell", "wm", "size", "reset")
        adb("shell", "wm", "density", "reset")
        adb("shell", "svc", "wifi", "enable")
        adb("shell", "svc", "data", "enable")


if __name__ == "__main__":
    main()
