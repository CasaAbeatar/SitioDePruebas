package com.labomba.sinpes;

import android.app.Activity;
import android.net.ConnectivityManager;
import android.net.Network;
import android.os.Bundle;
import android.os.Handler;
import android.os.Looper;
import android.util.Log;
import android.webkit.ValueCallback;
import android.webkit.WebResourceRequest;
import android.webkit.WebSettings;
import android.webkit.WebView;
import android.webkit.WebViewClient;

public class MainActivity extends Activity {
  static final String URL = "https://sinpe.dmalabomba.com/";
  WebView w;
  ConnectivityManager cm;
  ConnectivityManager.NetworkCallback cb;
  final Handler h = new Handler(Looper.getMainLooper());

  // Comprueba si la página de verdad cargó (existe su botón Actualizar). Si no, la vuelve a pedir.
  final Runnable vigilar = new Runnable() { public void run() { revisar(); h.postDelayed(this, 20000); } };

  void revisar() {
    if (w == null) return;
    w.evaluateJavascript("(function(){return !!document.getElementById('ref')})()", new ValueCallback<String>() {
      public void onReceiveValue(String v) {
        Log.d("SINPES", "revision: " + v);
        if (!"true".equals(v)) { w.stopLoading(); w.loadUrl(URL); }
      }
    });
  }

  @Override protected void onCreate(Bundle b) {
    super.onCreate(b);
    w = new WebView(this);
    setContentView(w);
    WebSettings s = w.getSettings();
    s.setJavaScriptEnabled(true);
    s.setDomStorageEnabled(true);
    s.setCacheMode(WebSettings.LOAD_DEFAULT);
    w.setWebViewClient(new WebViewClient() {
      @Override public boolean shouldOverrideUrlLoading(WebView v, WebResourceRequest r) {
        String host = r.getUrl().getHost();
        return host == null || !(host.equals("sinpe.dmalabomba.com") || host.endsWith(".supabase.co"));
      }
    });
    if (b != null) w.restoreState(b); else w.loadUrl(URL);
    cm = (ConnectivityManager) getSystemService(CONNECTIVITY_SERVICE);
    cb = new ConnectivityManager.NetworkCallback() {
      @Override public void onAvailable(Network n) {
        Log.d("SINPES", "red disponible");
        h.postDelayed(new Runnable() { public void run() { revisar(); } }, 2000);
      }
    };
    cm.registerDefaultNetworkCallback(cb);
    h.postDelayed(vigilar, 20000);
  }
  @Override protected void onSaveInstanceState(Bundle o) { super.onSaveInstanceState(o); w.saveState(o); }
  @Override public void onBackPressed() { if (w.canGoBack()) w.goBack(); else super.onBackPressed(); }
  @Override protected void onResume() { super.onResume(); w.onResume(); revisar(); }
  @Override protected void onPause() { w.onPause(); super.onPause(); }
  @Override protected void onDestroy() { try { cm.unregisterNetworkCallback(cb); } catch (Exception e) {} h.removeCallbacksAndMessages(null); super.onDestroy(); }
}
