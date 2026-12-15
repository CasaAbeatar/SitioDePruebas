#!/bin/bash
# Deja un teléfono NUEVO (sin cuentas) como equipo de la empresa con control total: SINPES 1.2 como propietaria del dispositivo,
# las mismas apps que Pollos 1 y los permisos dados sin tocar el teléfono. Grupo DMA-La Bomba, 15 dic 2026.
# Uso: bash ~/Downloads/"Paquete de software telefono"/"instalar control total.sh"   (o por el paquete completo: instalar paquete telefono.sh)      (un solo teléfono conectado; SERIAL=xxxx si hay más)
# Variables: ADB (ruta de adb), SERIAL, COPIAS (carpeta con las apps copiadas de Pollos 1), SALIDA (carpeta del resultado).
# Antes de cambiar nada comprueba: un solo teléfono, modelo BLK-L03, sin propietario y sin cuentas. Si algo no se cumple, se detiene y no toca nada.
# Reversa: reseteo de fábrica (quita al propietario). Las apps se pueden desinstalar con adb después de quitar el bloqueo; las apps desactivadas se reactivan con: adb shell pm enable --user 0 <paquete>.
AQUI="$(cd "$(dirname "$0")" && pwd)"
ADB="${ADB:-$HOME/Downloads/platform-tools/adb}"; [ -x "$ADB" ] || ADB="$(command -v adb)"
COPIAS="${COPIAS:-$AQUI/Apps de Pollos 1}"
SALIDA="${SALIDA:-$HOME/Downloads}"
MODELO_ESPERADO="${MODELO_ESPERADO:-BLK-L03}"
APK="$AQUI/SINPES.apk"
[ -n "$ADB" ] || { echo "No encuentro adb."; exit 1; }
"$ADB" start-server >/dev/null 2>&1
if [ -n "$SERIAL" ]; then S="$SERIAL"; else
  N="$("$ADB" devices | awk 'NR>1 && $2=="device"{print $1}')"; C="$(echo "$N" | grep -c .)"
  if [ "$C" -ne 1 ]; then echo "Hace falta exactamente un teléfono conectado y autorizado (veo $C). Desconecte el otro, o use SERIAL=<serie>."; "$ADB" devices; exit 1; fi
  S="$N"
fi
A() { "$ADB" -s "$S" "$@" 2>&1 | tr -d '\r'; }
SH() { A shell "$@"; }
MODELO="$(SH getprop ro.product.model)"; ETQ="$(echo "$MODELO ${S: -4}" | sed 's/[^A-Za-z0-9 -]/-/g')"
R="$SALIDA/resultado control total $ETQ.txt"; : > "$R"
w() { echo "$*" | tee -a "$R"; }
w "CONTROL TOTAL · $(date '+%d/%m/%Y %H:%M:%S') · $MODELO · serie terminada en ${S: -4}"

# 1. Comprobaciones previas (no cambian nada)
[ "$MODELO" = "$MODELO_ESPERADO" ] || { w "DETENIDO: el modelo es $MODELO y se esperaba $MODELO_ESPERADO. No se cambió nada."; exit 1; }
DUENO="$(SH dpm list-owners)"; echo "$DUENO" | grep -qi "no owners" || { w "DETENIDO: el teléfono ya tiene propietario: $DUENO. No se cambió nada."; exit 1; }
NC="$(SH dumpsys account | grep -c 'Account {')"
[ "$NC" -eq 0 ] || { w "DETENIDO: el teléfono tiene $NC cuenta(s) (Google, Honor u otra). Hay que quitarlas o resetear antes. No se cambió nada."; exit 1; }
[ -f "$APK" ] || { w "DETENIDO: falta $APK"; exit 1; }
w "Comprobaciones: un teléfono, BLK-L03, sin propietario, sin cuentas. Todo bien."

# 2. SINPES 1.2 y propietario del dispositivo
w ""; w "== SINPES 1.2 =="; w "$(A install -r "$APK" | tail -1)"
w "== Propietario del dispositivo =="
OUT="$(SH dpm set-device-owner com.labomba.sinpes/.AdminReceiver)"; w "$(echo "$OUT" | head -3)"
echo "$OUT" | grep -q Success || { w "DETENIDO: no se pudo dejar a SINPES como propietaria. El mensaje de arriba dice por qué. El teléfono queda como estaba, solo con SINPES instalada."; exit 1; }

