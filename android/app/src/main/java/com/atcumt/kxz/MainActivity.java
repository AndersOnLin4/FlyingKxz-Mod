package com.atcumt.kxz;

import androidx.annotation.NonNull;
import io.flutter.embedding.engine.FlutterEngine;
import io.flutter.plugin.common.MethodChannel;

public class MainActivity extends io.flutter.embedding.android.FlutterActivity {
    private android.view.View overlayView = null;
    private android.widget.TextView overlayText = null;
    private android.view.WindowManager windowManager = null;
    private android.view.WindowManager.LayoutParams overlayParams = null;
    private int screenW = 0;
    private int screenH = 0;
    private float startX = 0f, startY = 0f, touchX = 0f, touchY = 0f;
    private boolean moved = false;

    private int dp(int v) {
        return Math.round(v * getResources().getDisplayMetrics().density);
    }

    private int clamp(int v, int min, int max) {
        if (max < min) max = min;
        return Math.max(min, Math.min(max, v));
    }

    @Override
    public void configureFlutterEngine(@NonNull FlutterEngine flutterEngine) {
        super.configureFlutterEngine(flutterEngine);
        new MethodChannel(flutterEngine.getDartExecutor().getBinaryMessenger(), "kxz_exam_widget")
                .setMethodCallHandler((call, result) -> {
                    if (call.method.equals("update")) {
                        Object arg = call.arguments();
                        String json = arg == null ? "[]" : arg.toString();
                        getSharedPreferences("kxz_widget", MODE_PRIVATE)
                                .edit()
                                .putString("exams", json)
                                .apply();
                        ExamWidgetProvider.forceUpdate(getApplicationContext());
                        result.success(true);
                    } else {
                        result.notImplemented();
                    }
                });
        //番茄钟应用外悬浮(悬浮球模式)
        new MethodChannel(flutterEngine.getDartExecutor().getBinaryMessenger(), "pomodoro_overlay")
                .setMethodCallHandler((call, result) -> {
                    switch (call.method) {
                        case "checkPermission":
                            result.success(android.provider.Settings.canDrawOverlays(this));
                            break;
                        case "requestPermission":
                            if (!android.provider.Settings.canDrawOverlays(this)) {
                                android.content.Intent intent = new android.content.Intent(
                                        android.provider.Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                                        android.net.Uri.parse("package:" + getPackageName()));
                                startActivity(intent);
                            }
                            result.success(true);
                            break;
                        case "show":
                            showOverlay(call.argument("text"));
                            result.success(true);
                            break;
                        case "update":
                            updateOverlay(call.argument("text"));
                            result.success(true);
                            break;
                        case "hide":
                            hideOverlay();
                            result.success(true);
                            break;
                        default:
                            result.notImplemented();
                    }
                });
    }

    private void showOverlay(String text) {
        if (overlayView != null) {
            updateOverlay(text);
            return;
        }
        if (!android.provider.Settings.canDrawOverlays(this)) return;
        windowManager = (android.view.WindowManager) getSystemService(WINDOW_SERVICE);
        android.graphics.Point size = new android.graphics.Point();
        windowManager.getDefaultDisplay().getSize(size);
        screenW = size.x;
        screenH = size.y;
        overlayText = new android.widget.TextView(this);
        overlayText.setText(text == null ? "" : text);
        overlayText.setTextColor(0xFFFFFFFF);
        overlayText.setTextSize(16);
        overlayText.setGravity(android.view.Gravity.CENTER);
        android.graphics.drawable.GradientDrawable bg = new android.graphics.drawable.GradientDrawable();
        bg.setColor(0xE64FC3F7);
        bg.setCornerRadius(26);
        overlayText.setBackground(bg);
        overlayText.setPadding(30, 16, 30, 16);
        overlayParams = new android.view.WindowManager.LayoutParams(
                android.view.WindowManager.LayoutParams.WRAP_CONTENT,
                android.view.WindowManager.LayoutParams.WRAP_CONTENT,
                android.view.WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY,
                android.view.WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE,
                android.graphics.PixelFormat.TRANSLUCENT);
        overlayParams.gravity = android.view.Gravity.TOP | android.view.Gravity.START;
        overlayParams.x = screenW - dp(130); //默认右上角
        overlayParams.y = dp(110);
        //拖动 + 点击(拖动阈值内视为点击→打开应用)
        overlayText.setOnTouchListener((v, ev) -> {
            switch (ev.getActionMasked()) {
                case android.view.MotionEvent.ACTION_DOWN:
                    startX = ev.getRawX();
                    startY = ev.getRawY();
                    touchX = overlayParams.x;
                    touchY = overlayParams.y;
                    moved = false;
                    return true;
                case android.view.MotionEvent.ACTION_MOVE:
                    float dx = ev.getRawX() - startX;
                    float dy = ev.getRawY() - startY;
                    if (Math.abs(dx) > 8 || Math.abs(dy) > 8) moved = true;
                    if (moved) {
                        int vw = v.getWidth() > 0 ? v.getWidth() : dp(110);
                        int vh = v.getHeight() > 0 ? v.getHeight() : dp(60);
                        overlayParams.x = clamp((int) (touchX + dx), 0, screenW - vw);
                        overlayParams.y = clamp((int) (touchY + dy), dp(40), screenH - vh);
                        windowManager.updateViewLayout(v, overlayParams);
                    }
                    return true;
                case android.view.MotionEvent.ACTION_UP:
                    if (!moved) {
                        android.content.Intent i = new android.content.Intent(this, MainActivity.class);
                        i.addFlags(android.content.Intent.FLAG_ACTIVITY_SINGLE_TOP
                                | android.content.Intent.FLAG_ACTIVITY_NEW_TASK);
                        startActivity(i);
                    }
                    return true;
            }
            return false;
        });
        try {
            windowManager.addView(overlayText, overlayParams);
            overlayView = overlayText;
        } catch (Exception ignored) {
        }
    }

    private void updateOverlay(String text) {
        if (overlayText != null && text != null) {
            overlayText.setText(text);
        }
    }

    private void hideOverlay() {
        if (overlayView != null && windowManager != null) {
            try {
                windowManager.removeView(overlayView);
            } catch (Exception ignored) {
            }
        }
        overlayView = null;
        overlayText = null;
    }
}