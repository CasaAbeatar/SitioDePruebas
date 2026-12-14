#!/bin/bash
# corre el paquete en el emulador, dos veces (la segunda comprueba que se puede repetir)
cd "$(dirname "$0")"
O=../resultados-paquete; mkdir -p $O
export ADB=$(command -v adb) SALIDA="$PWD/$O/salida1.txt" CAPTURA="$PWD/$O/pantalla1.png"
adb install vieja-firma-distinta.apk > $O/instala-vieja.txt 2>&1
bash "./instalar paquete telefono.sh" > /dev/null 2>&1
export SALIDA="$PWD/$O/salida2.txt" CAPTURA="$PWD/$O/pantalla2.png"
bash "./instalar paquete telefono.sh" > /dev/null 2>&1
# prueba de huella alterada: debe negarse a instalar
cp SINPES.apk /tmp/SINPES.bak; echo x >> SINPES.apk
export SALIDA="$PWD/$O/salida-alterada.txt"; export SIN_SMS=1
adb uninstall com.labomba.sinpes >/dev/null 2>&1
bash "./instalar paquete telefono.sh" > /dev/null 2>&1
adb shell pm list packages | grep -c com.labomba.sinpes > $O/sinpes-tras-alterada.txt
cp /tmp/SINPES.bak SINPES.apk
exit 0
