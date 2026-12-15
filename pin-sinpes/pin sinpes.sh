#!/bin/bash
# Escribe el PIN de la app SINPES en el teléfono conectado por USB (15 dic 2026).
# Abre la app, comprueba que pide el PIN, lo escribe, comprueba que entró y deja el resultado en Descargas.
# No cambia nada más en el teléfono. El PIN no se muestra ni se guarda en el resultado.
# Variables opcionales: SERIAL (si hay más de un teléfono), ADB (ruta de adb), PIN (otro PIN).
ADB="${ADB:-$HOME/Downloads/platform-tools/adb}"
PIN="${PIN:?falta PIN}"
SALIDA="$HOME/Downloads/resultado pin sinpes.txt"
CAPTURA="$HOME/Downloads/pantalla pin sinpes.png"
PAQ="com.labomba.sinpes"
: > "$SALIDA"
log() { echo "$*" | tee -a "$SALIDA"; }
log "PIN de SINPES · $(date '+%d/%m/%Y %H:%M:%S')"
[ -x "$ADB" ] || { ADB="$(command -v adb)"; }
[ -n "$ADB" ] || { log "FALLO: no encuentro adb (esperaba ~/Downloads/platform-tools/adb)."; exit 1; }
[ -n "$SERIAL" ] && A=("$ADB" -s "$SERIAL") || A=("$ADB")
"${A[@]}" start-server >/dev/null 2>&1
N=$("$ADB" devices | grep -c -w device)
if [ "$N" -ne 1 ] && [ -z "$SERIAL" ]; then log "FALLO: hay $N teléfonos conectados; debe haber uno (o usar SERIAL=...)."; "$ADB" devices >> "$SALIDA"; exit 1; fi
log "Teléfono: $("${A[@]}" shell getprop ro.product.model | tr -d '\r') · Android $("${A[@]}" shell getprop ro.build.version.release | tr -d '\r')"
if ! "${A[@]}" shell pm list packages "$PAQ" | grep -q "$PAQ"; then log "FALLO: la app SINPES no está instalada en este teléfono."; exit 1; fi
log "SINPES instalada: versión $("${A[@]}" shell dumpsys package "$PAQ" | grep -m1 versionName | tr -d '\r ' )"
# Pantalla encendida
"${A[@]}" shell input keyevent KEYCODE_WAKEUP; sleep 1
"${A[@]}" shell wm dismiss-keyguard >/dev/null 2>&1
# Abrir la app
"${A[@]}" shell am force-stop "$PAQ"; sleep 1
"${A[@]}" shell monkey -p "$PAQ" -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1
log "App abierta. Esperando que cargue…"; sleep 7
volcar() { "${A[@]}" shell uiautomator dump /sdcard/sinpes-ui.xml >/dev/null 2>&1; "${A[@]}" shell cat /sdcard/sinpes-ui.xml 2>/dev/null | tr -d '\r'; }
UI="$(volcar)"
if echo "$UI" | grep -q "Escribe el PIN"; then
  log "La app pide el PIN. Escribiéndolo…"
  "${A[@]}" shell input text "$PIN"; sleep 1
  "${A[@]}" shell input keyevent 66; sleep 6
  UI="$(volcar)"
  if echo "$UI" | grep -q "Escribe el PIN"; then
    # Segundo intento: tocar el campo de PIN y volver a escribir
    B="$(echo "$UI" | grep -o 'password="true"[^>]*bounds="\[[0-9]*,[0-9]*\]\[[0-9]*,[0-9]*\]"' | head -1 | grep -o '\[[0-9]*,[0-9]*\]\[[0-9]*,[0-9]*\]')"
    if [ -n "$B" ]; then
      X1=$(echo "$B" | sed 's/\[\([0-9]*\),\([0-9]*\)\]\[\([0-9]*\),\([0-9]*\)\]/\1/'); Y1=$(echo "$B" | sed 's/\[\([0-9]*\),\([0-9]*\)\]\[\([0-9]*\),\([0-9]*\)\]/\2/')
      X2=$(echo "$B" | sed 's/\[\([0-9]*\),\([0-9]*\)\]\[\([0-9]*\),\([0-9]*\)\]/\3/'); Y2=$(echo "$B" | sed 's/\[\([0-9]*\),\([0-9]*\)\]\[\([0-9]*\),\([0-9]*\)\]/\4/')
      log "Segundo intento tocando el campo del PIN."
      "${A[@]}" shell input tap $(( (X1+X2)/2 )) $(( (Y1+Y2)/2 )); sleep 1
      "${A[@]}" shell input text "$PIN"; sleep 1
      "${A[@]}" shell input keyevent 66; sleep 6
      UI="$(volcar)"
    else
      log "No encontré el campo del PIN en la pantalla para el segundo intento."
    fi
  fi
  if echo "$UI" | grep -q "Escribe el PIN"; then RES="NO ENTRÓ: la app sigue pidiendo el PIN (revisar la captura)."; else RES="LISTO: la app aceptó el PIN y mostró los SINPE."; fi
elif echo "$UI" | grep -q "últimas 24 horas"; then
  RES="LISTO: la app ya estaba adentro, no pedía PIN."
else
  RES="SIN CONFIRMAR: no pude leer la pantalla de la app (revisar la captura)."
fi
log "$RES"
"${A[@]}" exec-out screencap -p > "$CAPTURA" 2>/dev/null && log "Captura: $CAPTURA"
"${A[@]}" shell rm -f /sdcard/sinpes-ui.xml >/dev/null 2>&1
log "Resultado guardado en: $SALIDA"
