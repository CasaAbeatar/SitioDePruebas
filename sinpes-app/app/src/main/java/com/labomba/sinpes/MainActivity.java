package com.labomba.sinpes;

import android.app.Activity;
import android.graphics.Bitmap;
import android.os.Bundle;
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
  final Runnable reintento = new Runnable() { public void run() { if (fallo && w != null) { w.loadUrl(URL); h.postDelayed(this, 10000); } } };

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
      @Override public void onPageStarted(WebView v, String u, Bitmap f) { if (!u.contains("sin-conexion")) fallo = false; }
      @Override public void onReceivedError(WebView v, WebResourceRequest r, WebResourceError e) {
        if (r.isForMainFrame()) {
          fallo = true;
          final WebView vv = v;
          h.post(new Runnable() { public void run() {
            vv.loadDataWithBaseURL("https://sinpe.dmalabomba.com/sin-conexion", "<meta name=viewport content='width=device-width,initial-scale=1'><body style='font-family:sans-serif;background:#FBF5E9;color:#B81622;text-align:center;padding-top:30vh'><h2>Sin conexi&oacute;n</h2><p>Reintentando...</p></body>", "text/html", "utf-8", null);
          } });
          h.removeCallbacks(reintento);
          h.postDelayed(reintento, 10000);
        }
      }
    });
    if (b != null) w.restoreState(b); else w.loadUrl(URL);
  }
  @Override protected void onSaveInstanceState(Bundle o) { super.onSaveInstanceState(o); w.saveState(o); }
  @Override public void onBackPressed() { if (w.canGoBack()) w.goBack(); else super.onBackPressed(); }
  @Override protected void onResume() { super.onResume(); w.onResume(); }
  @Override protected void onPause() { w.onPause(); super.onPause(); }
  @Override protected void onDestroy() { h.removeCallbacksAndMessages(null); super.onDestroy(); }
}
