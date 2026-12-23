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


def read_ui():
    adb("shell", "rm", "-f", "/sdcard/dios-smoke.xml")
    adb("shell", "uiautomator", "dump", "/sdcard/dios-smoke.xml")
    return ET.fromstring(adb("shell", "cat", "/sdcard/dios-smoke.xml"))


def ui_node(tree, label, checked=None, exact=False):
    for node in tree.iter("node"):
        names = [node.get(key, "") for key in ("text", "content-desc")]
        matches = label in names if exact else any(label in name for name in names)
        if matches and (checked is None or node.get("checked") == checked):
            return node
    return None


def tap_node(node):
    x1, y1, x2, y2 = map(int, re.findall(r"\d+", node.attrib["bounds"]))
    adb("shell", "input", "tap", str((x1 + x2) // 2), str((y1 + y2) // 2))


def wait_for(label, timeout=60, checked=None, exact=False):
    deadline = time.monotonic() + timeout
    while time.monotonic() < deadline:
        try:
            tree = read_ui()
        except (ET.ParseError, subprocess.CalledProcessError):
            time.sleep(1)
            continue
        # Recover only from an unrelated launcher ANR, never an app ANR.
        launcher = ui_node(tree, "Pixel Launcher isn't responding", exact=True)
        if launcher is not None:
            close = ui_node(tree, "Close app", exact=True)
            if close is not None:
                tap_node(close)
                launch()
                continue
        node = ui_node(tree, label, checked, exact)
        if node is not None:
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
    tap_node(reveal(label, scroll, exact))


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


def finish_quiz(length, start_index=0):
    for index in range(start_index, length):
        for _ in range(3):
            adb("shell", "input", "swipe", "240", "300", "240", "820", "250")
        wait_for(f"Pregunta {index+1} / {length}", timeout=30)
        tap("Opción 1", scroll=True)
        tap("Ver resultados" if index==length-1 else "Continuar", scroll=True, exact=True)


def resume_saved_round(expected):
    # When the hub reloads its banner, the button can move between
    # the UI dump and the tap. Require a stable, current app button;
    # retry only while it is still visible, then assert the exact progress.
    label = "Continuar partida guardada"
    wait_for("Aventura de fe")
    for attempt in range(3):
        first = reveal(label, scroll=True, exact=True)
        time.sleep(2)
        second = wait_for(label, timeout=15, exact=True)
        if first.get("bounds") != second.get("bounds"):
            second = wait_for(label, timeout=15, exact=True)
        if second.get("package") != PACKAGE or second.get("clickable") != "true":
            raise AssertionError("Saved-round action was not an enabled app control")
        tap_node(second)
        try:
            return wait_for(expected, timeout=12)
        except AssertionError:
            if attempt == 2:
                raise
            # If navigation occurred, allow it to complete without another tap.
            try:
                wait_for(label, timeout=8, exact=True)
            except AssertionError:
                return wait_for(expected, timeout=45)
            print("Retrying saved-round button after hub layout changed.", flush=True)


def wait_for_game_result(timeout=120):
    # An automatic interstitial can be in front of the result screen.
    # Never tap an ad creative: only dismiss a confirmed Google test ad.
    deadline = time.monotonic() + timeout
    observed = False
    while time.monotonic() < deadline:
        try:
            tree = read_ui()
        except (ET.ParseError, subprocess.CalledProcessError):
            time.sleep(1)
            continue
        # Both banners and interstitials contain "Test Ad". A banner
        # must not block the visible results or count as an interstitial.
        result = ui_node(tree, "¡Camino completado!")
        if result is not None:
            if observed:
                print("Observed and dismissed the automatic test interstitial after completing the game.")
            return observed
        if ui_node(tree, "Test Ad", exact=True) is not None:
            close = ui_node(tree, "Close", exact=True)
            if (close is not None and close.get("class") == "android.widget.Button"
                    and close.get("package") == PACKAGE
                    and close.get("enabled") == "true"):
                observed = True
                tap_node(close)
            time.sleep(2)
            continue
        time.sleep(1)
    raise AssertionError("Game results did not appear after completion and any test ad dismissal")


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
    observed = wait_for_game_result()
    reveal("Siguiente desafío", scroll=True)
    if not observed:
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
        tap("Opción 1", scroll=True)
        tap("Continuar", scroll=True, exact=True)
        for _ in range(3):
            adb("shell", "input", "swipe", "240", "300", "240", "820", "250")
        wait_for("Pregunta 2 / 10")
        tap("Guardar y volver", exact=True)
        resume_saved_round("Pregunta 2 / 10")
        print("Opened an offline daily game, answered a question and resumed at question 2.", flush=True)
        finish_quiz(10, start_index=1)
        observed = wait_for_game_result()
        tap("Siguiente desafío", scroll=True)
        wait_for("Desafío extra 1")
        wait_for("Pregunta 1 / 25")
        print("Completed an offline date-based challenge; the next round was a new extra challenge.")
        verify_notification(catalogue)
        if not observed:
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
