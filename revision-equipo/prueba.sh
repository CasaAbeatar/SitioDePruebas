#!/bin/bash
# Prueba del script «revisar equipo completo.sh» en un emulador: debe leer el equipo, listar la app instalada y copiar sus archivos.
mkdir -p revision-equipo/salida/descargas; O=revision-equipo/salida
adb install -r revision-equipo/SINPES.apk > $O/instalar.txt 2>&1
sleep 3
ADB="$(command -v adb)" SALIDA="$PWD/$O/descargas" bash "revision-equipo/revisar equipo completo.sh" > $O/consola.txt 2>&1
echo "codigo de salida: $?" >> $O/consola.txt
ls -R $O/descargas | head -40 > $O/arbol.txt
V=$O/veredicto.txt; : > $V
R="$(ls $O/descargas/diagnostico*.txt 2>/dev/null | head -1)"
[ -n "$R" ] && echo "OK archivo de diagnóstico creado" >> $V || echo "FALLO sin archivo de diagnóstico" >> $V
for s in "EQUIPO" "SEGURIDAD Y ARRANQUE" "ADMINISTRACIÓN DEL EQUIPO" "BATERÍA Y AHORRO" "APPS INSTALADAS POR EL USUARIO" "COPIA DE APPS" "FIN"; do grep -q "$s" "$R" 2>/dev/null && echo "OK sección $s" >> $V || echo "FALLO sección $s" >> $V; done
grep -q "com.labomba.sinpes" "$R" 2>/dev/null && echo "OK lista la app instalada" >> $V || echo "FALLO no lista la app instalada" >> $V
ls $O/descargas/Apps*/com.labomba.sinpes/*.apk >/dev/null 2>&1 && echo "OK copió el APK de la app" >> $V || echo "FALLO no copió el APK" >> $V
grep -i -E "iccid|imei|serial" "$R" | grep -v "^ro.boot" | head -3 > $O/privacidad.txt
[ -s $O/privacidad.txt ] && echo "AVISO líneas con datos de identificación (revisar privacidad.txt)" >> $V || echo "OK sin datos de identificación" >> $V
exit 0
