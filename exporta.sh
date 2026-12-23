#!/bin/bash
# APK para el movil (arm64, firmado con la clave propia) y APK de depuracion x86_64 para el emulador
cd "$(dirname "$0")"; mkdir -p salida
export GODOT_ANDROID_KEYSTORE_RELEASE_PATH=/root/.secrets/punk.jks GODOT_ANDROID_KEYSTORE_RELEASE_USER=punk GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD="$(cat /root/.secrets/punk.pass)"
godot --headless --path . --export-release "Android" salida/punk.apk > salida/exporta.log 2>&1; echo "movil: $?"
godot --headless --path . --export-debug "Emulador" salida/punk-emulador.apk >> salida/exporta.log 2>&1; echo "emulador: $?"
grep -E "ERROR|SCRIPT ERROR|Parse Error|rror:" salida/exporta.log | sort | uniq -c | head; ls -la salida/*.apk
