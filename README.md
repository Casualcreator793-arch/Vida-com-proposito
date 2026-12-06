# Vida com Propósito

## Executar
1. Instale o Flutter (3.22+) e crie a base Android: `flutter create --org com.vida --project-name vida_com_proposito .` (dentro desta pasta; não sobrescreve `lib/` nem `pubspec.yaml`... se perguntar, mantenha os seus).
2. `flutter pub get`
3. `flutter run`

## Configuração Android (obrigatória para notificações)
`android/app/build.gradle(.kts)`:
- `compileOptions { coreLibraryDesugaringEnabled = true }` (Groovy: `coreLibraryDesugaringEnabled true`)
- `dependencies { coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.0.4") }`
- `minSdk = 21` ou superior

`android/app/src/main/AndroidManifest.xml` (antes de `<application>`):
```xml
<uses-permission android:name="android.permission.POST_NOTIFICATIONS"/>
<uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED"/>
```
Dentro de `<application>`:
```xml
<receiver android:exported="false" android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationReceiver"/>
<receiver android:exported="false" android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationBootReceiver">
  <intent-filter>
    <action android:name="android.intent.action.BOOT_COMPLETED"/>
    <action android:name="android.intent.action.MY_PACKAGE_REPLACED"/>
  </intent-filter>
</receiver>
```

## Gerar APK
`flutter build apk --release` → `build/app/outputs/flutter-apk/app-release.apk`
