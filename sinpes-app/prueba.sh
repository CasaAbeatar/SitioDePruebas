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
adb shell svc wifi disable; adb shell svc data disable; sleep 5
adb shell am start -W -n com.labomba.sinpes/.MainActivity > $O/inicio-sin-red.txt 2>&1
sleep 15
adb exec-out screencap -p > $O/pantalla-sin-red.png
adb shell dumpsys activity activities | grep -E "topResumedActivity" > $O/activa-sin-red.txt
adb logcat -d | grep -iE "sinpes|AndroidRuntime|FATAL" | head -40 > $O/log-sin-red.txt
# vuelve la red: debe recuperarse solo
adb shell svc wifi enable; adb shell svc data enable; sleep 45
adb shell ping -c 2 -W 3 sinpe.dmalabomba.com > sinpes-app/salida/ping1.txt 2>&1
sleep 30
adb shell ping -c 2 -W 3 sinpe.dmalabomba.com > sinpes-app/salida/ping2.txt 2>&1
adb exec-out screencap -p > sinpes-app/salida/pantalla-recuperada.png
adb shell dumpsys activity activities | grep topResumedActivity > sinpes-app/salida/activa-recuperada.txt
adb logcat -d -s SINPES:D > sinpes-app/salida/log-sinpes.txt
adb logcat -d -s SINPES:D > sinpes-app/salida/log-sinpes.txt
adb shell am force-stop com.labomba.sinpes
adb shell am start -n com.labomba.sinpes/.MainActivity; sleep 20
adb exec-out screencap -p > sinpes-app/salida/pantalla-relanzada.png
exit 0
