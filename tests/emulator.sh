#!/bin/bash
# Installs the app on an Android emulator, starts a garden and checks for crashes.
set -u
app=io.github.kaylancrockett.gloamgarden; out=build/emulator; mkdir -p $out
# Just after booting, and sometimes just after an install, Android restarts whatever is open,
# and Godot cannot survive that. Wait until the system has been quiet for 20 seconds,
# and for at least $1 times 5 seconds in all.
settle() {
  local quiet=0 a b i
  for i in $(seq 60); do
    a=$(adb logcat -d | grep -cE "Config changes|NavigationModeController"); sleep 5
    b=$(adb logcat -d | grep -cE "Config changes|NavigationModeController")
    if [ "$a" = "$b" ]; then quiet=$((quiet+1)); else quiet=0; fi
    [ $quiet -ge 4 ] && [ $i -ge "$1" ] && break
  done
}
# A slow emulator's own home screen can stop responding, and its pop-up then covers the game
# and takes the touches. Hide such pop-ups. Our own app is checked for this in the log below.
adb shell settings put global hide_error_dialogs 1
adb install -r build/emulator.apk || exit 1
settle 8
adb shell am broadcast -a android.intent.action.CLOSE_SYSTEM_DIALOGS >/dev/null
start() { adb shell monkey -p $app -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1; }
count() { adb logcat -d | grep -c "$1"; }
adb logcat -c; start
for i in $(seq 40); do adb logcat -d | grep -q "GLOAM healthy" && break; sleep 3; done
sleep 3; adb exec-out screencap -p > $out/1_menu.png
size=$(adb shell wm size | grep -oE '[0-9]+x[0-9]+' | tail -1); w=${size%x*}; h=${size#*x}
adb shell input tap $((w/2)) $((h*68/100)); sleep 4; adb exec-out screencap -p > $out/2_garden.png
adb shell input swipe $((w/6)) $((h*88/100)) $((w/2)) $((h*50/100)) 700; sleep 3; adb exec-out screencap -p > $out/3_planted.png
# Coming back from the home screen is no new start, but the game looks for updates again.
looks=$(count "GLOAM found version")
adb shell input keyevent KEYCODE_HOME; sleep 3; start
for i in $(seq 20); do [ "$(count "GLOAM found version")" -gt "$looks" ] && break; sleep 3; done
adb logcat -d > $out/log.txt
grep "GLOAM" $out/log.txt
alive() { adb shell pidof $app >/dev/null; }
alive || { echo "--- why it closed"; grep -nE "godot|gloamgarden|AndroidRuntime|DEBUG  *:|libc  *:|lowmemorykiller|SCRIPT" $out/log.txt | cut -c1-260 | tail -120; }
grep -q "GLOAM healthy" $out/log.txt || { echo "FAIL the app never became healthy"; exit 1; }
alive || { echo "FAIL the app is no longer running"; exit 1; }
if grep -E "SCRIPT ERROR|FATAL EXCEPTION|shader failed to compile|Program linking failed|ANR in $app" $out/log.txt; then echo "FAIL errors in the log"; exit 1; fi
python3 tests/see.py $out || exit 1
[ "$(grep -c "GLOAM started" $out/log.txt)" = 1 ] || { echo "FAIL coming back started the game anew"; exit 1; }
[ "$(grep -c "GLOAM found version" $out/log.txt)" -gt "$looks" ] || { echo "FAIL coming back did not look for updates"; exit 1; }
echo "ok   runs on Android"

# Updating for real: an old copy downloads the published stable version, says so, and one tap starts it.
trap 'adb logcat -d > $out/log_update.txt' EXIT  # From the last start, whether it worked or not.
adb uninstall $app >/dev/null; adb install build/emulator-old.apk || exit 1
settle 4
waitfor() { for i in $(seq 40); do adb logcat -d | grep -q "$1" && return 0; sleep 3; done; echo "FAIL never saw: $1"; adb logcat -d | grep -E " godot |GLOAM" | tail -20; exit 1; }
updated() { waitfor "GLOAM started version [1-9][0-9]* from pack"; waitfor "GLOAM healthy"; adb logcat -d | grep GLOAM; }
adb logcat -c; start; waitfor "GLOAM installed version"
sleep 3; adb exec-out screencap -p > $out/4_ready.png
adb logcat -d > $out/log_old.txt
if grep "SCRIPT ERROR" $out/log_old.txt; then echo "FAIL errors in the old copy"; exit 1; fi
adb logcat -c; adb shell input tap $((w/2)) $((h*55/100))
sleep 1; adb exec-out screencap -p > $out/5_starting.png
updated; sleep 3; adb exec-out screencap -p > $out/6_updated.png
echo "ok   one tap in the menu starts the new version"
adb shell am force-stop $app; adb logcat -c; start; updated
echo "ok   and so does opening the app the next time"
