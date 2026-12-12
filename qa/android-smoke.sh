#!/usr/bin/env bash
# فحص تشغيل التطبيق على المحاكي: التثبيت، الإقلاع بلا انهيار، ظهور الأيقونة
ID="$1"; T="$2"; OUT=qa-out; mkdir -p "$OUT"; FAIL=0
APK=$(ls apk/*.apk | head -1)
echo "APK=$APK"
adb install -r "$APK" || { echo "RESULT install FAIL"; exit 1; }
adb shell pm list packages | grep -q "package:$ID" && echo "RESULT installed PASS" || { echo "RESULT installed FAIL"; exit 1; }
AAPT=$(ls "$ANDROID_HOME"/build-tools/*/aapt2 | sort | tail -1)
"$AAPT" dump badging "$APK" > "$OUT/badging.txt" 2>&1
grep -E "^package:|application-label:|application-icon|sdkVersion|targetSdk" "$OUT/badging.txt" | head -12
grep -q "application-icon-" "$OUT/badging.txt" && echo "RESULT icon-in-apk PASS" || { echo "RESULT icon-in-apk FAIL"; FAIL=1; }
unzip -l "$APK" | grep -E "ic_launcher|mipmap" | head -40 > "$OUT/apk-icon-files.txt"; cat "$OUT/apk-icon-files.txt" | head -20
ICONPATH=$(grep -m1 "application-icon-" "$OUT/badging.txt" | sed "s/.*:'\(.*\)'/\1/")
echo "ICONPATH=$ICONPATH"
"$AAPT" dump xmltree --file "$ICONPATH" "$APK" > "$OUT/adaptive-xml.txt" 2>&1 || true
head -20 "$OUT/adaptive-xml.txt"
grep -qi "monochrome" "$OUT/adaptive-xml.txt" && echo "RESULT monochrome-layer PASS" || echo "RESULT monochrome-layer FAIL"
adb logcat -c
adb shell monkey -p "$ID" -c android.intent.category.LAUNCHER 1
sleep 25
adb exec-out screencap -p > "$OUT/$T-app.png"
adb shell pidof "$ID" > "$OUT/pid.txt" && echo "RESULT running PASS" || { echo "RESULT running FAIL"; FAIL=1; }
adb logcat -d > "$OUT/logcat.txt"
if grep -E "FATAL EXCEPTION" "$OUT/logcat.txt" | grep -q .; then echo "RESULT no-crash FAIL"; FAIL=1; else echo "RESULT no-crash PASS"; fi
adb shell am start -a android.settings.APPLICATION_DETAILS_SETTINGS -d "package:$ID" >/dev/null
sleep 6
adb exec-out screencap -p > "$OUT/$T-icon-settings.png"
adb shell input keyevent KEYCODE_HOME; sleep 3
adb exec-out screencap -p > "$OUT/$T-home.png"
b64(){ f="$1"; command -v convert >/dev/null && convert "$f" -resize 300x -quality 70 /tmp/x.jpg && { echo "IMG-BEGIN $(basename $f)"; base64 -w0 /tmp/x.jpg; echo; echo "IMG-END"; } || echo "no convert"; }
for f in "$OUT/$T-icon-settings.png" "$OUT/$T-home.png" "$OUT/$T-app.png"; do b64 "$f"; done
exit $FAIL
