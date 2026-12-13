#!/usr/bin/env bash
# Compila Mis sobres como APK (WebView) con las herramientas de Android de apt:
#   apt-get install -y aapt apksigner zipalign dalvik-exchange android-sdk-platform-23
# Uso: KEYSTORE_PASS=... ./android/build.sh   -> dist/mis-sobres.apk
set -euo pipefail
cd "$(dirname "$0")"
SDK=/usr/lib/android-sdk/platforms/android-23/android.jar
[ -f "$SDK" ] || SDK=$(ls /usr/lib/android-sdk/platforms/*/android.jar | head -1)
OUT=build; rm -rf "$OUT"; mkdir -p "$OUT"/{gen,classes,assets} ../dist
cp ../index.html "$OUT/assets/index.html"
aapt package -f -m -J "$OUT/gen" -M AndroidManifest.xml -S res -I "$SDK" -A "$OUT/assets" -F "$OUT/app.unsigned.apk"
javac -nowarn -source 8 -target 8 -bootclasspath "$SDK" -classpath "$SDK" -d "$OUT/classes" \
  $(find src "$OUT/gen" -name '*.java') 2>&1 | grep -v 'bootstrap\|obsolete\|warning' || true
dalvik-exchange --dex --output="$OUT/classes.dex" "$OUT/classes"
(cd "$OUT" && aapt add app.unsigned.apk classes.dex >/dev/null)
zipalign -f 4 "$OUT/app.unsigned.apk" "$OUT/app.aligned.apk"
KS=${KEYSTORE:-mis-sobres.keystore}
if [ ! -f "$KS" ]; then
  keytool -genkeypair -keystore "$KS" -alias sobres -keyalg RSA -keysize 2048 -validity 10000 \
    -storepass "${KEYSTORE_PASS:?}" -keypass "$KEYSTORE_PASS" -dname "CN=Mis sobres" >/dev/null 2>&1
fi
apksigner sign --ks "$KS" --ks-key-alias sobres --ks-pass "pass:${KEYSTORE_PASS:?}" \
  --min-sdk-version 21 --out ../dist/mis-sobres.apk "$OUT/app.aligned.apk"
apksigner verify --min-sdk-version 21 ../dist/mis-sobres.apk && echo "OK -> dist/mis-sobres.apk"
