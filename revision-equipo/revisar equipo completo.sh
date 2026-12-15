#!/bin/bash
# Revisión completa de un teléfono Android por cable USB (15 dic 2026). SOLO LEE: no cambia nada en el teléfono.
# Deja el resultado en Descargas para que Claude lo lea: "diagnostico completo <modelo> <serie>.txt" y, si no se pide lo contrario, copia las apps instaladas
# a la carpeta "Apps copiadas <modelo> <serie>" (cada app con todos sus archivos, lista para reinstalar en otro teléfono por cable).
# No se leen mensajes, contactos, fotos, nombres de cuentas ni números de teléfono. Las apps se copian sin sus datos (chats, sesiones): eso no sale por cable.
# Variables opcionales: ADB (ruta de adb), SERIAL (un solo teléfono), SIN_COPIA=1 (no copiar apps), SALIDA (carpeta de salida).
ADB="${ADB:-$HOME/Downloads/platform-tools/adb}"
[ -x "$ADB" ] || ADB="$(command -v adb)"
SALIDA="${SALIDA:-$HOME/Downloads}"
[ -n "$ADB" ] || { echo "No encuentro adb (esperaba ~/Downloads/platform-tools/adb)."; exit 1; }
"$ADB" start-server >/dev/null 2>&1
if [ -n "$SERIAL" ]; then SERIES="$SERIAL"; else SERIES="$("$ADB" devices | awk 'NR>1 && $2=="device"{print $1}')"; fi
if [ -z "$SERIES" ]; then echo "No hay ningún teléfono autorizado conectado. Conecte el cable, desbloquee el teléfono y acepte «Permitir depuración USB»."; "$ADB" devices; exit 1; fi

