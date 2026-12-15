#!/bin/bash
# Prueba del script «pin sinpes.sh» en un emulador, con un PIN FALSO (9999): debe abrir la app, escribirlo, enviarlo y la página debe contestar «PIN incorrecto».
mkdir -p pin-sinpes/salida ~/Downloads; O=pin-sinpes/salida
adb install -r pin-sinpes/SINPES.apk > $O/instalar.txt 2>&1
sleep 5
ADB="$(command -v adb)" PIN=9999 bash "pin-sinpes/pin sinpes.sh" > $O/consola.txt 2>&1
cp ~/Downloads/resultado*.txt $O/ 2>/dev/null; cp ~/Downloads/pantalla*.png $O/ 2>/dev/null
adb shell uiautomator dump /sdcard/u.xml >/dev/null 2>&1; adb shell cat /sdcard/u.xml | tr -d '\r' > $O/pantalla-final.xml
if grep -q "PIN incorrecto" $O/pantalla-final.xml; then echo "OK: la página contestó PIN incorrecto, el script escribió y envió el PIN" > $O/veredicto.txt; else echo "FALLO: no apareció PIN incorrecto" > $O/veredicto.txt; fi
exit 0
