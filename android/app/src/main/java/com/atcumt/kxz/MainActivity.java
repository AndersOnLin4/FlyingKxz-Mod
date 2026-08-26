package com.atcumt.kxz;

import androidx.annotation.NonNull;
import io.flutter.embedding.engine.FlutterEngine;
import io.flutter.plugin.common.MethodChannel;

public class MainActivity extends io.flutter.embedding.android.FlutterActivity {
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
    }
}
