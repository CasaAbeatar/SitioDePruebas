#!/usr/bin/env bash
# PAQUETE DE SOFTWARE PARA TELEFONOS ANDROID DE LA BOMBA (Soda y Pollos). Grupo DMA La Bomba.
# Con el telefono por USB (depuracion USB aceptada) deja todo en una sola corrida:
#   1) app de SMS "Reenviador SMS La Bomba" 2.13.0: instala, concede por adb los permisos y ajustes que Android deja dar y,
#      con CODIGO de un solo uso, la deja configurada sola (usa el guion configurar telefono.sh de esta carpeta, verificado por SHA-256).
#   2) app SINPES (ventana a pantalla completa de sinpe.dmalabomba.com): instala encima, verificada por SHA-256.
# Uso (Terminal):   bash "$HOME/Downloads/Paquete de software telefono/instalar paquete telefono.sh"
#   con codigo:     CODIGO=<codigo de un solo uso> bash "..."
# Paquete v2 (15 dic 2026): paso 0 = CONTROL TOTAL (SINPES 1.2 como propietaria del dispositivo + apps de Pollos 1 + permisos dados solos). Solo corre en un teléfono sin cuentas ni propietario; si no, se salta y sigue el resto.
# Variables opcionales: ADB=/ruta/adb  SERIAL=xxxx  SIN_CONTROL=1  SIN_SMS=1  SIN_SINPES=1  FORZAR=1 (telefono de Pollos ya configurado)
# El resultado completo queda en Descargas/resultado paquete telefono.txt y una captura en Descargas/pantalla paquete telefono.png
# No usa sudo, no desinstala ni borra nada, no toca otras apps ni datos. Se puede repetir.
# Reversa: adb uninstall com.labomba.sinpes (SINPES). La app de SMS: ver el final de configurar telefono.sh.
DIR="$(cd "$(dirname "$0")" && pwd)"
SHA_CONFIGURAR="31315ee5fb35a43e4be09a15152fa54170e9758ef02d179aebd62503d3df15e4"
SHA_SINPES="70d3843cd853d8f9356795a05c8b7f2a6ede0c638c6f29f232e5a67683697320"
SHA_CONTROL="bd16b2715ed29686ecfadf5a39930c5c419e256efdeca7cd15622396862fb271"
SALIDA="${SALIDA:-$HOME/Downloads/resultado paquete telefono.txt}"
CAPTURA="${CAPTURA:-$HOME/Downloads/pantalla paquete telefono.png}"
if [ -z "${ADB:-}" ]; then
  if [ -x "$HOME/Downloads/platform-tools/adb" ]; then ADB="$HOME/Downloads/platform-tools/adb"
  elif command -v adb >/dev/null 2>&1; then ADB="$(command -v adb)"
  else echo "No encuentro adb en Descargas/platform-tools"; exit 1; fi
fi
export ADB
sha() { if command -v shasum >/dev/null 2>&1; then shasum -a 256 "$1" | cut -d' ' -f1; else sha256sum "$1" | cut -d' ' -f1; fi; }
{
echo "===== $(date) ====="
"$ADB" start-server </dev/null >/dev/null 2>&1
ARGS=""; [ -n "${SERIAL:-}" ] && ARGS="-s $SERIAL"
ok=0
for i in 1 2 3 4 5 6 7 8 9 10 11 12 13; do
  if "$ADB" devices </dev/null | awk 'NR>1 && $2=="device"{f=1} END{exit !f}'; then ok=1; break; fi
  sleep 3
done
if [ $ok -ne 1 ]; then "$ADB" devices -l </dev/null; echo "El telefono no aparece autorizado."; exit 1; fi
echo "Telefono: $("$ADB" $ARGS shell getprop ro.product.model </dev/null | tr -d '\r') (Android $("$ADB" $ARGS shell getprop ro.build.version.release </dev/null | tr -d '\r'))"
RES_SMS="omitida"; RES_SINPES="omitida"
RES_CONTROL="omitido"
if [ -z "${SIN_CONTROL:-}" ]; then
  echo; echo "######## 0) Control total del teléfono ########"
  if [ "$(sha "$DIR/instalar control total.sh")" != "$SHA_CONTROL" ]; then echo "El SHA-256 de instalar control total.sh no coincide. No se ejecuta."; RES_CONTROL="NO SE EJECUTO (huella distinta)"
  else SERIAL="${SERIAL:-}" bash "$DIR/instalar control total.sh" </dev/null && RES_CONTROL="corrida terminada (ver resultado control total *.txt en Descargas)" || RES_CONTROL="detenido por las comprobaciones previas o con error (ver arriba); el resto del paquete sigue"; fi
fi

if [ -z "${SIN_SMS:-}" ]; then
  echo; echo "######## 1) App de SMS ########"
  if [ "$(sha "$DIR/configurar telefono.sh")" != "$SHA_CONFIGURAR" ]; then echo "El SHA-256 de configurar telefono.sh no coincide. No se ejecuta."; RES_SMS="NO SE EJECUTO (huella distinta)"
  else bash "$DIR/configurar telefono.sh" </dev/null && RES_SMS="corrida terminada (ver arriba el detalle hecho / no se pudo / falta manual)" || RES_SMS="terminada con pendientes manuales o sin CODIGO (detalle arriba)"; fi
fi
if [ -z "${SIN_SINPES:-}" ]; then
  echo; echo "######## 2) App SINPES ########"
  if [ "$(sha "$DIR/SINPES.apk")" != "$SHA_SINPES" ]; then echo "El SHA-256 de SINPES.apk no coincide. No se instala."; RES_SINPES="NO SE INSTALO (huella distinta)"
  else
    R="$("$ADB" $ARGS install -r "$DIR/SINPES.apk" </dev/null 2>&1)"; echo "$R"
    if echo "$R" | grep -q "INSTALL_FAILED_UPDATE_INCOMPATIBLE"; then
      echo "SINPES instalada antes con otra firma: se desinstala SOLO SINPES (solo guarda el PIN) y se instala de nuevo."
      "$ADB" $ARGS uninstall com.labomba.sinpes </dev/null 2>&1
      "$ADB" $ARGS install "$DIR/SINPES.apk" </dev/null 2>&1
    fi
    "$ADB" $ARGS shell pm list packages </dev/null | grep -q com.labomba.sinpes && RES_SINPES="instalada" || RES_SINPES="NO SE INSTALO"
    "$ADB" $ARGS shell dumpsys package com.labomba.sinpes </dev/null | grep -E "versionName"
    "$ADB" $ARGS shell am start -W -n com.labomba.sinpes/.MainActivity </dev/null 2>&1
    sleep 10
    "$ADB" $ARGS exec-out screencap -p </dev/null > "$CAPTURA"
  fi
fi
echo; echo "######## RESUMEN ########"
echo "Control total: $RES_CONTROL"
echo "App de SMS: $RES_SMS"
echo "App SINPES: $RES_SINPES"
} 2>&1 | tee "$SALIDA"
