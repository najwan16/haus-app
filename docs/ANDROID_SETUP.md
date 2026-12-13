# Konfigurasi Android (setelah `flutter create`)

File proyek Android awal dibuat dengan `flutter create --platforms=android --org id.haus .`.

## AndroidManifest.xml

Edit `android/app/src/main/AndroidManifest.xml`. Pada `<manifest>` tambahkan:

```xml
<uses-permission android:name="android.permission.INTERNET" />
<uses-permission android:name="android.permission.CAMERA" />
<uses-permission android:name="android.permission.RECORD_AUDIO" />
<uses-permission android:name="android.permission.POST_NOTIFICATIONS" />
<uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED" />
```

Pada `<application>` tambahkan receiver (jangan ganti activity Flutter):

```xml
<receiver android:exported="false"
    android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationReceiver" />
<receiver android:exported="false"
    android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationBootReceiver">
    <intent-filter>
        <action android:name="android.intent.action.BOOT_COMPLETED"/>
        <action android:name="android.intent.action.MY_PACKAGE_REPLACED"/>
        <action android:name="android.intent.action.QUICKBOOT_POWERON"/>
        <action android:name="com.htc.intent.action.QUICKBOOT_POWERON"/>
    </intent-filter>
</receiver>
```

## Gradle

Untuk `flutter_local_notifications: ^19.5.0` minimal kompatibilitas Gradle/Java/compile SDK perlu dicek terhadap versi plugin dan Flutter aktual. Pada `android/app/build.gradle.kts` set `compileSdk = 35` atau lebih baru yang didukung Flutter dan:

```kotlin
compileOptions {
    isCoreLibraryDesugaringEnabled = true
    sourceCompatibility = JavaVersion.VERSION_17
    targetCompatibility = JavaVersion.VERSION_17
}
kotlinOptions { jvmTarget = JavaVersion.VERSION_17.toString() }
dependencies { coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4") }
```

Gunakan Android Gradle Plugin yang kompatibel dengan flutter_local_notifications 19.x (umumnya AGP 8.6+). Ikuti dokumentasi plugin untuk environment terbaru.

## Izin, notifikasi, dan kamera

- Aktifkan izin notifikasi saat pengaturan jadwal pertama selesai.
- Video memerlukan kamera dan mikrofon; kamera dibuka melalui `image_picker`.
- Penjadwalan menggunakan `inexactAllowWhileIdle`, sehingga pengiriman tidak dijamin tepat sampai detik.
- Uji kasus aplikasi sedang terbuka, background, terminated, dan restart HP.
- Tetapkan nama/icon app di Android sesuai branding HAUS setelah runner dibuat.
