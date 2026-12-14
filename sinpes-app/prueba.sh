#!/bin/bash
mkdir -p sinpes-app/salida; O=sinpes-app/salida
adb install -r sinpes-app/app/build/outputs/apk/release/app-release.apk > $O/instalar.txt 2>&1
adb shell pm list packages | grep sinpes >> $O/instalar.txt
adb shell cmd package resolve-activity --brief -c android.intent.category.LAUNCHER com.labomba.sinpes >> $O/instalar.txt 2>&1
adb shell am start -n com.labomba.sinpes/.MainActivity > $O/inicio.txt 2>&1
sleep 20
adb exec-out screencap -p > $O/pantalla-1.png
adb shell dumpsys activity activities | grep -E "mResumedActivity|topResumedActivity" > $O/activa.txt
adb logcat -d -s chromium:E AndroidRuntime:E > $O/log.txt
adb shell am force-stop com.labomba.sinpes
adb logcat -c
adb root; sleep 3
UID_APP=$(adb shell dumpsys package com.labomba.sinpes | grep -m1 "userId=" | sed 's/.*userId=//' | tr -d '\r ')
echo "uid $UID_APP" > $O/uid.txt
adb shell iptables -I OUTPUT -m owner --uid-owner $UID_APP -j REJECT
adb shell am start -W -n com.labomba.sinpes/.MainActivity > $O/inicio-sin-red.txt 2>&1
sleep 15
adb exec-out screencap -p > $O/pantalla-sin-red.png
adb shell dumpsys activity activities | grep topResumedActivity > $O/activa-sin-red.txt
adb shell iptables -D OUTPUT -m owner --uid-owner $UID_APP -j REJECT
sleep 45
adb exec-out screencap -p > $O/pantalla-recuperada.png
adb shell dumpsys activity activities | grep topResumedActivity > $O/activa-recuperada.txt
adb logcat -d -s SINPES:D > $O/log-sinpes.txt
exit 0
