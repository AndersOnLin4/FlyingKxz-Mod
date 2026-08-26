// Copyright (c) 2026 AndersOnLin4-Design. Licensed under the MIT License.
// See LICENSE-MIT in the repository root for details.

import 'dart:convert';

import 'package:flying_kxz/Model/global.dart';
import 'package:flying_kxz/Model/prefs.dart';

/// 待办数据模型
/// priority : 等级 0无 1低 2中 3高
/// repeatType : 周期 0不重复 1每天 2每周 3每月
/// remindTime/deadline : ISO8601字符串存储，null表示未设置
class TodoData {
  int id;//唯一标识(创建时间戳)
  String title;//待办内容
  int priority;//等级
  DateTime remindTime;//提醒时间
  DateTime deadline;//截止时间
  int repeatType;//周期性提醒类型
  bool reminded;//应用内提醒是否已触发
  bool done;//是否完成
  DateTime doneTime;//完成时间
  int goalId;//关联的目标id(可空)
  TodoData({
    this.id,
    this.title,
    this.priority = 0,
    this.remindTime,
    this.deadline,
    this.repeatType = 0,
    this.reminded = false,
    this.done = false,
    this.doneTime,
    this.goalId,
  }) {
    id = id ?? DateTime.now().millisecondsSinceEpoch;
    title = title ?? '';
    if (done && doneTime == null) doneTime = DateTime.now();
  }
  //等级名
  static List<String> get priorityNames => ['无', '低', '中', '高'];
  //周期名
  static List<String> get repeatNames => ['不重复', '每天', '每周', '每月'];

  //是否已过期(未完成且超过截止时间)
  bool get overdue =>
      !done && deadline != null && deadline.isBefore(DateTime.now());
  //是否周期性待办
  bool get repeating => repeatType != null && repeatType > 0;

  ///完成待办：周期性待办自动顺延到下一周期
  void finish() {
    if (repeating) {
      _shiftToNext();
      reminded = false;
      done = false;
    } else {
      done = true;
      doneTime = DateTime.now();
    }
  }

  //取消完成
  void unfinish() {
    done = false;
    doneTime = null;
    reminded = false;
  }

  //整体延期N天(截止与提醒同步平移)
  void extendDays(int days) {
    if (deadline != null) deadline = deadline.add(Duration(days: days));
    if (remindTime != null) remindTime = remindTime.add(Duration(days: days));
    reminded = false;
  }

  ///启动补生成策略：
  ///周期任务因关机/杀后台错过触发时间时——
  ///开关关闭：静默顺延到最近一个未来周期(不堆积过期)
  ///开关开启：保留错过的当前实例为"已过期"，供回顾
  static void catchUpMissed() {
    bool genMissed = Prefs.catchUpRepeat ?? false;
    for (var todo in Global.todoList) {
      if (todo.done || !todo.repeating) continue;
      DateTime anchor = todo.deadline ?? todo.remindTime;
      if (anchor == null || !anchor.isBefore(DateTime.now())) continue;
      if (genMissed) {
        //保留过期实例，仅确保提醒标记复位以便提示
        todo.reminded = false;
      } else {
        int guard = 0;
        DateTime cur = todo.deadline ?? todo.remindTime;
        while (cur.isBefore(DateTime.now()) && guard < 400) {
          todo._shiftToNext();
          guard++;
          DateTime next = todo.deadline ?? todo.remindTime;
          if (next == null || !next.isAfter(cur)) break;
          cur = next;
        }
        if (todo.remindTime != null && todo.remindTime.isAfter(DateTime.now())) {
          todo.reminded = false;
        }
      }
    }
    TodoData.saveAll(Global.todoList);
  }

  //===== 摆烂模式 =====
  //今天是否处于摆烂模式
  static bool slackToday() {
    String d = Prefs.slackDate;
    if (d == null || d.isEmpty) return false;
    var n = DateTime.now();
    String two(int x) => x < 10 ? '0' + x.toString() : x.toString();
    return d == '${n.year}-${two(n.month)}-${two(n.day)}';
  }

