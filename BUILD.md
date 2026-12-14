# Build de Emberfall (Android)

Ejecutar desde la raíz del proyecto (`EmberfallGodot`) en PowerShell.
Cerrar el editor de Godot antes: puede reescribir `export_presets.cfg`.
Cada export tarda unos 10–15 minutos (usa el build de Gradle).

## APK de depuración (preset "Android")

```powershell
& "C:\Program Files (x86)\Steam\steamapps\common\Godot Engine\godot.windows.opt.tools.64.exe" --headless --path . --export-debug "Android" build/android/Emberfall.apk
```

Instalar en el dispositivo conectado:

```powershell
& "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe" install -r build/android/Emberfall.apk
```

## AAB de release para Google Play (preset "Android Release")

Usar el script, que pide la contraseña del keystore sin guardarla, exporta y verifica la firma:

```powershell
powershell -ExecutionPolicy Bypass -File tools\build_release.ps1
```

Subiendo versión (Google Play exige un `VersionCode` mayor que el anterior):

```powershell
powershell -ExecutionPolicy Bypass -File tools\build_release.ps1 -VersionCode 2 -VersionName "1.0.1"
```

Salida: `build/android/Emberfall.aab` (log en `build/android/release_export.log`).

## Requisitos

- Plantilla de build Android en `android/build` (git-ignored). Si falta: en el editor,
  *Project > Install Android Build Template*.
- Keystore de release en `%USERPROFILE%\.emberfall\emberfall-release.keystore`
  (se crea con `tools\create_release_keystore.ps1`).
- Java: Temurin JDK 21.
