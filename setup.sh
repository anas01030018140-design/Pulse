#!/usr/bin/env bash
# Pulse — setup & run helper (Linux)
#   ./setup.sh        -> prepare project (android files + packages)
#   ./setup.sh run    -> run on connected phone / emulator
#   ./setup.sh apk    -> build release APK
set -e
cd "$(dirname "$0")"

if ! command -v flutter >/dev/null 2>&1; then
  echo "[!] Flutter not found in PATH."
  exit 1
fi

if [ ! -d android ]; then
  echo "[*] Generating Android platform files..."
  flutter create --org com.anas --project-name pulse_music --platforms android . >/dev/null
fi

echo "[*] Applying Android overrides (manifest, MainActivity, themes)..."
MAIN_KT=$(find android/app/src/main -name 'MainActivity.kt' | head -n1)
if [ -z "$MAIN_KT" ]; then
  echo "[!] MainActivity.kt not found (was the project created with Java?)"; exit 1
fi
PKG=$(grep -m1 '^package ' "$MAIN_KT" | awk '{print $2}')
sed "s/^package PACKAGE_NAME/package $PKG/" android_overrides/MainActivity.kt > "$MAIN_KT"
sed "s/^package PACKAGE_NAME/package $PKG/" android_overrides/PulseWidget.kt > "$(dirname "$MAIN_KT")/PulseWidget.kt"
cp android_overrides/AndroidManifest.xml android/app/src/main/AndroidManifest.xml
for d in values values-night; do
  mkdir -p "android/app/src/main/res/$d"
  cp android_overrides/styles.xml "android/app/src/main/res/$d/styles.xml"
done

# Launcher icons
cp -r android_overrides/res/. android/app/src/main/res/

echo "[*] Fetching packages..."
flutter pub get

case "$1" in
  run) flutter run ;;
  apk)
    flutter build apk --release
    echo "[+] APK: build/app/outputs/flutter-apk/app-release.apk"
    ;;
  *) echo "[+] Ready. Next: ./setup.sh run   or   ./setup.sh apk" ;;
esac
