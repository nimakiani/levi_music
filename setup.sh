#!/usr/bin/env bash
# Run once from the folder that contains pubspec.yaml:  bash setup.sh
set -euo pipefail
flutter create --org dev.levi --project-name levi --platforms android .
KDIR=android/app/src/main/kotlin/dev/levi/levi
mkdir -p "$KDIR"
cp android_overlay/kotlin/MainActivity.kt "$KDIR/MainActivity.kt"
cp android_overlay/AndroidManifest.xml android/app/src/main/AndroidManifest.xml
# audio_service needs minSdk 21+; MediaStore.loadThumbnail/foreground types are handled for 24+.
for f in android/app/build.gradle android/app/build.gradle.kts; do
  [ -f "$f" ] && sed -i -E 's/minSdk(Version)?( =)? ?flutter\.minSdkVersion/minSdk\1\2 24/' "$f" || true
done
flutter pub get
flutter analyze
echo "Done. Run: flutter run   (use a real device or an emulator with some audio files in /sdcard/Music)"
