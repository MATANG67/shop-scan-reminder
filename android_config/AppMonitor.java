package com.matang.shop_scan_reminder;

import android.app.Activity;
import android.app.AlertDialog;
import android.content.Context;
import android.content.Intent;
import android.content.SharedPreferences;
import android.net.Uri;
import android.os.Build;
import android.os.Handler;
import android.os.Looper;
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
    private static final String PING_URL = "https://app-pulse-admin-1028121057539.asia-east1.run.app/api/sdk/ping";
    private static final String APP_ID = "aFyGXwZr0k1wFmPyoQbY";
    private static final String APP_KEY = "apk_gi0AiNnfivfvxyRuslTRaMOJ";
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
                                String title = upd.optString("title", "Update");
                                String msg = upd.optString("message", "");
                                String downloadUrl = upd.optString("url", upd.optString("downloadUrl", ""));
                                activity.runOnUiThread(() -> {
                                    if (!activity.isFinishing() && !activity.isDestroyed()) {
                                        AlertDialog.Builder builder = new AlertDialog.Builder(activity)
                                            .setTitle(title)
                                            .setMessage(msg);
                                        if (!downloadUrl.isEmpty()) {
                                            builder.setPositiveButton("Update", (d, w) -> {
                                                try {
                                                    activity.startActivity(new Intent(Intent.ACTION_VIEW, Uri.parse(downloadUrl)));
                                                } catch (Exception ignored) {}
                                            });
                                            builder.setNegativeButton("Later", null);
                                        } else {
                                            builder.setPositiveButton("OK", null);
                                        }
                                        builder.show();
                                    }
                                });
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
}