revisar() {
  S="$1"; A=("$ADB" -s "$S")
  sh() { "${A[@]}" shell "$@" 2>/dev/null | tr -d '\r'; }
  MODELO="$(sh getprop ro.product.model)"; [ -n "$MODELO" ] || MODELO="equipo"
  ETQ="$(echo "$MODELO ${S: -4}" | tr -c 'A-Za-z0-9 -\n' '_')"
  ARCH="$SALIDA/diagnostico completo $ETQ.txt"
  : > "$ARCH"
  w() { echo "$*" >> "$ARCH"; }
  sec() { w ""; w "===== $* ====="; }
  w "REVISIÓN COMPLETA · $(date '+%A %d/%m/%Y %H:%M:%S') · serie terminada en ${S: -4}"

  sec "EQUIPO"
  for p in ro.product.brand ro.product.manufacturer ro.product.model ro.product.name ro.product.device ro.build.version.release ro.build.version.sdk ro.build.version.security_patch ro.build.display.id ro.build.fingerprint ro.build.type ro.build.tags ro.build.version.magic ro.build.version.emui ro.magic.api.level ro.build.version.incremental ro.product.locale ro.board.platform ro.hardware ro.product.cpu.abi; do v="$(sh getprop $p)"; [ -n "$v" ] && w "$p = $v"; done
  w "kernel: $(sh uname -a)"
  w "uptime: $(sh uptime)"

  sec "SEGURIDAD Y ARRANQUE (¿se puede desbloquear o administrar?)"
  for p in ro.boot.verifiedbootstate ro.boot.flash.locked ro.boot.vbmeta.device_state ro.boot.veritymode ro.oem_unlock_supported sys.oem_unlock_allowed ro.debuggable ro.secure ro.adb.secure persist.sys.usb.config ro.crypto.state ro.crypto.type; do v="$(sh getprop $p)"; w "$p = ${v:-(vacío)}"; done
  w "OEM unlock (ajuste): $(sh settings get global oem_unlock_allowed)"
  w "su en el sistema: $(sh 'ls /system/xbin/su /system/bin/su /sbin/su /su/bin/su 2>/dev/null | head -2')  (vacío = sin root)"
  w "apps de root conocidas: $(sh 'pm list packages' | grep -i -E 'magisk|supersu|kingroot|topjohnwu' | tr '\n' ' ')(vacío = ninguna)"
  w "Play Protect / verificación de apps: verifier_verify_adb_installs=$(sh settings get global verifier_verify_adb_installs) package_verifier_enable=$(sh settings get global package_verifier_enable)"

  sec "ADMINISTRACIÓN DEL EQUIPO (propietario del dispositivo, administradores, usuarios y cuentas)"
  w "--- propietarios (dpm list-owners) ---"; sh dpm list-owners >> "$ARCH" 2>&1
  w "--- administradores de dispositivo activos ---"; sh dumpsys device_policy | grep -E "^ *(Device Owner|Profile Owner|Admin|Enabled Device Admins)|admin=ComponentInfo|ComponentInfo\{|Device Owner:|Device Admins" | head -20 >> "$ARCH"
  w "--- usuarios (pm list users) ---"; sh pm list users >> "$ARCH"
  w "usuarios totales: $(sh pm list users | grep -c 'UserInfo')"
  w "setup terminado (user_setup_complete): $(sh settings get secure user_setup_complete)   equipo aprovisionado (device_provisioned): $(sh settings get global device_provisioned)"
  w "cuentas en el equipo (solo tipo y cantidad, sin nombres):"
  sh dumpsys account | grep -o "type=[A-Za-z0-9_.]*" | sort | uniq -c | sed 's/^/   /' >> "$ARCH"
  w "total de cuentas: $(sh dumpsys account | grep -c 'Account {')"
  w "bloqueo de pantalla: $(sh 'locksettings get-disabled 2>&1' | head -1)  (false = hay bloqueo; true = sin bloqueo)"
  w "paquetes que suelen ser de financiamiento, bloqueo remoto o gestión (solo si existen):"
  sh pm list packages | grep -i -E 'devicelock|kgclient|financ|mdm|locker|paygo|kiosk|knox|afw|provision|deviceadmin|android.managedprovisioning|device.?policy|samsungpass|trustonic|credi|zte.*lock' | sed 's/^/   /' >> "$ARCH"

  sec "DESARROLLO Y DEPURACIÓN"
  for k in "global adb_enabled" "global development_settings_enabled" "global adb_wifi_enabled" "global adb_allowed_connection_time" "global stay_on_while_plugged_in" "global verifier_verify_adb_installs" "secure install_non_market_apps"; do w "$k = $(sh settings get $k)"; done

  sec "RED Y LÍNEA (sin números de teléfono)"
  w "operador de la línea: $(sh getprop gsm.operator.alpha)  país: $(sh getprop gsm.operator.iso-country)  estado SIM: $(sh getprop gsm.sim.state)"
  w "ranuras SIM: $(sh getprop ro.telephony.sim_slots.count)  multisim: $(sh getprop persist.radio.multisim.config)"
  w "datos móviles: $(sh settings get global mobile_data)  wifi: $(sh settings get global wifi_on)  modo avión: $(sh settings get global airplane_mode_on)"
  w "wifi suspendido con pantalla apagada (wifi_sleep_policy): $(sh settings get global wifi_sleep_policy)"
  w "--- conexión actual ---"; sh dumpsys connectivity | grep -E "NetworkAgentInfo.*(WIFI|MOBILE)" | cut -c1-200 | head -4 >> "$ARCH"

  sec "BATERÍA Y AHORRO"
  sh dumpsys battery | grep -E "level|status|AC powered|USB powered|Wireless|health|temperature" >> "$ARCH"
  w "ahorro de batería (low_power): $(sh settings get global low_power)   restricción de fondo global: $(sh settings get global app_standby_enabled)"
  w "--- apps exentas de optimización de batería (deviceidle whitelist) ---"; sh dumpsys deviceidle whitelist | sed 's/^/   /' >> "$ARCH"

  sec "ALMACENAMIENTO Y MEMORIA"
  sh df -h /data | sed 's/^/   /' >> "$ARCH"
  sh 'head -3 /proc/meminfo' | sed 's/^/   /' >> "$ARCH"

  sec "ACCESOS ESPECIALES Y APPS PREDETERMINADAS"
  w "servicios de accesibilidad activos: $(sh settings get secure enabled_accessibility_services)"
  w "acceso a notificaciones: $(sh settings get secure enabled_notification_listeners)"
  w "teclado: $(sh settings get secure default_input_method)"
  for r in SMS HOME BROWSER DIALER; do w "app predeterminada $r: $(sh cmd role get-role-holders android.app.role.$r | head -1)"; done
  w "apps con permiso de superponer pantalla: $(sh 'cmd appops query-op SYSTEM_ALERT_WINDOW allow' | tr '\n' ' ')"

  sec "APPS INSTALADAS POR EL USUARIO (con instalador, versión y fecha)"
  LISTA="$(sh pm list packages -3 | sed 's/package://' | sort)"
  w "cantidad: $(echo "$LISTA" | grep -c .)"
  for p in $LISTA; do
    d="$(sh dumpsys package $p)"
    vn="$(echo "$d" | grep -m1 versionName | sed 's/.*=//')"; vc="$(echo "$d" | grep -m1 -o 'versionCode=[0-9]*' | sed 's/.*=//')"
    ins="$(echo "$d" | grep -m1 installerPackageName | sed 's/.*=//')"; fi="$(echo "$d" | grep -m1 firstInstallTime | sed 's/.*=//')"
    en="$(sh pm list packages -d | grep -c "package:$p\$")"
    w "$p | versión $vn ($vc) | instalada por: ${ins:-desconocido} | desde $fi | $([ "$en" -gt 0 ] && echo DESACTIVADA || echo activa)"
  done
  w ""; w "apps del sistema desactivadas:"; sh pm list packages -s -d | sed 's/^/   /' >> "$ARCH"
  w "cantidad de apps del sistema: $(sh pm list packages -s | grep -c .)"

  sec "NUESTRAS APPS (permisos concedidos)"
  for p in tech.bogomolov.incomingsmsgateway com.labomba.sinpes; do
    if sh pm list packages $p | grep -q "$p"; then
      w "--- $p ---"; sh dumpsys package $p | grep -E "versionName|granted=true|WRITE_SECURE_SETTINGS|enabled=" | sed 's/^ */   /' | head -40 >> "$ARCH"
      w "   modo de espera (bucket): $(sh am get-standby-bucket $p)"
    fi
  done

  sec "PROPIEDADES DEL SISTEMA (getprop sin serie, IMEI ni direcciones)"
  sh getprop | grep -v -i -E "serial|imei|meid|mac|iccid|imsi|phone.number|ro.boot.sn|bt\.|wifi.address|persist.*(addr|mac)" >> "$ARCH"

  if [ -z "$SIN_COPIA" ]; then
    DEST="$SALIDA/Apps copiadas $ETQ"; mkdir -p "$DEST"
    sec "COPIA DE APPS → $DEST"
    for p in $LISTA; do
      mkdir -p "$DEST/$p"; n=0
      for f in $(sh pm path $p | sed 's/package://'); do "${A[@]}" pull "$f" "$DEST/$p/" >/dev/null 2>&1 && n=$((n+1)); done
      w "$p: $n archivo(s), $(du -sh "$DEST/$p" 2>/dev/null | cut -f1)"
    done
    w "Total copiado: $(du -sh "$DEST" 2>/dev/null | cut -f1)"
  fi
  w ""; w "===== FIN ====="
  echo "Listo: $ARCH"
}
for s in $SERIES; do revisar "$s"; done
