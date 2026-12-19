#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ANDROID_HOME_DIR="/home/mradwan_assil/Android"
export JAVA_HOME="$ANDROID_HOME_DIR/jdk17"
export ANDROID_HOME="$ANDROID_HOME_DIR/Sdk"
export LD_LIBRARY_PATH="$ANDROID_HOME/ndk/26.3.11579264/toolchains/llvm/prebuilt/linux-x86_64/lib:${LD_LIBRARY_PATH:-}"

ADB="$ANDROID_HOME/platform-tools/adb"
GRADLE="$ANDROID_HOME_DIR/gradle/gradle-8.7/bin/gradle"
LDC="$ANDROID_HOME_DIR/ldc-1.37-host/bin/ldc2"
LDC_CONF="$ANDROID_HOME_DIR/ldc2-1.37-android.conf"
TLS_LDS="$ANDROID_HOME_DIR/android_tls_adj.lds"

echo "[1/3] Compiling D + BraceUI -> API 21+ arm64-v8a & armeabi-v7a libmain.so..."
mkdir -p "$ROOT_DIR/android/app/src/main/jniLibs/arm64-v8a" "$ROOT_DIR/android/app/src/main/jniLibs/armeabi-v7a"
cp -f "$ANDROID_HOME_DIR/sdl3-prefix/arm64-v8a/libSDL3.so" "$ROOT_DIR/android/app/src/main/jniLibs/arm64-v8a/libSDL3.so"
cp -f "$ANDROID_HOME_DIR/sdl3-prefix/armeabi-v7a/libSDL3.so" "$ROOT_DIR/android/app/src/main/jniLibs/armeabi-v7a/libSDL3.so"

D_SRCS=$(find "$ROOT_DIR/source" "$HOME/.dub/packages/bindbc-sdl/2.4.4/bindbc-sdl/source" "$HOME/.dub/packages/bindbc-common/1.0.5/bindbc-common/source" -name "*.d")
INC_FLAGS="-I$ROOT_DIR/source -I$ROOT_DIR/source/BraceUI_v2 -I$HOME/.dub/packages/bindbc-sdl/2.4.4/bindbc-sdl/source -I$HOME/.dub/packages/bindbc-common/1.0.5/bindbc-common/source -I$HOME/.dub/packages/bindbc-loader/1.1.5/bindbc-loader/source"

"$LDC" -conf="$LDC_CONF" -mtriple=aarch64-none-linux-android21 --shared -O2 -fvisibility=hidden \
  -d-version=SDL_3_4 -d-version=BindSDL_Static \
  $INC_FLAGS $D_SRCS \
  -L-lSDL3 -L-Wl,-z,norelro -L-Wl,"$TLS_LDS" \
  -of="$ROOT_DIR/android/app/src/main/jniLibs/arm64-v8a/libmain.so"

"$LDC" -conf="$LDC_CONF" -mtriple=armv7a-none-linux-androideabi21 --shared -O2 -fvisibility=hidden \
  -d-version=SDL_3_4 -d-version=BindSDL_Static \
  $INC_FLAGS $D_SRCS \
  -L-lSDL3 -L-Wl,-z,norelro -L-Wl,"$TLS_LDS" \
  -of="$ROOT_DIR/android/app/src/main/jniLibs/armeabi-v7a/libmain.so"

rm -f "$ROOT_DIR/android/app/src/main/jniLibs/arm64-v8a/libmain.o" "$ROOT_DIR/android/app/src/main/jniLibs/armeabi-v7a/libmain.o"

echo "[2/3] Packaging universal Android APK with Gradle..."
(cd "$ROOT_DIR/android" && "$GRADLE" assembleDebug --no-daemon)

APK_PATH="$ROOT_DIR/android/app/build/outputs/apk/debug/app-debug.apk"
echo "APK built: $APK_PATH"

if "$ADB" get-state >/dev/null 2>&1; then
  echo "[3/3] Installing & launching on connected Android device..."
  "$ADB" install -r "$APK_PATH"
  "$ADB" shell input keyevent KEYCODE_WAKEUP || true
  "$ADB" shell wm dismiss-keyguard || true
  "$ADB" shell am start -n com.braceui.bottomsheet/org.libsdl.app.SDLActivity
else
  echo "[3/3] No USB device currently attached. Connect a phone and run: $ADB install -r $APK_PATH"
fi
