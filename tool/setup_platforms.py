"""Patch the folders produced by `flutter create`. Safe to run more than once."""
import pathlib
import re
import subprocess

root = pathlib.Path(__file__).resolve().parent.parent


def edit(path, fn):
    p = root / path
    if p.exists():
        old = p.read_text(encoding="utf-8")
        new = fn(old)
        if new != old:
            p.write_text(new, encoding="utf-8")


PERMISSIONS = ["INTERNET", "POST_NOTIFICATIONS", "RECEIVE_BOOT_COMPLETED",
               "USE_BIOMETRIC", "RECORD_AUDIO"]
RECEIVERS = """
        <receiver android:exported="false" android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationReceiver" />
        <receiver android:exported="false" android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationBootReceiver">
            <intent-filter>
                <action android:name="android.intent.action.BOOT_COMPLETED"/>
                <action android:name="android.intent.action.MY_PACKAGE_REPLACED"/>
            </intent-filter>
        </receiver>
    </application>"""
QUERIES = """<queries>
        <intent><action android:name="android.speech.RecognitionService" /></intent>
        <intent><action android:name="android.intent.action.VIEW" /><data android:scheme="https" /></intent>
    </queries>
    <application android:allowBackup="false\""""


def manifest(s):
    if "ScheduledNotificationReceiver" in s:
        return s
    perms = "".join(
        f'<uses-permission android:name="android.permission.{p}"/>\n    '
        for p in PERMISSIONS)
    s = s.replace('android:label="hala"', 'android:label="هالة"')
    s = s.replace("<application", perms + QUERIES, 1)
    return s.replace("</application>", RECEIVERS)


def gradle_kts(s):
    if "coreLibraryDesugaring" in s:
        return s
    s = s.replace("compileOptions {",
                  "compileOptions {\n        isCoreLibraryDesugaringEnabled = true", 1)
    s = re.sub(r"minSdk = flutter\.minSdkVersion",
               "minSdk = maxOf(23, flutter.minSdkVersion)", s)
    return s + ('\ndependencies {\n    coreLibraryDesugaring('
                '"com.android.tools:desugar_jdk_libs:2.1.4")\n}\n')


edit("android/app/src/main/AndroidManifest.xml", manifest)
edit("android/app/build.gradle.kts", gradle_kts)
# Fingerprint prompts need a FragmentActivity.
for activity in root.glob("android/app/src/main/kotlin/**/MainActivity.kt"):
    edit(activity.relative_to(root),
         lambda s: s.replace("FlutterActivity", "FlutterFragmentActivity"))

PLIST = {
    "NSFaceIDUsageDescription": "لفتح التطبيق ببصمة الوجه",
    "NSMicrophoneUsageDescription": "لتسجيل الأعراض بصوتك",
    "NSSpeechRecognitionUsageDescription": "لتحويل صوتك إلى أعراض مسجلة",
}


def plist(s):
    extra = "".join(f"\t<key>{k}</key>\n\t<string>{v}</string>\n"
                    for k, v in PLIST.items() if k not in s)
    head, sep, tail = s.rpartition("</dict>")
    return head + extra + sep + tail


edit("ios/Runner/Info.plist", plist)

sizes = {"mdpi": 48, "hdpi": 72, "xhdpi": 96, "xxhdpi": 144, "xxxhdpi": 192}
res = root / "android/app/src/main/res"
if res.exists():
    for name, size in sizes.items():
        subprocess.run(["convert", str(root / "assets/brand/logo.png"), "-resize",
                        f"{size}x{size}", str(res / f"mipmap-{name}/ic_launcher.png")],
                       check=False)
