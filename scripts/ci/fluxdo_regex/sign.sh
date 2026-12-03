#!/usr/bin/env bash
set -euo pipefail
umask 077
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
export KEY_DIR="$tmp"
# Reuse the material that signed the earlier personal APK when available.
# Otherwise use the existing upstream-style fields, never create a new key.
if [[ -n ${PERSONAL_KS:-} && -n ${KEY_ALIAS:-} && -n ${KEY_PASSWORD:-} && -n ${STORE_PASSWORD:-} ]]; then
  export INPUT_KS="$PERSONAL_KS"
elif [[ -n ${ANDROID_KS:-} && -n ${ANDROID_PROPERTIES:-} ]]; then
  export INPUT_KS="$ANDROID_KS"
  cat > "$tmp/ReadProps.java" <<'JAVA'
import java.io.*;
import java.util.*;
final class ReadProps {
  public static void main(String[] args) throws Exception {
    Properties p = new Properties();
    p.load(new StringReader(System.getenv("ANDROID_PROPERTIES")));
    for (String field : new String[]{"keyAlias", "keyPassword", "storePassword"}) {
      String item = p.getProperty(field);
      if (item == null || item.trim().isEmpty()) throw new IllegalArgumentException("Signing property missing");
      System.out.print(item.trim() + "\u0000");
    }
  }
}
JAVA
  java "$tmp/ReadProps.java" > "$tmp/credentials"
  mapfile -d '' -t props < "$tmp/credentials"
  test "${#props[@]}" = 3
  export KEY_ALIAS="${props[0]}" KEY_PASSWORD="${props[1]}" STORE_PASSWORD="${props[2]}"
  for value in "$KEY_ALIAS" "$KEY_PASSWORD" "$STORE_PASSWORD"; do
    [[ "$value" != *$'\n'* && "$value" != *$'\r'* ]] || exit 1
    printf '::add-mask::%s\n' "$value"
  done
else
  echo '::error::Signing secrets missing: configure the existing personal set (KEYSTORE_BASE64, KEY_ALIAS, KEY_PASSWORD, STORE_PASSWORD), or the existing Android keystore and key properties.'
  exit 1
fi
python3 - <<'PY'
import base64, os, pathlib
pathlib.Path(os.environ['KEY_DIR'], 'signing.jks').write_bytes(
    base64.b64decode(''.join(os.environ['INPUT_KS'].split()), validate=True))
PY
unset INPUT_KS PERSONAL_KS ANDROID_KS ANDROID_PROPERTIES
cert=fdd77c8149847ac6117d11c7a35fe8641fde7b45009a59a2d4f8d698e133d259
keytool -exportcert -keystore "$tmp/signing.jks" -alias "$KEY_ALIAS" \
  -storepass:env STORE_PASSWORD -file "$tmp/cert.der" >/dev/null 2>&1 ||
  { echo '::error::Signing keystore, alias or store password could not be used'; exit 1; }
test "$(sha256sum "$tmp/cert.der" | cut -d' ' -f1)" = "$cert" ||
  { echo '::error::The signing secret does not match the historical personal APK'; exit 1; }
bt="$ANDROID_HOME/build-tools/37.0.0"
for abi in arm64-v8a x86_64; do
  "$bt/zipalign" -P 16 -f 4 "unsigned/$abi.apk" "$tmp/$abi.apk"
  "$bt/apksigner" sign --ks "$tmp/signing.jks" --ks-key-alias "$KEY_ALIAS" \
    --ks-pass env:STORE_PASSWORD --key-pass env:KEY_PASSWORD --v4-signing-enabled false \
    --out "signed/fluxdo-regex-$abi.apk" "$tmp/$abi.apk" >/dev/null 2>&1 ||
    { echo '::error::Existing signing material could not sign the APK'; exit 1; }
  bash scripts/ci/fluxdo_regex/verify.sh "signed/fluxdo-regex-$abi.apk" "$abi" "$VERSION_CODE"
done
