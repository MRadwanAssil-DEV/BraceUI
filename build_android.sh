#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ANDROID_HOME_DIR="${ANDROID_HOME_DIR:-$HOME/Android}"

export JAVA_HOME="$ANDROID_HOME_DIR/jdk17"
export ANDROID_HOME="$ANDROID_HOME_DIR/Sdk"
export ANDROID_SDK_ROOT="$ANDROID_HOME"
export LD_LIBRARY_PATH="$ANDROID_HOME/ndk/26.3.11579264/toolchains/llvm/prebuilt/linux-x86_64/lib:${LD_LIBRARY_PATH:-}"

ADB="$ANDROID_HOME/platform-tools/adb"
GRADLE="$ANDROID_HOME_DIR/gradle/gradle-8.7/bin/gradle"
LDC="$ANDROID_HOME_DIR/ldc-1.37-host/bin/ldc2"
LDC_CONF="$ANDROID_HOME_DIR/ldc2-1.37-android.conf"
TLS_LDS="$ANDROID_HOME_DIR/android_tls_adj.lds"

DUB_PKGS="${DUB_HOME:-$HOME/.dub}/packages"
BIND_SDL_SRC="$DUB_PKGS/bindbc-sdl/2.4.4/bindbc-sdl/source"
BIND_COMMON_SRC="$DUB_PKGS/bindbc-common/1.0.5/bindbc-common/source"
BIND_LOADER_SRC="$DUB_PKGS/bindbc-loader/1.1.5/bindbc-loader/source"

APP_ID="${APP_ID:-com.example.app}"
APP_NAME="${APP_NAME:-BraceUI}"
ACTIVITY_CLASS="${ACTIVITY_CLASS:-org.libsdl.app.SDLActivity}"
AGP_VERSION="${AGP_VERSION:-8.5.2}"
COMPILE_SDK="${COMPILE_SDK:-34}"
MIN_SDK="${MIN_SDK:-21}"
TARGET_SDK="${TARGET_SDK:-34}"
FORCE_REGEN="${FORCE_REGEN:-0}"
SDL3_JAVA_SRC="${SDL3_JAVA_SRC:-}"

ABIS=(
  "arm64-v8a:aarch64-none-linux-android21"
  "armeabi-v7a:armv7a-none-linux-androideabi21"
)

write_file() {
  local target="$1"
  if [ -e "$target" ] && [ "$FORCE_REGEN" != "1" ]; then
    return 0
  fi
  mkdir -p "$(dirname "$target")"
  cat > "$target"
}

find_sdl3_java_src() {
  if [ -n "$SDL3_JAVA_SRC" ] && [ -d "$SDL3_JAVA_SRC" ]; then
    echo "$SDL3_JAVA_SRC"
    return 0
  fi

  local candidates=(
    "$ANDROID_HOME_DIR/SDL3/android-project/app/src/main/java/org/libsdl/app"
    "$ANDROID_HOME_DIR/sdl3-src/android-project/app/src/main/java/org/libsdl/app"
    "$ANDROID_HOME_DIR/SDL3-src/android-project/app/src/main/java/org/libsdl/app"
    "$ROOT_DIR/third_party/SDL3/android-project/app/src/main/java/org/libsdl/app"
    "$ROOT_DIR/SDL3/android-project/app/src/main/java/org/libsdl/app"
  )

  for cand in "${candidates[@]}"; do
    if [ -f "$cand/SDLActivity.java" ]; then
      echo "$cand"
      return 0
    fi
  done

  local found
  found="$(find "$ANDROID_HOME_DIR" "$ROOT_DIR" -maxdepth 8 -path "*/org/libsdl/app/SDLActivity.java" 2>/dev/null | head -n 1 || true)"
  if [ -n "$found" ]; then
    dirname "$found"
    return 0
  fi

  return 1
}

