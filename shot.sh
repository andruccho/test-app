#!/usr/bin/env bash
# Wake + unlock the device, launch an activity, and pull a screenshot.
#
# usage: ANDROID_SERIAL=<serial> DEVICE_PIN=<pin> ./shot.sh <component> <out.png>
set -euo pipefail
COMPONENT="$1"; OUT="$2"

if adb shell dumpsys window | grep -q "mDreamingLockscreen=true"; then
    : "${DEVICE_PIN:?set DEVICE_PIN to unlock the device}"
    adb shell input keyevent KEYCODE_WAKEUP; sleep 1
    adb shell input swipe 540 1800 540 700 200; sleep 1
    adb shell input text "$DEVICE_PIN"; sleep 1
    adb shell input keyevent KEYCODE_ENTER; sleep 2
fi

adb shell am start -n "$COMPONENT" >/dev/null 2>&1
sleep 2
adb shell screencap -p /sdcard/_shot.png
adb pull /sdcard/_shot.png "$OUT" >/dev/null
sips -Z 500 "$OUT" >/dev/null 2>&1
echo "shot: $OUT"
