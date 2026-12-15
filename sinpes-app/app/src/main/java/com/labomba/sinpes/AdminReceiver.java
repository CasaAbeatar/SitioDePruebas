package com.labomba.sinpes;

import android.app.admin.DeviceAdminReceiver;
import android.content.Context;
import android.content.Intent;
import android.util.Log;

/** Componente de administrador del dispositivo. Al quedar como propietario aplica las políticas de La Bomba. */
public class AdminReceiver extends DeviceAdminReceiver {
  @Override public void onEnabled(Context c, Intent i) {
    Log.d("SINPES-POL", "administrador habilitado");
    Politicas.aplicar(c);
  }
  @Override public void onProfileProvisioningComplete(Context c, Intent i) { Politicas.aplicar(c); }
}
