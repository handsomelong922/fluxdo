#!/usr/bin/env bash
set -euo pipefail
apk=$1
abi=$2
code=$3
sdk="$ANDROID_HOME/build-tools/36.0.0"
cert=fdd77c8149847ac6117d11c7a35fe8641fde7b45009a59a2d4f8d698e133d259
manifest=$("$sdk/aapt" dump badging "$apk")
grep -Fq "package: name='com.github.lingyan000.fluxdo' versionCode='$code'" <<< "$manifest"
if grep -q '^application-debuggable' <<< "$manifest"; then exit 1; fi
"$sdk/zipalign" -c -P 16 4 "$apk"
signers=$("$sdk/apksigner" verify --verbose --print-certs "$apk" | sed -nE 's/^[^[:cntrl:]]*certificate SHA-256 digest: ([0-9a-f]{64})$/\1/p' | sort -u)
test "$signers" = "$cert" || { echo '::error::APK signer differs from the verified historical personal release'; exit 1; }
entries=$(unzip -Z1 "$apk")
for name in libfluxdo_core.so libflutter.so libapp.so; do
  grep -Fxq "lib/$abi/$name" <<< "$entries"
done
if grep '^lib/' <<< "$entries" | cut -d/ -f2 | grep -vx "$abi"; then exit 1; fi
unzip -tq "$apk" >/dev/null
