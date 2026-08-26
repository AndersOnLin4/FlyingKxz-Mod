package com.atcumt.kxz;

import android.appwidget.AppWidgetManager;
import android.appwidget.AppWidgetProvider;
import android.content.ComponentName;
import android.content.Context;
import android.content.SharedPreferences;
import android.widget.RemoteViews;

import org.json.JSONArray;
import org.json.JSONObject;

public class ExamWidgetProvider extends AppWidgetProvider {

    @Override
    public void onUpdate(Context context, AppWidgetManager appWidgetManager, int[] appWidgetIds) {
        RemoteViews views = buildViews(context);
        for (int id : appWidgetIds) {
            appWidgetManager.updateAppWidget(id, views);
        }
    }

    //由MethodChannel触发全量刷新
    public static void forceUpdate(Context context) {
        AppWidgetManager manager = AppWidgetManager.getInstance(context);
        if (manager == null) return;
        int[] ids = manager.getAppWidgetIds(
                new ComponentName(context, ExamWidgetProvider.class));
        if (ids == null || ids.length == 0) return;
        RemoteViews views = buildViews(context);
        manager.updateAppWidget(ids, views);
    }

    private static RemoteViews buildViews(Context context) {
        RemoteViews views = new RemoteViews(context.getPackageName(), R.layout.exam_widget);
        SharedPreferences sp =
                context.getSharedPreferences("kxz_widget", Context.MODE_PRIVATE);
        String json = sp.getString("exams", "[]");
        StringBuilder sb = new StringBuilder();
        try {
            JSONArray arr = new JSONArray(json);
            if (arr.length() == 0) {
                sb.append("暂无考试安排\n长按图标添加小组件后\n在矿小助-发现-考试中导入");
            } else {
                int show = Math.min(arr.length(), 3);
                for (int i = 0; i < show; i++) {
                    JSONObject o = arr.getJSONObject(i);
                    sb.append(o.optString("name", "考试")).append("  还剩 ")
                      .append(o.optInt("days", 0)).append(" 天");
                    if (i < show - 1) sb.append("\n");
                }
            }
        } catch (Exception e) {
            sb.append("数据加载中…");
        }
        views.setTextViewText(R.id.exam_widget_title, "矿小助改版 · 考试倒计时");
        views.setTextViewText(R.id.exam_widget_content, sb.toString());
        return views;
    }
}
