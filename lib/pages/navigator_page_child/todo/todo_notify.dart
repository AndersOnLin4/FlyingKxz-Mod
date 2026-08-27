// Copyright (c) 2026 AndersOnLin4-Design. Licensed under the MIT License.
// See LICENSE-MIT in the repository root for details.

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flying_kxz/Model/global.dart';
import 'package:flying_kxz/Model/prefs.dart';
import 'package:flying_kxz/flying_ui_kit/config.dart';
import 'package:flying_kxz/flying_ui_kit/my_bottom_sheet.dart';
import 'package:flying_kxz/flying_ui_kit/toast.dart';
import 'package:flying_kxz/pages/navigator_page.dart';
import 'package:flying_kxz/pages/navigator_page_child/todo/todo_add_page.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'todo_data.dart';

///待办本地通知
///- 精确闹钟由插件的 AlarmManager 实现(已声明SCHEDULE_EXACT_ALARM权限)
///- 前台不做轮询：仅在启动与回到前台时做一次应用内兜底检查
///- 点击通知跳转对应待办编辑页(payload=待办id)
///- 勿扰时段(默认23:00-07:00)：期间不弹应用内提醒，系统通知自动顺延到勿扰结束
class TodoNotify {
  static FlutterLocalNotificationsPlugin _plugin;
  static bool _inited = false;

  ///勿扰时段判断(支持自定义起止小时)
  static bool inDnd([DateTime at]) {
    if (!(Prefs.dndEnabled ?? true)) return false;
    DateTime t = at ?? DateTime.now();
    int h = t.hour;
    int startHour = Prefs.dndStart ?? 23;
    int endHour = Prefs.dndEnd ?? 7;
    if (startHour == endHour) return false;
    //跨午夜场景
    if (startHour > endHour) return h >= startHour || h < endHour;
    return h >= startHour && h < endHour;
  }

  //把触发时间调整到勿扰结束点
  static DateTime adjustForDnd(DateTime dt) {
    if (!inDnd(dt)) return dt;
    int endHour = Prefs.dndEnd ?? 7;
    if (dt.hour < endHour) {
      return DateTime(dt.year, dt.month, dt.day, endHour, 0);
    }
    return DateTime(dt.year, dt.month, dt.day, endHour, 0).add(Duration(days: 1));
  }

  ///初始化通知模块，并调度所有未触发的待办提醒
  static Future<void> init() async {
    try {
      _plugin = FlutterLocalNotificationsPlugin();
      var initSettings = InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
          iOS: IOSInitializationSettings());
      await _plugin.initialize(initSettings,
          onSelectNotification: _onSelectNotification);
      tzdata.initializeTimeZones();
      tz.setLocalLocation(tz.getLocation('Asia/Shanghai'));
      _inited = true;
      await rescheduleAll();
    } catch (e) {
      debugPrint('TodoNotify初始化失败:' + e.toString());
      _inited = false;
    }
  }

  //点击系统通知 → 打开对应待办编辑弹窗
  static Future<dynamic> _onSelectNotification(String payload) async {
    try {
      if (payload == null || payload.isEmpty) return;
      int id = int.tryParse(payload);
      if (id == null) return;
      TodoData todo;
      for (var item in Global.todoList) {
        if (item.id == id) {
          todo = item;
          break;
        }
      }
      if (todo == null) return;
      BuildContext ctx = FlyNavigatorPageState.navigatorKey.currentContext;
      if (ctx == null) return;
      await showFlyModalBottomSheet(
        context: ctx,
        isScrollControlled: false,
        backgroundColor: Theme.of(ctx).cardColor.withOpacity(1),
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(borderRadiusValue)),
        builder: (BuildContext context) {
          return TodoAddView(todo: todo);
        },
      );
    } catch (e) {
      debugPrint('通知点击处理失败:' + e.toString());
    }
    return;
  }

  ///重新调度所有待办提醒(先清空再逐个安排)
  static Future<void> rescheduleAll() async {
    if (!_inited) return;
    try {
      await _plugin.cancelAll();
      for (var todo in Global.todoList) {
        if (todo.done || todo.remindTime == null) continue;
        if (!todo.remindTime.isAfter(DateTime.now())) continue;
        DateTime fireAt = adjustForDnd(todo.remindTime);
        await schedule(todo.id % 2147483647, '矿小助·待办提醒', todo.title,
            fireAt, todo.id.toString());
      }
    } catch (e) {
      debugPrint('TodoNotify调度失败:' + e.toString());
    }
  }

  ///安排一条系统通知
  static Future<void> schedule(int id, String title, String body,
      DateTime dateTime, String payload) async {
    try {
      if (!_inited) return;
      await _plugin.zonedSchedule(
          id,
          title,
          body,
          tz.TZDateTime.from(dateTime, tz.local),
          NotificationDetails(
              android: AndroidNotificationDetails('todo_channel', '待办提醒',
                  channelDescription: '待办事项的定时提醒',
                  importance: Importance.max,
                  priority: Priority.high),
              iOS: IOSNotificationDetails()),
          androidAllowWhileIdle: true,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
          payload: payload);
    } catch (e) {
      debugPrint('TodoNotify安排失败:' + e.toString());
    }
  }

  ///应用内提醒兜底检查：提醒时间已过但未提示的待办立即提示
  ///仅在启动与回到前台时调用(不做后台轮询)
  static void checkDueReminders() {
    if (TodoData.slackToday()) return;//摆烂日不催促
    bool changed = false;
    DateTime now = DateTime.now();
    bool dndNow = inDnd(now);
    for (var todo in Global.todoList) {
      if (todo.done || todo.remindTime == null || todo.reminded) continue;
      if (todo.remindTime.isBefore(now) &&
          now.difference(todo.remindTime).inHours < 24) {
        if (dndNow) continue;//勿扰期不提示也不标记，退出勿扰后再提示
        todo.reminded = true;
        changed = true;
        showToast('待办提醒：' + todo.title);
      }
    }
    if (changed) TodoData.saveAll(Global.todoList);
  }
}
