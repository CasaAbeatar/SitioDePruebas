#!/bin/bash
# Prueba de SINPES 1.2 como propietario del dispositivo en un emulador sin cuentas (igual que Pollos 2).
mkdir -p sinpes-app/salida-control; O=sinpes-app/salida-control; V=$O/veredicto.txt; : > $V
APK=sinpes-app/app/build/outputs/apk/release/app-release.apk
adb install -r $APK > $O/1-instalar.txt 2>&1
adb install -r sinpes-app/prueba-control/reenviador.apk >> $O/1-instalar.txt 2>&1
adb shell settings get secure user_setup_complete > $O/2-setup.txt
adb shell dumpsys account | grep -c "Account {" > $O/2-cuentas.txt
for t in 1 2 3; do adb shell dpm set-device-owner com.labomba.sinpes/.AdminReceiver > $O/3-propietario.txt 2>&1; grep -q Success $O/3-propietario.txt && break; sleep 10; done
adb shell dpm list-owners > $O/3-lista.txt 2>&1
grep -q "Success" $O/3-propietario.txt && echo "OK quedó como propietario del dispositivo" >> $V || echo "FALLO propietario: $(cat $O/3-propietario.txt | head -2 | tr '\n' ' ')" >> $V
sleep 3
adb logcat -d -s SINPES-POL:D > $O/4-log-politicas.txt
adb shell am broadcast -a com.labomba.sinpes.APLICAR -n com.labomba.sinpes/.ArranqueReceiver > $O/5-broadcast.txt 2>&1
sleep 3
adb logcat -d -s SINPES-POL:D > $O/5-log-politicas.txt
for p in READ_SMS RECEIVE_SMS READ_PHONE_STATE POST_NOTIFICATIONS ACCESS_FINE_LOCATION; do
  adb shell dumpsys package tech.bogomolov.incomingsmsgateway | grep "android.permission.$p: granted=" | head -1 >> $O/6-permisos.txt
done
[ "$(grep -c 'granted=true' $O/6-permisos.txt)" -ge 4 ] && echo "OK permisos concedidos sin tocar el teléfono ($(grep -c 'granted=true' $O/6-permisos.txt) de 5)" >> $V || echo "FALLO permisos: $(cat $O/6-permisos.txt | tr '\n' ' ')" >> $V
adb shell settings get global stay_on_while_plugged_in > $O/7-pantalla.txt
[ "$(cat $O/7-pantalla.txt | tr -d '\r ')" = "7" ] && echo "OK pantalla encendida cargando" >> $V || echo "FALLO pantalla encendida: $(cat $O/7-pantalla.txt)" >> $V
adb shell pm uninstall com.labomba.sinpes > $O/8-desinstalar.txt 2>&1
adb shell pm list packages com.labomba.sinpes > $O/8-sigue.txt
[ -s $O/8-sigue.txt ] && echo "OK no se puede desinstalar" >> $V || echo "FALLO se desinstaló" >> $V
adb shell am force-stop tech.bogomolov.incomingsmsgateway; sleep 1
adb shell pm list packages -d | grep -c reenviador > /dev/null
adb shell dpm list-owners >> $O/9-final.txt 2>&1
adb shell am start -n com.labomba.sinpes/.MainActivity >/dev/null 2>&1; sleep 8
adb exec-out screencap -p > $O/pantalla.png
adb shell dumpsys activity activities | grep topResumedActivity > $O/activa.txt
grep -q "com.labomba.sinpes" $O/activa.txt && echo "OK la app abre normal siendo propietaria" >> $V || echo "FALLO la app no abrió" >> $V
exit 0
