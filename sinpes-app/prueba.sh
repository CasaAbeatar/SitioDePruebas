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
adb shell svc wifi disable; adb shell svc data disable
adb shell am start -n com.labomba.sinpes/.MainActivity; sleep 12
adb exec-out screencap -p > $O/pantalla-sin-red.png
exit 0
