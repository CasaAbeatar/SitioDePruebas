package com.labomba.sinpes;

import android.Manifest;
import android.app.admin.DevicePolicyManager;
import android.content.ComponentName;
import android.content.Context;
import android.content.SharedPreferences;
import android.os.Build;
import android.provider.Settings;
import android.util.Log;
import java.text.SimpleDateFormat;
import java.util.Date;
import java.util.Locale;

/** Políticas del teléfono de empresa. Cada paso se intenta por separado y su resultado queda en el registro (logcat SINPES-POL y preferencias). */
public class Politicas {
  static final String TAG = "SINPES-POL";
  // Apps de La Bomba que deben quedar con permisos concedidos y protegidas contra cierre forzado y desinstalación.
  static final String[] NUESTRAS = { "com.labomba.sinpes", "tech.bogomolov.incomingsmsgateway" };
  static final String[] PERMISOS_SMS = {
    Manifest.permission.READ_SMS, Manifest.permission.RECEIVE_SMS, Manifest.permission.READ_PHONE_STATE,
    "android.permission.POST_NOTIFICATIONS", Manifest.permission.ACCESS_FINE_LOCATION, Manifest.permission.ACCESS_COARSE_LOCATION
  };

  public static boolean aplicar(Context c) {
    DevicePolicyManager dpm = (DevicePolicyManager) c.getSystemService(Context.DEVICE_POLICY_SERVICE);
    ComponentName admin = new ComponentName(c, AdminReceiver.class);
    StringBuilder r = new StringBuilder();
    boolean dueno = dpm.isDeviceOwnerApp(c.getPackageName());
    r.append("dueno=").append(dueno).append('\n');
    if (!dueno) { guardar(c, r.toString()); return false; }

    // 1. Permisos de las apps de La Bomba, sin tocar el teléfono.
    for (String pkg : NUESTRAS) {
      if (!instalada(c, pkg)) { r.append("permisos ").append(pkg).append(": no instalada\n"); continue; }
      int ok = 0, mal = 0;
      for (String p : PERMISOS_SMS) {
        try { if (dpm.setPermissionGrantState(admin, pkg, p, DevicePolicyManager.PERMISSION_GRANT_STATE_GRANTED)) ok++; else mal++; }
        catch (Exception e) { mal++; }
      }
      r.append("permisos ").append(pkg).append(": ").append(ok).append(" concedidos, ").append(mal).append(" no aplicables\n");
    }
    // 2. Protección: no se pueden desinstalar y el usuario no puede cerrarlas a la fuerza ni borrar sus datos.
    for (String pkg : NUESTRAS) {
      if (!instalada(c, pkg)) continue;
      try { dpm.setUninstallBlocked(admin, pkg, true); r.append("sin desinstalar ").append(pkg).append(": ok\n"); } catch (Exception e) { r.append("sin desinstalar ").append(pkg).append(": ").append(e.getClass().getSimpleName()).append('\n'); }
    }
    if (Build.VERSION.SDK_INT >= 30) {
      try { dpm.setUserControlDisabledPackages(admin, java.util.Arrays.asList(NUESTRAS)); r.append("sin cierre forzado: ok\n"); } catch (Exception e) { r.append("sin cierre forzado: ").append(e.getClass().getSimpleName()).append('\n'); }
    }
    // 3. Pantalla encendida mientras carga (CA, USB e inalámbrica) para que los cobros nunca queden dormidos.
    try { dpm.setGlobalSetting(admin, Settings.Global.STAY_ON_WHILE_PLUGGED_IN, "7"); r.append("pantalla encendida cargando: ok\n"); } catch (Exception e) { r.append("pantalla encendida cargando: ").append(e.getClass().getSimpleName()).append('\n'); }
    // 4. Datos móviles y WiFi no se pueden desactivar por el usuario más allá de lo normal: solo registramos el estado.
    r.append("modelo=").append(Build.MODEL).append(" android=").append(Build.VERSION.RELEASE).append('\n');
    guardar(c, r.toString());
    Log.d(TAG, r.toString());
    return true;
  }

  static boolean instalada(Context c, String pkg) {
    try { c.getPackageManager().getPackageInfo(pkg, 0); return true; } catch (Exception e) { return false; }
  }

  static void guardar(Context c, String txt) {
    SharedPreferences sp = c.getSharedPreferences("politicas", Context.MODE_PRIVATE);
    String hora = new SimpleDateFormat("yyyy-MM-dd HH:mm:ss", Locale.US).format(new Date());
    sp.edit().putString("ultimo", hora + "\n" + txt).apply();
    Log.d(TAG, "guardado " + hora);
  }
}
