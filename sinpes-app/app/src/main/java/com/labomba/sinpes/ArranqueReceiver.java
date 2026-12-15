package com.labomba.sinpes;

import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;

/** Reaplica las políticas al encender el teléfono, al actualizar SINPES y cuando se pide por orden (broadcast com.labomba.sinpes.APLICAR). */
public class ArranqueReceiver extends BroadcastReceiver {
  @Override public void onReceive(Context c, Intent i) { Politicas.aplicar(c); }
}
