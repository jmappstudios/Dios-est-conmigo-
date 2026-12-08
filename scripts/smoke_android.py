"""Install the CI APK and exercise the reader offline on an Android emulator."""
import re
import subprocess
import sys
import time
import xml.etree.ElementTree as ET

PACKAGE = "com.jmappstudios.dios_contigo.preview.v05"
ACTIVITY = f"{PACKAGE}/com.jmappstudios.dios_contigo.MainActivity"


def adb(*args):
    return subprocess.check_output(["adb", *args], text=True, timeout=45)


def wait_for(label):
    deadline = time.monotonic() + 60
    while time.monotonic() < deadline:
        try:
            adb("shell", "uiautomator", "dump", "/sdcard/dios-smoke.xml")
            tree = ET.fromstring(adb("shell", "cat", "/sdcard/dios-smoke.xml"))
        except (ET.ParseError, subprocess.CalledProcessError):
            time.sleep(1)
            continue
        for node in tree.iter("node"):
            if any(label in node.get(key, "") for key in ("text", "content-desc")):
                return node
        time.sleep(1)
    raise AssertionError(f"Android UI did not show {label!r}")


def tap(label):
    bounds = wait_for(label).attrib["bounds"]
    x1, y1, x2, y2 = map(int, re.findall(r"\d+", bounds))
    adb("shell", "input", "tap", str((x1 + x2) // 2), str((y1 + y2) // 2))


def launch():
    result = adb("shell", "am", "start", "-n", ACTIVITY)
    if "Error" in result or "Exception" in result:
        raise AssertionError(result)


def verify_notification():
    # Return to a known home screen before locating the settings action.
    adb("shell", "am", "force-stop", PACKAGE)
    launch()
    wait_for("Dios Contigo")
    tap("Ajustes y recordatorios")
    wait_for("Las notificaciones necesitan permiso")
    adb("shell", "pm", "grant", PACKAGE, "android.permission.POST_NOTIFICATIONS")
    tap("Probar notificación ahora")
    # Posting crosses the Flutter channel and Android notification service.
    deadline = time.monotonic() + 20
    while time.monotonic() < deadline:
        report = adb("shell", "dumpsys", "notification", "--noredact")
        if f"pkg={PACKAGE}" in report and "Buenos días · Dios Contigo" in report:
            print("Android 35 reported the optional test notification.")
            return
        time.sleep(1)
    print("\n".join(line for line in report.splitlines() if PACKAGE in line))
    raise AssertionError("Android did not post the test notification within 20 seconds")


def main():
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
        tap("Biblia")
        wait_for("Génesis 1")
        wait_for("EN el principio")
        tap("Capítulo siguiente")
        wait_for("Génesis 2")
        adb("shell", "am", "force-stop", PACKAGE)
        launch()
        tap("Biblia")
        wait_for("Génesis 2")
        print("Installed, opened Bible offline, changed chapter and restored it after force-stop.")
        verify_notification()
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
