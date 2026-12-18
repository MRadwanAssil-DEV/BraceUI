#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ANDROID_HOME_DIR="/home/mradwan_assil/Android"
export JAVA_HOME="$ANDROID_HOME_DIR/jdk17"
export ANDROID_HOME="$ANDROID_HOME_DIR/Sdk"
ADB="$ANDROID_HOME/platform-tools/adb"
GRADLE="$ANDROID_HOME_DIR/gradle/gradle-8.7/bin/gradle"

echo "[1/3] Compiling D + BraceUI -> arm64-v8a libmain.so..."
mkdir -p "$ROOT_DIR/android/app/src/main/jniLibs/arm64-v8a"
cp -f "$ANDROID_HOME_DIR/sdl3-prefix/libSDL3.so" "$ROOT_DIR/android/app/src/main/jniLibs/arm64-v8a/libSDL3.so"

ldc2 \
  -conf="$ANDROID_HOME_DIR/ldc2-android.conf" \
  -mtriple=aarch64-none-linux-android24 \
  --shared -O2 \
  -d-version=SDL_3_4 \
  -d-version=BindSDL_Static \
  -I"$ROOT_DIR/source" \
  -I"$ROOT_DIR/source/BraceUI_v2" \
  -I"$HOME/.dub/packages/bindbc-sdl/2.4.4/bindbc-sdl/source" \
  -I"$HOME/.dub/packages/bindbc-common/1.0.5/bindbc-common/source" \
  -I"$HOME/.dub/packages/bindbc-loader/1.1.5/bindbc-loader/source" \
  $(find "$ROOT_DIR/source" "$HOME/.dub/packages/bindbc-sdl/2.4.4/bindbc-sdl/source" "$HOME/.dub/packages/bindbc-common/1.0.5/bindbc-common/source" -name "*.d") \
  -L-lSDL3 \
  -of="$ROOT_DIR/android/app/src/main/jniLibs/arm64-v8a/libmain.so"

echo "[2/3] Packaging Android APK with Gradle..."
(cd "$ROOT_DIR/android" && "$GRADLE" assembleDebug --no-daemon)

APK_PATH="$ROOT_DIR/android/app/build/outputs/apk/debug/app-debug.apk"
echo "APK built: $APK_PATH"

echo "[3/3] Installing & launching on connected Android device..."
"$ADB" install -r "$APK_PATH"
"$ADB" shell input keyevent KEYCODE_WAKEUP || true
"$ADB" shell wm dismiss-keyguard || true
"$ADB" shell am start -n com.braceui.bottomsheet/org.libsdl.app.SDLActivity