  static void setSlackToday(bool on) {
    if (on) {
      var n = DateTime.now();
      String two(int x) => x < 10 ? '0' + x.toString() : x.toString();
      Prefs.slackDate = '${n.year}-${two(n.month)}-${two(n.day)}';
    } else {
      Prefs.slackDate = '';
    }
  }

  ///第二天自动解除：摆烂日过后，全部未完成待办顺延一天
  ///在启动时调用
  static void processSlackExpiry() {
    String d = Prefs.slackDate;
    if (d == null || d.isEmpty) return;
    if (slackToday()) return;//仍是摆烂日
    //已过摆烂日 → 解除并整体顺延一天
    for (var todo in Global.todoList) {
      if (todo.done || todo.repeating) continue;
      todo.extendDays(1);
    }
    Prefs.slackDate = '';
    TodoData.saveAll(Global.todoList);
  }

  //===== 待办模板 =====
  static List<Map<String, dynamic>> templates() {
    String s = Prefs.todoTemplates;
    if (s == null || s.isEmpty) return [];
    try {
      List<dynamic> l = jsonDecode(s);
      List<Map<String, dynamic>> result = [];
      for (var item in l) {
        if (item is Map) result.add(Map<String, dynamic>.from(item));
      }
      return result;
    } catch (e) {
      return [];
    }
  }

  //保存模板(剔除状态类字段)
  static void saveTemplate(TodoData t) {
    var list = templates();
    list.add({
      'title': t.title,
      'priority': t.priority,
      'repeatType': t.repeatType,
      'goalId': t.goalId,
    });
    Prefs.todoTemplates = jsonEncode(list);
  }

  static void deleteTemplate(int index) {
    var list = templates();
    if (index < 0 || index >= list.length) return;
    list.removeAt(index);
    Prefs.todoTemplates = jsonEncode(list);
  }

  //按周期顺延提醒与截止时间
  void _shiftToNext() {
    DateTime base = remindTime ?? deadline ?? DateTime.now();
    DateTime next = base;
    while (!next.isAfter(DateTime.now())) {
      switch (repeatType) {
        case 1:
          next = next.add(Duration(days: 1));
          break;
        case 2:
          next = next.add(Duration(days: 7));
          break;
        case 3:
          next = DateTime(next.year, next.month + 1, next.day,
              next.hour, next.minute);
          break;
        default:
          return;
      }
    }
    if (remindTime != null) remindTime = next;
    if (deadline != null) {
      Duration gap = deadline.difference(base);
      deadline = next.add(gap);
    }
  }

  static String todoJsonEncode(List<TodoData> list) {
    var l = [];
    for (var item in list) {
      l.add(item.toJson());
    }
    return jsonEncode(l);
  }

  static List<TodoData> todoJsonDecode(String prefs) {
    List<dynamic> list = jsonDecode(prefs);
    List<TodoData> result = [];
    for (var item in list) {
      result.add(new TodoData(
          id: item['id'],
          title: item['title'],
          priority: item['priority'] ?? 0,
          remindTime:
              item['remindTime'] == null ? null : DateTime.parse(item['remindTime']),
          deadline:
              item['deadline'] == null ? null : DateTime.parse(item['deadline']),
          repeatType: item['repeatType'] ?? 0,
          reminded: item['reminded'] ?? false,
          done: item['done'] ?? false,
          doneTime:
              item['doneTime'] == null ? null : DateTime.parse(item['doneTime']),
          goalId: item['goalId']));
    }
    return result;
  }

  Map<String, dynamic> toJson() {
    var map = <String, dynamic>{};
    map['id'] = id;
    map['title'] = title;
    map['priority'] = priority;
    map['remindTime'] = remindTime?.toIso8601String();
    map['deadline'] = deadline?.toIso8601String();
    map['repeatType'] = repeatType;
    map['reminded'] = reminded;
    map['done'] = done;
    map['doneTime'] = doneTime?.toIso8601String();
    map['goalId'] = goalId;
    return map;
  }

  //保存到本地
  static void saveAll(List<TodoData> list) {
    Global.todoList = list;
    Prefs.todoData = TodoData.todoJsonEncode(list);
  }
}