# 3. Apps de Pollos 1 (mismo conjunto)
w ""; w "== Apps de Pollos 1 =="
for P in tech.bogomolov.incomingsmsgateway com.whatsapp.w4b com.google.android.safetycore com.google.android.verifier com.google.android.calculator; do
  D="$COPIAS/$P"
  if [ -d "$D" ]; then
    FILES=(); for f in "$D"/*.apk; do FILES+=("$f"); done
    if [ "${#FILES[@]}" -gt 1 ]; then RES="$("$ADB" -s "$S" install-multiple -r "${FILES[@]}" 2>&1 | tr -d '\r' | tail -1)"; else RES="$("$ADB" -s "$S" install -r "${FILES[0]}" 2>&1 | tr -d '\r' | tail -1)"; fi
    w "$P: $RES"
  else w "$P: no está la copia en $D"; fi
done

# 4. Mismos ajustes que Pollos 1: apps de Google que Pollos 1 tiene desactivadas
w ""; w "== Apps desactivadas igual que en Pollos 1 =="
for P in com.google.android.apps.photosgo com.google.android.videos com.google.android.apps.searchlite com.google.android.apps.tachyon com.google.android.apps.youtube.music com.google.android.calendar com.google.android.keep com.google.android.play.games com.google.android.apps.docs com.google.android.youtube com.google.android.apps.safetyhub com.google.android.apps.subscriptions.red; do
  if SH pm list packages "$P" | grep -q "package:$P$"; then w "$P: $(SH pm disable-user --user 0 "$P" | tail -1)"; fi
done

# 5. Permisos y ahorro de batería
w ""; w "== Políticas y permisos =="
SH am broadcast -a com.labomba.sinpes.APLICAR -n com.labomba.sinpes/.ArranqueReceiver >/dev/null; sleep 4
for P in tech.bogomolov.incomingsmsgateway com.labomba.sinpes; do SH dumpsys deviceidle whitelist +$P | head -1 >/dev/null; done
SH pm grant tech.bogomolov.incomingsmsgateway android.permission.WRITE_SECURE_SETTINGS >/dev/null
w "Lista blanca de batería: $(SH dumpsys deviceidle whitelist | grep -c -E 'incomingsmsgateway|labomba.sinpes') de 2"
w "Propietario: $(SH dpm list-owners | head -2 | tr '\n' ' ')"
for P in tech.bogomolov.incomingsmsgateway; do
  for X in READ_SMS RECEIVE_SMS READ_PHONE_STATE POST_NOTIFICATIONS ACCESS_FINE_LOCATION WRITE_SECURE_SETTINGS; do w "$P $X: $(SH dumpsys package $P | grep "android.permission.$X: granted=" | head -1 | sed 's/, flags.*//; s/^ *//')"; done
done
w "Pantalla encendida cargando: $(SH settings get global stay_on_while_plugged_in) (7 = siempre)"
w "Apps de usuario ahora: $(SH pm list packages -3 | sed 's/package://' | tr '\n' ' ')"
# 6. Reenviador de SMS configurado solo (regla de reenvío y latido): únicamente si se da CODIGO de un solo uso (lo da Claude; conviene darlo con el chip ya puesto).
if [ -n "$CODIGO" ] && [ -f "$AQUI/configurar telefono.sh" ]; then
  w ""; w "== Reenviador de SMS: regla de reenvío y latido =="
  ADB="$ADB" SERIAL="$S" CODIGO="$CODIGO" SIN_TCPIP=1 FORZAR="${FORZAR:-}" bash "$AQUI/configurar telefono.sh" </dev/null 2>&1 | tail -40 >> "$R"
  w "(detalle completo arriba en este archivo)"
else
  w ""; w "Reenviador de SMS sin regla ni latido: falta CODIGO de un solo uso (se hace al pasar el chip)."
fi

SH input keyevent KEYCODE_WAKEUP; SH input keyevent KEYCODE_HOME; sleep 1
"$ADB" -s "$S" exec-out screencap -p > "$SALIDA/pantalla control total $ETQ.png" 2>/dev/null
w ""; w "FIN. Resultado en: $R"
echo "Listo: $R"
