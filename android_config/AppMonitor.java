package com.matang.shop_scan_reminder;

import android.annotation.SuppressLint;
import android.app.Activity;
import android.app.Dialog;
import android.content.Context;
import android.content.Intent;
import android.content.SharedPreferences;
import android.graphics.Color;
import android.graphics.drawable.ColorDrawable;
import android.net.Uri;
import android.os.Build;
import android.os.Handler;
import android.os.Looper;
import android.view.ViewGroup;
import android.view.Window;
import android.webkit.JavascriptInterface;
import android.webkit.WebView;
import android.webkit.WebViewClient;
import org.json.JSONObject;
import java.io.BufferedReader;
import java.io.InputStreamReader;
import java.io.OutputStream;
import java.lang.ref.WeakReference;
import java.net.HttpURLConnection;
import java.net.URL;
import java.nio.charset.StandardCharsets;
import java.util.UUID;

public class AppMonitor {
    private static final String PING_URL =
        "https://app-pulse-admin-1028121057539.asia-east1.run.app/api/sdk/ping";
    private static final String POPUP_URL =
        "https://app-pulse-admin-1028121057539.asia-east1.run.app/api/sdk/popup?appId=IW5Wjb5oqgEOKKeQVJMC&appKey=apk_P5dkAGQeSiKh4DPJQhycRAjv";
    private static final String APP_ID = "IW5Wjb5oqgEOKKeQVJMC";
    private static final String APP_KEY = "apk_P5dkAGQeSiKh4DPJQhycRAjv";
    private static final Handler handler = new Handler(Looper.getMainLooper());
    private static boolean started = false;
    private static String lastShownUpdateId = null;

    private static String getDeviceId(Context ctx) {
        SharedPreferences prefs = ctx.getSharedPreferences("app_pulse_prefs", Context.MODE_PRIVATE);
        String id = prefs.getString("device_id", null);
        if (id == null) {
            id = UUID.randomUUID().toString();
            prefs.edit().putString("device_id", id).apply();
        }
        return id;
    }

    public static void start(final Activity activity, final String appVersion) {
        if (started) return;
        started = true;
        final WeakReference<Activity> activityRef = new WeakReference<>(activity);
        Runnable task = new Runnable() {
            @Override
            public void run() {
                Activity act = activityRef.get();
                if (act != null && !act.isFinishing() && !act.isDestroyed()) {
                    sendPing(act, appVersion);
                    handler.postDelayed(this, 60000);
                }
            }
        };
        handler.post(task);
    }

    private static void sendPing(final Activity activity, final String appVersion) {
        new Thread(() -> {
            HttpURLConnection conn = null;
            try {
                conn = (HttpURLConnection) new URL(PING_URL).openConnection();
                conn.setRequestMethod("POST");
                conn.setConnectTimeout(10000);
                conn.setReadTimeout(10000);
                conn.setRequestProperty("Content-Type", "application/json");
                conn.setRequestProperty("x-app-key", APP_KEY);
                conn.setDoOutput(true);
                JSONObject body = new JSONObject();
                body.put("appId", APP_ID);
                body.put("deviceId", getDeviceId(activity.getApplicationContext()));
                body.put("appVersion", appVersion);
                body.put("deviceName", Build.MANUFACTURER + " " + Build.MODEL);
                body.put("os", "Android " + Build.VERSION.RELEASE);
                try (OutputStream os = conn.getOutputStream()) {
                    os.write(body.toString().getBytes(StandardCharsets.UTF_8));
                }
                if (conn.getResponseCode() >= 200 && conn.getResponseCode() < 300) {
                    BufferedReader br = new BufferedReader(new InputStreamReader(conn.getInputStream()));
                    StringBuilder sb = new StringBuilder();
                    String line;
                    while ((line = br.readLine()) != null) sb.append(line);
                    JSONObject json = new JSONObject(sb.toString());
                    if (json.optBoolean("hasUpdate", false)) {
                        JSONObject upd = json.optJSONObject("update");
                        if (upd != null) {
                            String updId = upd.optString("id");
                            if (!updId.isEmpty() && !updId.equals(lastShownUpdateId)) {
                                lastShownUpdateId = updId;
                                showAnimatedPopup(activity);
                            }
                        }
                    }
                }
            } catch (Exception ignored) {
            } finally {
                if (conn != null) conn.disconnect();
            }
        }).start();
    }

    @SuppressLint("SetJavaScriptEnabled")
    private static void showAnimatedPopup(final Activity activity) {
        activity.runOnUiThread(() -> {
            if (activity.isFinishing() || activity.isDestroyed()) return;
            final Dialog dialog = new Dialog(
                activity,
                android.R.style.Theme_Translucent_NoTitleBar_Fullscreen
            );
            dialog.requestWindowFeature(Window.FEATURE_NO_TITLE);
            dialog.setCancelable(true);

            WebView wv = new WebView(activity);
            wv.setLayoutParams(new ViewGroup.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.MATCH_PARENT
            ));
            wv.setBackgroundColor(Color.TRANSPARENT);
            wv.getSettings().setJavaScriptEnabled(true);
            wv.getSettings().setDomStorageEnabled(true);
            wv.getSettings().setMediaPlaybackRequiresUserGesture(false);
            wv.setWebViewClient(new WebViewClient());
            wv.addJavascriptInterface(new Object() {
                @JavascriptInterface
                public void close() {
                    activity.runOnUiThread(() -> {
                        if (dialog.isShowing()) dialog.dismiss();
                    });
                }

                @JavascriptInterface
                public void openUrl(String url) {
                    activity.runOnUiThread(() -> {
                        if (dialog.isShowing()) dialog.dismiss();
                        if (url != null && !url.trim().isEmpty()) {
                            try {
                                activity.startActivity(
                                    new Intent(Intent.ACTION_VIEW, Uri.parse(url.trim()))
                                );
                            } catch (Exception ignored) {}
                        }
                    });
                }
            }, "AndroidBridge");
            wv.loadUrl(POPUP_URL);
            dialog.setContentView(wv);
            dialog.show();
            if (dialog.getWindow() != null) {
                dialog.getWindow().setBackgroundDrawable(new ColorDrawable(Color.TRANSPARENT));
                dialog.getWindow().setLayout(
                    ViewGroup.LayoutParams.MATCH_PARENT,
                    ViewGroup.LayoutParams.MATCH_PARENT
                );
            }
        });
    }
}
