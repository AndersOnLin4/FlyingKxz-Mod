// Copyright (c) 2026 AndersOnLin4-Design. Licensed under the MIT License.
// See LICENSE-MIT in the repository root for details.

import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';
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
  int extraCount;//周期内"提前做"次数(可撤销)
  int extendCount;//累计延期次数(仅用户手动延期)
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
    this.extraCount = 0,
    this.extendCount = 0,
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

///完成待办：周期待办同样标记完成(收纳显示"今天/本周/本月已完成")
  ///跨周期后由 resetIfPeriodOver 自动回到待办状态
  void finish() {
    done = true;
    doneTime = DateTime.now();
    reminded = false;
  }

  //取消完成
  void unfinish() {
    done = false;
    doneTime = null;
    reminded = false;
  }

  //===== 周期状态 =====
  //当前周期起点(日=今日0点 周=本周一 月=本月1号)
  DateTime periodStart() {
    var now = DateTime.now();
    switch (repeatType) {
      case 2:
        DateTime weekStart = now.subtract(Duration(days: now.weekday - 1));
        return DateTime(weekStart.year, weekStart.month, weekStart.day);
      case 3:
        return DateTime(now.year, now.month, 1);
      default:
        return DateTime(now.year, now.month, now.day);
    }
  }

  //是否在当前周期内完成
  bool get doneInCurrentPeriod =>
      done && doneTime != null && !doneTime.isBefore(periodStart());

  //完成状态文案
  String periodDoneText() {
    if (repeatType == 2) return '本周已完成~';
    if (repeatType == 3) return '本月已完成~';
    return '今天已完成~';
  }

  //跨周期自动复位(保留doneTime供足迹/日志追溯)
  void resetIfPeriodOver() {
    if (done && !doneInCurrentPeriod) {
      done = false;
      extraCount = 0;
      reminded = false;
    }
  }

  //类型名: 0一次性 1每天 2每周 3每月
  static String typeName(int rt) {
    if (rt == 1) return '日';
    if (rt == 2) return '周';
    if (rt == 3) return '月';
    return '';
  }

  //===== 完成日志(供足迹追溯/Excel导出) =====
  static List<Map<String, dynamic>> logList() {
    String s = Prefs.todoLog;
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

  //记录一次完成(上限5000条，防膨胀)
  //act: 0完成 1延期；id用于撤销时精确移除
  static void logCompletion(TodoData t) {
    _logAdd({
      'id': t.id,
      'act': 0,
      'title': t.title ?? '',
      'type': t.repeatType ?? 0,
      'pri': t.priority ?? 0,
    });
  }

  //记录一次手动延期
  static void logExtend(TodoData t) {
    _logAdd({
      'id': t.id,
      'act': 1,
      'title': t.title ?? '',
      'type': t.repeatType ?? 0,
      'pri': t.priority ?? 0,
    });
  }

  static void _logAdd(Map<String, dynamic> entry) {
    var list = logList();
    list.add({
      't': DateTime.now().toIso8601String(),
      ...entry,
    });
    while (list.length > 5000) {
      list.removeAt(0);
    }
    Prefs.todoLog = jsonEncode(list);
  }

  //撤销：移除该待办最近的一条日志
  static void removeLastLog(int todoId) {
    var list = logList();
    for (int i = list.length - 1; i >= 0; i--) {
      if (list[i]['id'] == todoId) {
        list.removeAt(i);
        break;
      }
    }
    Prefs.todoLog = jsonEncode(list);
  }

  //周期任务累计计数(撤销时减)
  static void countCompletion(TodoData t) {
    _countByType(t.repeatType, 1);
  }

  static void unCountCompletion(TodoData t) {
    _countByType(t.repeatType, -1);
  }

  static void _countByType(int rt, int delta) {
    if (rt == 1) {
      Prefs.todoDailyCnt = (Prefs.todoDailyCnt + delta).clamp(0, 999999).toInt();
    } else if (rt == 2) {
      Prefs.todoWeeklyCnt = (Prefs.todoWeeklyCnt + delta).clamp(0, 999999).toInt();
    } else if (rt == 3) {
      Prefs.todoMonthlyCnt = (Prefs.todoMonthlyCnt + delta).clamp(0, 999999).toInt();
    }
  }

  ///导出Excel可打开的CSV(UTF-8 BOM)：周期明细+非周期明细+每日汇总+模板区
  ///[dir]为空时导出到应用文档目录；返回文件路径
  static Future<String> exportLog([Directory dir]) async {
    Directory d = dir ?? await getApplicationDocumentsDirectory();
    var n = DateTime.now();
    String two(int x) => x < 10 ? '0' + x.toString() : x.toString();
    String name =
        '待办日志_${n.year}${two(n.month)}${two(n.day)}_${two(n.hour)}${two(n.minute)}.csv';
    File f = File('${d.path}/$name');
    var sb = StringBuffer();
    sb.write('\uFEFF'); //BOM：Excel中文不乱码
    String esc(String s) =>
        (s ?? '').toString().replaceAll(',', '，').replaceAll('"', '“');
    String priName(int p) => ['无', '低', '中', '高'][p.clamp(0, 3)];
    String fmt(DateTime t) =>
        t == null ? '' : '${t.year}-${two(t.month)}-${two(t.day)} ${two(t.hour)}:${two(t.minute)}';

    //===== 周期任务明细 =====
    sb.writeln('=====周期任务明细=====');
    sb.writeln('名称,等级,周期,几号到几号,本月完成次数,提前做,延期次数,完成时间');
    for (var t in Global.todoList) {
      if (!t.repeating) continue;
      DateTime anchor = t.deadline ?? t.remindTime;
      DateTime ps = t.periodStart();
      DateTime pe = t.repeatType == 3
          ? DateTime(ps.year, ps.month + 1, 0)
          : (t.repeatType == 2
              ? ps.add(Duration(days: 6))
              : ps);
      //本月完成次数(从日志按id统计，act=0)
      int monthDone = 0;
      var now = DateTime.now();
      for (var e in logList()) {
        if (e['id'] != t.id || (e['act'] ?? 0) != 0) continue;
        DateTime lt = DateTime.tryParse((e['t'] ?? '').toString());
        if (lt != null && lt.year == now.year && lt.month == now.month) {
          monthDone++;
        }
      }
      sb.writeln('${esc(t.title)},${priName(t.priority)},${t.repeatType == 1 ? '每天' : (t.repeatType == 2 ? '每周' : '每月')},'
          '${anchor == null ? '' : '${two(anchor.month)}月${two(anchor.day)}日'},'
          '${two(ps.month)}月${two(ps.day)}日-${two(pe.month)}月${two(pe.day)}日,'
          '$monthDone,${t.extraCount},${t.extendCount},${t.doneTime == null ? '' : fmt(t.doneTime)}');
    }

    //===== 非周期任务明细 =====
    sb.writeln('=====非周期任务明细=====');
    sb.writeln('名称,等级,建立时间,延期次数,完成时间');
    for (var t in Global.todoList) {
      if (t.repeating) continue;
      sb.writeln('${esc(t.title)},${priName(t.priority)},'
          '${fmt(DateTime.fromMillisecondsSinceEpoch(t.id ?? DateTime.now().millisecondsSinceEpoch))},'
          '${t.extendCount},${t.doneTime == null ? '' : fmt(t.doneTime)}');
    }

    //===== 完成日志(按日期区分) =====
    sb.writeln('=====完成日志=====');
    sb.writeln('日期,时间,内容,类型,等级,行为');
    List<Map<String, dynamic>> list = logList();
    list.sort((a, b) =>
        (b['t'] as String).compareTo((a['t'] as String) ?? ''));
    Map<String, List<int>> daily = {}; //date -> [待办,日,周,月]
    for (var e in list) {
      DateTime t = DateTime.tryParse((e['t'] ?? '').toString());
      if (t == null) continue;
      String day = '${t.year}-${two(t.month)}-${two(t.day)}';
      String time = '${two(t.hour)}:${two(t.minute)}';
      int rt = (e['type'] ?? 0) as int;
      int act = (e['act'] ?? 0) as int;
      String type = rt == 0 ? '完成待办' : '完成${typeName(rt)}待办';
      String action = act == 1 ? '延期' : '完成';
      sb.writeln('$day,$time,${esc(e['title'])},$type,${priName((e['pri'] ?? 0) as int)},$action');
      if (act == 1) continue; //延期不计入完成汇总
      var c = daily[day];
      if (c == null) {
        c = [0, 0, 0, 0];
        daily[day] = c;
      }
      c[rt.clamp(0, 3)]++;
    }
    sb.writeln('=====每日汇总=====');
    sb.writeln('日期,完成待办,完成日待办,完成周待办,完成月待办');
    var days = daily.keys.toList()..sort((a, b) => b.compareTo(a));
    for (var day in days) {
      var c = daily[day];
      sb.writeln('$day,${c[0]},${c[1]},${c[2]},${c[3]}');
    }

    //===== 周期累计 =====
    sb.writeln('=====周期累计=====');
    sb.writeln('日任务累计,${Prefs.todoDailyCnt}');
    sb.writeln('周任务累计,${Prefs.todoWeeklyCnt}');
    sb.writeln('月任务累计,${Prefs.todoMonthlyCnt}');

    //===== 模板区 =====
    sb.writeln('=====待办模板(可复制粘贴导入)=====');
    sb.writeln('名称,等级,重复性,截止时间,提醒时间');
    for (var tp in templates()) {
      sb.writeln('${esc(tp['title'])},${priName((tp['priority'] ?? 0) as int)},'
          '${(tp['repeatType'] ?? 0) == 0 ? '不重复' : (tp['repeatType'] == 1 ? '每天' : (tp['repeatType'] == 2 ? '每周' : '每月'))},'
          '${tp['deadline'] == null ? '' : esc(tp['deadline'])},'
          '${tp['remindTime'] == null ? '' : esc(tp['remindTime'])}');
    }
    sb.writeln('=====导入模板格式说明=====');
    sb.writeln('名称,等级(无低中高),重复性(不重复/每天/每周/每月),截止时间(可选),提醒时间(可选)');
    await f.writeAsString(sb.toString(), encoding: utf8);
    return f.path;
  }

  //===== 模板导入(解析CSV文本) =====
  ///支持从导出的模板区复制粘贴导入；返回成功条数
  static int importTemplates(String csvText) {
    if (csvText == null || csvText.trim().isEmpty) return 0;
    List<Map<String, dynamic>> list = templates();
    int count = 0;
    for (var line in csvText.split('\n')) {
      String l = line.trim();
      if (l.isEmpty || l.startsWith('名称') || l.startsWith('==')) continue;
      var parts = l.split(',').map((s) => s.trim()).toList();
      if (parts.length < 2 || parts[0].isEmpty) continue;
      String title = parts[0].replaceAll('，', ',');
      int pri = ['无', '低', '中', '高'].indexOf(parts[1]);
      if (pri < 0) pri = 0;
      int rt = parts.length > 2
          ? (parts[2].contains('每天')
              ? 1
              : parts[2].contains('每周')
                  ? 2
                  : parts[2].contains('每月')
                      ? 3
                      : 0)
          : 0;
      String deadline = parts.length > 3 && parts[3].isNotEmpty && parts[3] != '未设置'
          ? parts[3].replaceAll('，', ',')
          : null;
      String remind = parts.length > 4 && parts[4].isNotEmpty && parts[4] != '未设置'
          ? parts[4].replaceAll('，', ',')
          : null;
      list.add({
        'title': title,
        'priority': pri,
        'repeatType': rt,
        'goalId': null,
        'deadline': deadline,
        'remindTime': remind,
      });
      count++;
    }
    Prefs.todoTemplates = jsonEncode(list);
    return count;
  }

  //整体延期N天(截止与提醒同步平移)
  void extendDays(int days) {
    if (deadline != null) deadline = deadline.add(Duration(days: days));
    if (remindTime != null) remindTime = remindTime.add(Duration(days: days));
    reminded = false;
  }
  //按周期推进一格。月周期锚定月末：1-31→2-28→3-31 不漂移；30号→2-28→3-30
  DateTime _addCycle(DateTime d) {
    switch (repeatType) {
      case 1:
        return d.add(Duration(days: 1));
      case 2:
        return d.add(Duration(days: 7));
      case 3:
        DateTime nextMonthFirst = DateTime(d.year, d.month + 1, 1);
        DateTime curMonthLast = DateTime(d.year, d.month + 1, 0);
        DateTime nextMonthLast =
            DateTime(nextMonthFirst.year, nextMonthFirst.month + 1, 0);
        int day = d.day;
        if (d.day == curMonthLast.day) {
          //月末锚点：始终落到下月最后一天
          return DateTime(nextMonthFirst.year, nextMonthFirst.month,
              nextMonthLast.day, d.hour, d.minute);
        }
        if (day > nextMonthLast.day) day = nextMonthLast.day;
        return DateTime(
            nextMonthFirst.year, nextMonthFirst.month, day, d.hour, d.minute);
      default:
        return d;
    }
  }

  //从锚点顺延到未来：至少推进一个周期，错过的周期连续跳过
  //guard上限4万：每日任务极端过去锚点(2000年)约需1万次，远小于上限
  DateTime futureAnchor(DateTime base) {
    if (repeatType == null || repeatType <= 0) return base;
    DateTime next = base;
    int guard = 0;
    do {
      next = _addCycle(next);
      guard++;
    } while (!next.isAfter(DateTime.now()) && guard < 40000);
return next;
  }

///启动补生成策略：
  ///周期任务因关机/杀后台错过触发时间时——
  ///开关关闭：静默顺延到最近一个未来周期(不堆积过期)
  ///开关开启：保留错过的当前实例为"已过期"，供回顾
  ///无时间锚点的周期任务无法补生成(保持原样)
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
        //顺延到最近一个未来周期(保持提醒与截止的间隔)
        DateTime next = todo.futureAnchor(anchor);
        if (todo.remindTime != null) todo.remindTime = next;
        if (todo.deadline != null) {
          Duration gap = todo.deadline.difference(anchor);
          todo.deadline = next.add(gap);
        }
        todo.reminded = false;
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

//保存模板(剔除状态类字段，含截止/提醒)
  static void saveTemplate(TodoData t) {
    var list = templates();
    list.add({
      'title': t.title,
      'priority': t.priority,
      'repeatType': t.repeatType,
      'goalId': t.goalId,
      'deadline': t.deadline == null ? null : t.deadline.toIso8601String(),
      'remindTime': t.remindTime == null ? null : t.remindTime.toIso8601String(),
    });
    Prefs.todoTemplates = jsonEncode(list);
  }

  static void deleteTemplate(int index) {
    var list = templates();
    if (index < 0 || index >= list.length) return;
    list.removeAt(index);
    Prefs.todoTemplates = jsonEncode(list);
  }

//控制已完成实例数量，防止长期使用数据膨胀(保留最近keep条)
  static void pruneDone([int keep = 200]) {
    List<TodoData> done = Global.todoList.where((t) => t.done).toList();
    if (done.length <= keep) return;
    done.sort((a, b) {
      DateTime ta = a.doneTime ?? DateTime(1970);
      DateTime tb = b.doneTime ?? DateTime(1970);
      return tb.compareTo(ta);
    });
    for (int i = keep; i < done.length; i++) {
      Global.todoList.remove(done[i]);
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
goalId: item['goalId'],
          extraCount: item['extraCount'] ?? 0,
          extendCount: item['extendCount'] ?? 0));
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
    map['extraCount'] = extraCount ?? 0;
    map['extendCount'] = extendCount ?? 0;
    return map;
  }

  //保存到本地
  static void saveAll(List<TodoData> list) {
    Global.todoList = list;
    Prefs.todoData = TodoData.todoJsonEncode(list);
  }
}
