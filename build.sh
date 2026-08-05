#!/usr/bin/env bash
# Build an unsigned, zipaligned APK with the raw Android build tools (no Gradle).
#
# usage: ./build.sh <app-dir> <package> <label> <versionCode> <versionName>
set -euo pipefail

APP="$1"; PKG="$2"; LABEL="$3"; VCODE="$4"; VNAME="$5"

ROOT="$(cd "$(dirname "$0")" && pwd)"
SDK=/opt/homebrew/share/android-commandlinetools
BT="$SDK/build-tools/34.0.0"
ANDROID_JAR="$SDK/platforms/android-34/android.jar"

SRC="$ROOT/apps/$APP/src"
WORK="$ROOT/out/work/$APP-$VNAME"
OUT="$ROOT/out/$APP-$VNAME-unsigned.apk"

rm -rf "$WORK"
mkdir -p "$WORK/classes" "$WORK/dex" "$ROOT/out"

# 1. manifest
cat > "$WORK/AndroidManifest.xml" <<EOF
<?xml version="1.0" encoding="utf-8"?>
<manifest xmlns:android="http://schemas.android.com/apk/res/android"
    package="$PKG"
    android:versionCode="$VCODE"
    android:versionName="$VNAME">

    <uses-sdk android:minSdkVersion="24" android:targetSdkVersion="34" />

    <application android:label="$LABEL" android:hasCode="true">
        <activity android:name=".MainActivity" android:exported="true">
            <intent-filter>
                <action android:name="android.intent.action.MAIN" />
                <category android:name="android.intent.category.LAUNCHER" />
            </intent-filter>
        </activity>
    </application>
</manifest>
EOF

# 2. link resources (manifest only -> resources.arsc-less base apk)
"$BT/aapt2" link \
    -I "$ANDROID_JAR" \
    --manifest "$WORK/AndroidManifest.xml" \
    --min-sdk-version 24 --target-sdk-version 34 \
    -o "$WORK/base.apk"

# 3. compile java
find "$SRC" -name '*.java' > "$WORK/sources.txt"
javac -source 8 -target 8 -nowarn \
    -bootclasspath "$ANDROID_JAR" \
    -classpath "$ANDROID_JAR" \
    -d "$WORK/classes" \
    @"$WORK/sources.txt" 2>&1 | grep -v 'bootstrap class path' || true

# 4. dex
find "$WORK/classes" -name '*.class' > "$WORK/classes.txt"
"$BT/d8" --lib "$ANDROID_JAR" --min-api 24 --output "$WORK/dex" @"$WORK/classes.txt"

# 5. package dex into the apk
cp "$WORK/base.apk" "$WORK/unaligned.apk"
(cd "$WORK/dex" && zip -q -X "$WORK/unaligned.apk" classes.dex)

# 6. align
rm -f "$OUT"
"$BT/zipalign" -p -f 4 "$WORK/unaligned.apk" "$OUT"

echo "built: $OUT"
