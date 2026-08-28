// Copyright (c) 2026 AndersOnLin4-Design. Licensed under the MIT License.
// See LICENSE-MIT in the repository root for details.

import 'dart:convert';

import 'package:flying_kxz/Model/prefs.dart';

///番茄钟累计数据(本地持久化)
class PomodoroData {
  //单次专注时长
  static int get focusMinutes {
    int v = Prefs.pomodoroFocusMin;
    return (v == null || v <= 0) ? 25 : v;
  }
  static set focusMinutes(int v) => Prefs.pomodoroFocusMin = v;

  static int get totalCount => Prefs.pomodoroTotalCnt ?? 0;
  static int get totalMinutes => Prefs.pomodoroTotalMin ?? 0;

  static Map<String, dynamic> _daily() {
    String s = Prefs.pomodoroDaily;
    if (s == null || s.isEmpty) return {};
    try {
      return jsonDecode(s);
    } catch (e) {
      return {};
    }
  }
  static void _saveDaily(Map m) => Prefs.pomodoroDaily = jsonEncode(m);

  static String _todayKey() {
    var n = DateTime.now();
    String two(int x) => x < 10 ? '0' + x.toString() : x.toString();
    return '${n.year}-${two(n.month)}-${two(n.day)}';
  }

  static int todayCount() {
    var t = _daily()[_todayKey()];
    if (t == null) return 0;
    return t['c'] ?? 0;
  }

  static int todayMinutes() {
    var t = _daily()[_todayKey()];
    if (t == null) return 0;
    return t['m'] ?? 0;
  }

  //===== 会话明细(用于看板/CSV) =====
  static List<Map<String, dynamic>> sessions() {
    String s = Prefs.pomodoroSessions;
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

  //完成一次专注(含标签与绑定任务)
  static void addSession(int minutes,
      {String tag = '', String todoTitle = '', bool interrupted = false}) {
    if (minutes <= 0) return;
    Prefs.pomodoroTotalCnt = totalCount + 1;
    Prefs.pomodoroTotalMin = totalMinutes + minutes;
    var d = _daily();
    String key = _todayKey();
    var t = d[key];
    if (t == null) t = {};
    t['c'] = (t['c'] ?? 0) + 1;
    t['m'] = (t['m'] ?? 0) + minutes;
    d[key] = t;
//只保留最近366天聚合(年看板/年导出可算)
    DateTime now = DateTime.now();
    List<String> staleKeys = [];
    d.forEach((k, v) {
      DateTime day = DateTime.tryParse(k);
      if (day != null && now.difference(day).inDays > 366) staleKeys.add(k);
    });
    for (var k in staleKeys) {
      d.remove(k);
    }
    _saveDaily(d);
    //明细记录(保留最近5000条，防溢出)
    var list = sessions();
    list.add({
      'd': key,
      'm': minutes,
      'tag': tag ?? '',
      'todo': todoTitle ?? '',
      'itr': interrupted,
    });
    while (list.length > 5000) {
      list.removeAt(0);
    }
    Prefs.pomodoroSessions = jsonEncode(list);
  }

  ///导出专注记录CSV(UTF-8 BOM，分年月日)：返回内容字符串
  static String exportCsv() {
    var list = sessions();
    list.sort((a, b) =>
        (b['d'] as String).compareTo((a['d'] as String) ?? ''));
    String two(int x) => x < 10 ? '0' + x.toString() : x.toString();
    String esc(String s) => (s ?? '').toString().replaceAll(',', '，').replaceAll('"', '“');
    var sb = StringBuffer();
    sb.write('\uFEFF');
    //年度汇总
    Map<int, List<int>> byYear = {};
    Map<String, List<int>> byMonth = {};
    Map<String, List<int>> byDayMap = {};
    for (var s in list) {
      DateTime d = DateTime.tryParse((s['d'] ?? '').toString());
      if (d == null) continue;
      int m = ((s['m'] ?? 0) as int);
      String yk = d.year.toString();
      String mk = '${d.year}-${two(d.month)}';
      String dk = (s['d'] ?? '').toString();
      (byYear[ d.year] ??= [0, 0])[0]++;
      (byYear[ d.year] ??= [0, 0])[1] += m;
      (byMonth[mk] ??= [0, 0])[0]++;
      (byMonth[mk] ??= [0, 0])[1] += m;
      (byDayMap[dk] ??= [0, 0])[0]++;
      (byDayMap[dk] ??= [0, 0])[1] += m;
    }
    sb.writeln('=====年度汇总=====');
    sb.writeln('年份,次数,分钟');
    byYear.forEach((k, v) => sb.writeln('$k,${v[0]},${v[1]}'));
    sb.writeln('=====月度汇总=====');
    sb.writeln('月份,次数,分钟');
    var months = byMonth.keys.toList()..sort((a, b) => b.compareTo(a));
    for (var k in months) {
      sb.writeln('$k,${byMonth[k][0]},${byMonth[k][1]}');
    }
    sb.writeln('=====每日汇总=====');
    sb.writeln('日期,次数,分钟');
    var days = byDayMap.keys.toList()..sort((a, b) => b.compareTo(a));
    for (var k in days) {
      sb.writeln('$k,${byDayMap[k][0]},${byDayMap[k][1]}');
    }
    sb.writeln('=====会话明细=====');
    sb.writeln('日期,分钟,标签,绑定任务,是否中断');
    for (var s in list) {
      sb.writeln('${s['d'] ?? ''},${(s['m'] ?? 0)},${esc(s['tag'])},${esc(s['todo'])},${(s['itr'] ?? false) ? '中断' : '完成'}');
    }
    return sb.toString();
  }
}
