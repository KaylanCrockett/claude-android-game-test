#!/bin/bash
# Installs the app on an Android emulator, starts a garden and checks for crashes.
set -u
app=io.github.kaylancrockett.gloamgarden; out=build/emulator; mkdir -p $out
adb install -r build/emulator.apk || exit 1
adb logcat -c
adb shell monkey -p $app -c android.intent.category.LAUNCHER 1
for i in $(seq 40); do adb logcat -d | grep -q "GLOAM healthy" && break; sleep 3; done
sleep 3; adb exec-out screencap -p > $out/1_menu.png
size=$(adb shell wm size | grep -oE '[0-9]+x[0-9]+' | tail -1); w=${size%x*}; h=${size#*x}
adb shell input tap $((w/2)) $((h*68/100)); sleep 4; adb exec-out screencap -p > $out/2_garden.png
adb shell input swipe $((w/6)) $((h*88/100)) $((w/2)) $((h*50/100)) 700; sleep 3; adb exec-out screencap -p > $out/3_planted.png
adb logcat -d > $out/log.txt
grep "GLOAM" $out/log.txt
alive() { adb shell pidof $app >/dev/null; }
alive || { echo "--- why it closed"; grep -nE "godot|gloamgarden|AndroidRuntime|DEBUG  *:|libc  *:|lowmemorykiller|SCRIPT" $out/log.txt | cut -c1-260 | tail -120; }
grep -q "GLOAM healthy" $out/log.txt || { echo "FAIL the app never became healthy"; exit 1; }
alive || { echo "FAIL the app is no longer running"; exit 1; }
if grep -E "SCRIPT ERROR|FATAL EXCEPTION" $out/log.txt; then echo "FAIL errors in the log"; exit 1; fi
echo "ok   runs on Android"
