"""Create Flutter's Android runner and apply required HAUS permissions/Gradle config.
Run once: python setup_android.py (requires Flutter CLI). Review the diff afterward.
"""
from pathlib import Path
import subprocess
import sys

root = Path(__file__).resolve().parent
if not (root / 'android/app/src/main/AndroidManifest.xml').exists():
    try:
        subprocess.run(['flutter','create','--platforms=android','--org','id.haus','--project-name','haus','.'], cwd=root, check=True)
    except (OSError, subprocess.CalledProcessError) as exc:
        sys.exit(f'Flutter SDK tidak ditemukan / flutter create gagal: {exc}')

manifest = root / 'android/app/src/main/AndroidManifest.xml'
xml = manifest.read_text()
permissions = '''    <uses-permission android:name="android.permission.INTERNET" />
    <uses-permission android:name="android.permission.CAMERA" />
    <uses-permission android:name="android.permission.RECORD_AUDIO" />
    <uses-permission android:name="android.permission.POST_NOTIFICATIONS" />
    <uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED" />
'''
if 'android.permission.POST_NOTIFICATIONS' not in xml:
    xml = xml.replace('<manifest ', '<manifest ', 1)  # do not modify manifest attrs
    idx=xml.find('>')+1
    xml=xml[:idx]+'\n'+permissions+xml[idx:]
receivers='''        <receiver android:exported="false" android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationReceiver" />
        <receiver android:exported="false" android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationBootReceiver">
            <intent-filter>
                <action android:name="android.intent.action.BOOT_COMPLETED" />
                <action android:name="android.intent.action.MY_PACKAGE_REPLACED" />
                <action android:name="android.intent.action.QUICKBOOT_POWERON" />
            </intent-filter>
        </receiver>
'''
if 'ScheduledNotificationReceiver' not in xml:
    xml=xml.replace('</application>',receivers+'    </application>',1)
manifest.write_text(xml)

gradle = root / 'android/app/build.gradle.kts'
if gradle.exists():
    s=gradle.read_text()
    if 'isCoreLibraryDesugaringEnabled' not in s:
        s=s.replace('compileOptions {','compileOptions {\n        isCoreLibraryDesugaringEnabled = true',1)
    if 'coreLibraryDesugaring(' not in s:
        s+='\ndependencies {\n    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")\n}\n'
    if 'compileSdk = flutter.compileSdkVersion' in s:
        s=s.replace('compileSdk = flutter.compileSdkVersion','compileSdk = 35')
    gradle.write_text(s)
print('Android runner disiapkan. Jalankan flutter pub get, flutter analyze, flutter test lalu flutter run.')
