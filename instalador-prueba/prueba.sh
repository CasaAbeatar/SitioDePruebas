#!/bin/bash
mkdir -p instalador-prueba/salida/desc; O=instalador-prueba/salida
ADB="$(command -v adb)" COPIAS="$PWD/instalador-prueba/copias" SALIDA="$PWD/$O/desc" MODELO_ESPERADO="$(adb shell getprop ro.product.model | tr -d '\r')" bash "instalador-prueba/paquete/instalar control total.sh" > $O/consola.txt 2>&1
V=$O/veredicto.txt; : > $V; R="$(ls $O/desc/resultado*.txt | head -1)"; cp "$R" $O/resultado.txt
grep -q "Comprobaciones: un teléfono" $O/resultado.txt && echo "OK comprobaciones previas" >> $V || echo "FALLO comprobaciones" >> $V
grep -q "Success: Device owner" $O/resultado.txt && echo "OK propietario del dispositivo" >> $V || echo "FALLO propietario" >> $V
grep -q "tech.bogomolov.incomingsmsgateway: Success" $O/resultado.txt && echo "OK instaló el reenviador" >> $V || echo "FALLO reenviador" >> $V
[ "$(grep -c 'incomingsmsgateway .*granted=true' $O/resultado.txt)" -ge 4 ] && echo "OK permisos del reenviador" >> $V || echo "FALLO permisos del reenviador" >> $V
grep -q "^FIN" $O/resultado.txt && echo "OK terminó" >> $V || echo "FALLO no terminó" >> $V
# segunda corrida: con propietario ya puesto debe detenerse sin tocar nada
ADB="$(command -v adb)" COPIAS="$PWD/instalador-prueba/copias" SALIDA="$PWD/$O/desc" MODELO_ESPERADO="$(adb shell getprop ro.product.model | tr -d '\r')" bash "instalador-prueba/paquete/instalar control total.sh" > $O/consola2.txt 2>&1
grep -q "ya tiene propietario" $O/consola2.txt && echo "OK segunda corrida se detiene sin tocar nada" >> $V || echo "FALLO segunda corrida" >> $V
exit 0
