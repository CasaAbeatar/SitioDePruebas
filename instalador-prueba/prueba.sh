#!/bin/bash
mkdir -p instalador-prueba/salida/desc; O=instalador-prueba/salida; V=$O/veredicto.txt; : > $V
M="$(adb shell getprop ro.product.model | tr -d '\r')"
export ADB="$(command -v adb)" MODELO_ESPERADO="$M" SALIDA="$PWD/$O/desc" SIN_SMS=1
bash "instalador-prueba/paquete/instalar paquete telefono.sh" > $O/consola.txt 2>&1
export SALIDA="$PWD/$O/desc"
R="$(ls $O/desc/resultado\ control\ total*.txt | head -1)"; cp "$R" $O/resultado.txt
grep -q "Success: Device owner" $O/resultado.txt && echo "OK paso 0: propietario del dispositivo" >> $V || echo "FALLO paso 0 propietario" >> $V
[ "$(grep -c 'incomingsmsgateway .*granted=true' $O/resultado.txt)" -ge 4 ] && echo "OK permisos del reenviador" >> $V || echo "FALLO permisos" >> $V
grep -q "Control total: corrida terminada" $O/consola.txt && echo "OK resumen del paquete" >> $V || echo "FALLO resumen" >> $V
grep -q "App SINPES: instalada" $O/consola.txt && echo "OK paso 2: SINPES instalada encima" >> $V || echo "FALLO paso 2 SINPES" >> $V
grep -q "versionName=1.2" $O/consola.txt && echo "OK SINPES es 1.2" >> $V || echo "FALLO versión" >> $V
# repetir: debe detenerse el paso 0 por el propietario y seguir el resto
bash "instalador-prueba/paquete/instalar paquete telefono.sh" > $O/consola2.txt 2>&1
grep -q "ya tiene propietario" $O/consola2.txt && echo "OK repetir: paso 0 se detiene sin tocar nada" >> $V || echo "FALLO repetir" >> $V
exit 0
