package com.labomba.sinpes;

import android.app.Activity;
import android.graphics.Bitmap;
import android.net.ConnectivityManager;
import android.net.Network;
import android.os.Bundle;
import android.util.Log;
import android.os.Handler;
import android.os.Looper;
import android.webkit.WebResourceError;
import android.webkit.WebResourceRequest;
import android.webkit.WebSettings;
import android.webkit.WebView;
import android.webkit.WebViewClient;

public class MainActivity extends Activity {
  static final String URL = "https://sinpe.dmalabomba.com/";
  WebView w;
  boolean fallo = false;
  final Handler h = new Handler(Looper.getMainLooper());
  final Runnable reintento = new Runnable() { public void run() { if (fallo && w != null) { Log.d("SINPES", "reintento"); w.stopLoading(); w.loadUrl(URL); h.postDelayed(this, 10000); } } };
  ConnectivityManager cm;
  ConnectivityManager.NetworkCallback cb;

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
      @Override public void onPageStarted(WebView v, String u, Bitmap f) { fallo = false; }
      @Override public void onReceivedError(WebView v, WebResourceRequest r, WebResourceError e) {
        if (r.isForMainFrame()) {
          Log.d("SINPES", "error " + e.getErrorCode() + " " + e.getDescription());
          fallo = true;
          h.removeCallbacks(reintento);
          h.postDelayed(reintento, 10000);
        }
      }
    });
    if (b != null) w.restoreState(b); else w.loadUrl(URL);
    cm = (ConnectivityManager) getSystemService(CONNECTIVITY_SERVICE);
    cb = new ConnectivityManager.NetworkCallback() {
      @Override public void onAvailable(Network n) {
        Log.d("SINPES", "red disponible");
        h.post(new Runnable() { public void run() { if (fallo) { w.stopLoading(); w.loadUrl(URL); } } });
      }
    };
    cm.registerDefaultNetworkCallback(cb);
  }
  @Override protected void onSaveInstanceState(Bundle o) { super.onSaveInstanceState(o); w.saveState(o); }
  @Override public void onBackPressed() { if (w.canGoBack()) w.goBack(); else super.onBackPressed(); }
  @Override protected void onResume() { super.onResume(); w.onResume(); }
  @Override protected void onPause() { w.onPause(); super.onPause(); }
  @Override protected void onDestroy() { try { cm.unregisterNetworkCallback(cb); } catch (Exception e) {} h.removeCallbacksAndMessages(null); super.onDestroy(); }
}