copy_sdl3_java_sources() {
  local dest_dir="$1"
  local src_dir
  src_dir="$(find_sdl3_java_src || true)"

  if [ -z "$src_dir" ]; then
    echo "ERROR: SDL3 Java sources (SDLActivity.java) not found." >&2
    echo "Set SDL3_JAVA_SRC=/path/to/SDL3/android-project/app/src/main/java/org/libsdl/app" >&2
    exit 1
  fi

  mkdir -p "$dest_dir"
  cp -f "$src_dir"/*.java "$dest_dir/"
}

prepare_android_project() {
  local and_dir="$ROOT_DIR/android"
  local app_dir="$and_dir/app"
  local pkg_path="${APP_ID//./\/}"

  write_file "$and_dir/gradle.properties" <<'EOF'
org.gradle.jvmargs=-Xmx2048m -Dfile.encoding=UTF-8
android.useAndroidX=true
android.nonTransitiveRClass=true
EOF

  write_file "$and_dir/settings.gradle" <<EOF
pluginManagement {
    repositories {
        google()
        mavenCentral()
        gradlePluginPortal()
    }
}
dependencyResolutionManagement {
    repositoriesMode.set(RepositoriesMode.PREFER_SETTINGS)
    repositories {
        google()
        mavenCentral()
    }
}
rootProject.name = "${APP_NAME}"
include ':app'
EOF

  write_file "$and_dir/build.gradle" <<EOF
plugins {
    id 'com.android.application' version '${AGP_VERSION}' apply false
}
EOF

  write_file "$app_dir/build.gradle" <<EOF
plugins {
    id 'com.android.application'
}

android {
    namespace '${APP_ID}'
    compileSdk ${COMPILE_SDK}

    defaultConfig {
        applicationId '${APP_ID}'
        minSdk ${MIN_SDK}
        targetSdk ${TARGET_SDK}
        versionCode 1
        versionName '1.0'

        ndk {
            abiFilters 'arm64-v8a', 'armeabi-v7a'
        }
    }

    buildTypes {
        release {
            minifyEnabled false
        }
        debug {
            minifyEnabled false
        }
    }

    sourceSets {
        main {
            java.srcDirs = ['src/main/java']
            jniLibs.srcDirs = ['src/main/jniLibs']
        }
    }

    compileOptions {
        sourceCompatibility JavaVersion.VERSION_17
        targetCompatibility JavaVersion.VERSION_17
    }
}

dependencies {
}
EOF

  write_file "$app_dir/src/main/AndroidManifest.xml" <<EOF
<?xml version="1.0" encoding="utf-8"?>
<manifest xmlns:android="http://schemas.android.com/apk/res/android">

    <uses-feature android:glEsVersion="0x00030000" android:required="false" />

    <application
        android:label="${APP_NAME}"
        android:hasCode="true"
        android:extractNativeLibs="true">

        <activity
            android:name="${ACTIVITY_CLASS}"
            android:exported="true"
            android:configChanges="orientation|keyboardHidden|screenSize|smallestScreenSize|screenLayout|uiMode">
            <intent-filter>
                <action android:name="android.intent.action.MAIN" />
                <category android:name="android.intent.category.LAUNCHER" />
            </intent-filter>
        </activity>
    </application>
</manifest>
EOF

  copy_sdl3_java_sources "$app_dir/src/main/java/org/libsdl/app"

  if [ "$ACTIVITY_CLASS" != "org.libsdl.app.SDLActivity" ]; then
    local act_file="$app_dir/src/main/java/${pkg_path}/MainActivity.java"
    write_file "$act_file" <<EOF
package ${APP_ID};

import org.libsdl.app.SDLActivity;

public class MainActivity extends SDLActivity {
    @Override
    protected String[] getLibraries() {
        return new String[] {
            "SDL3",
            "main"
        };
    }
}
EOF
  fi
}

echo "[0/3] Preparing Android Gradle skeleton + SDL3 Java sources..."
prepare_android_project

echo "[1/3] Compiling D + SDL3 -> API 21+ libmain.so..."
mapfile -t D_SRCS < <(find "$ROOT_DIR/source" "$BIND_SDL_SRC" "$BIND_COMMON_SRC" -name "*.d")

INC_FLAGS=(
  "-I$ROOT_DIR/source"
  "-I$BIND_SDL_SRC"
  "-I$BIND_COMMON_SRC"
  "-I$BIND_LOADER_SRC"
)

for entry in "${ABIS[@]}"; do
  abi="${entry%%:*}"
  triple="${entry##*:}"
  jni_dir="$ROOT_DIR/android/app/src/main/jniLibs/$abi"
  sdl_so="$ANDROID_HOME_DIR/sdl3-prefix/$abi/libSDL3.so"

  mkdir -p "$jni_dir"
  cp -f "$sdl_so" "$jni_dir/libSDL3.so"

  extra_ld=()
  [ -f "$TLS_LDS" ] && extra_ld+=("-L-Wl,$TLS_LDS")

  "$LDC" -conf="$LDC_CONF" -mtriple="$triple" --shared -O2 -fvisibility=hidden \
    -d-version=SDL_3_4 -d-version=BindSDL_Static \
    "${INC_FLAGS[@]}" "${D_SRCS[@]}" \
    "-L-L$jni_dir" -L-lSDL3 -L-Wl,-z,norelro "${extra_ld[@]}" \
    -of="$jni_dir/libmain.so"

  rm -f "$jni_dir/libmain.o"
done

echo "[2/3] Packaging Android APK with Gradle..."
(cd "$ROOT_DIR/android" && "$GRADLE" assembleDebug --no-daemon)

APK_PATH="$ROOT_DIR/android/app/build/outputs/apk/debug/app-debug.apk"
echo "APK built: $APK_PATH"

if [ -x "$ADB" ] && "$ADB" get-state >/dev/null 2>&1; then
  echo "[3/3] Installing & launching..."
  "$ADB" install -r "$APK_PATH"
  "$ADB" shell input keyevent KEYCODE_WAKEUP || true
  "$ADB" shell wm dismiss-keyguard || true
  "$ADB" shell am start -n "$APP_ID/$ACTIVITY_CLASS"
else
  echo "[3/3] No device attached. Run: $ADB install -r $APK_PATH"
fi