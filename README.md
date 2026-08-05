# APK signing key rotation test

Two minimal Android apps used to exercise APK Signature Scheme v3 key rotation on a
real device (Samsung SM-A145F, Android 15 / API 35).

Built without Gradle — raw `aapt2` + `javac` + `d8` + `zipalign` + `apksigner`
from `/opt/homebrew/share/android-commandlinetools` (build-tools 34.0.0,
platform android-34).

## Layout

    apps/<app>/src/...     Java sources (single Activity, no resources)
    build.sh               <app-dir> <package> <label> <versionCode> <versionName> -> out/<app>-<ver>-unsigned.apk
    shot.sh                <component> <out.png> — wake/unlock device, launch, screenshot
                           (reads $ANDROID_SERIAL and $DEVICE_PIN)
    keys/shared.jks        alias "shared", storepass/keypass: android
    keys/new.jks           alias "newkey", storepass/keypass: android
    keys/helloworld.lineage  SigningCertificateLineage: shared -> newkey
    out/                   built + signed APKs

## Keys

| Keystore     | Alias    | Cert SHA-256 (prefix) | Device sig hash |
|--------------|----------|-----------------------|-----------------|
| `shared.jks` | `shared` | `4c2b4351…9d6addde`   | `117bdba1`      |
| `new.jks`    | `newkey` | `b1b0a105…826ee8ff`   | `9c20a065`      |

## Commands

Create the lineage:

    apksigner rotate --out keys/helloworld.lineage \
      --old-signer --ks keys/shared.jks --ks-key-alias shared --ks-pass pass:android --key-pass pass:android \
      --new-signer --ks keys/new.jks   --ks-key-alias newkey --ks-pass pass:android --key-pass pass:android

Sign with rotation (old signer covers API 24–32 via v2/v3, new signer covers API 33+ via v3.1):

    apksigner sign \
      --ks keys/shared.jks --ks-key-alias shared --ks-pass pass:android --key-pass pass:android \
      --next-signer --ks keys/new.jks --ks-key-alias newkey --ks-pass pass:android --key-pass pass:android \
      --lineage keys/helloworld.lineage app.apk

## Results

| # | APK                             | Signed with                | Install result |
|---|---------------------------------|----------------------------|----------------|
| 1 | `helloworld-1.0-shared.apk`     | shared                     | Success (fresh install) |
| 2 | `goodbyeworld-1.0-shared.apk`   | shared                     | Success (fresh install) |
| 3 | `helloworld-2.0-rotated.apk`    | shared + newkey + lineage  | Success — upgrade accepted, device recorded `past signatures: [117bdba1, 9c20a065]` |
| 4 | `helloworld-3.0-newonly.apk`    | newkey only, no lineage    | Success — current signer already newkey, so it matches exactly |
| 5 | `goodbyeworld-2.0-newonly.apk`  | newkey only, no lineage    | **Failed** — `INSTALL_FAILED_UPDATE_INCOMPATIBLE: Existing package com.example.goodbyeworld signatures do not match newer version` |

### Notes

- Because `minSdkVersion=24`, `apksigner` skips v1 (JAR) signing entirely; v2 + v3 are used.
- build-tools 34 defaults `--rotation-min-sdk-version` to 33, so the rotated signer is
  carried in a **v3.1** block and the old signer stays in v2/v3 for API 24–32. Pass
  `--rotation-min-sdk-version 28` if the rotation should apply from Android P onward instead.
- Step 4 dropped the lineage from the APK, and the device's `past signatures` list went back
  to `[]`. The rotation history only lives on-device as long as shipped APKs keep carrying the
  lineage — after this the old `shared` key is no longer recognised for this package. Keep
  `--lineage` on every subsequent release.
- Step 5 is the control case: rotation is per-package proof-of-rotation, not a global trust
  relationship between two keys. Signing goodbyeworld with `newkey` proves nothing to a device
  that only ever saw `shared` for that package.
