// Copyright (c) 2026 AndersOnLin4-Design. Licensed under the MIT License.
// See LICENSE-MIT in the repository root for details.

//任务成就系统(本地彩蛋)
//纯纪念性质：不加分数、不强制打卡、可在页内关闭解锁提醒
//未解锁的成就完全隐藏
import 'dart:convert';

import 'package:flying_kxz/Model/global.dart';
import 'package:flying_kxz/Model/prefs.dart';
import 'package:flying_kxz/flying_ui_kit/toast.dart';
import 'package:flying_kxz/pages/navigator_page_child/pomodoro/pomodoro_data.dart';

class AchievementDef {
  final String id;
  final String title;
  final String desc;
  final Function condition;
  const AchievementDef(this.id, this.title, this.desc, this.condition);
}

class AchievementService {
  static Map<String, dynamic> _store;//{'id':'解锁时间','__flags':{name:true}}
  static bool _loaded = false;

  static bool get enabled => Prefs.achievementsEnabled ?? true;

  static void _load() {
    if (_loaded) return;
    _store = {};
    String s = Prefs.achievements;
    if (s != null && s.isNotEmpty) {
      try {
        var raw = jsonDecode(s);
        if (raw is Map) {
          raw.forEach((k, v) => _store[k.toString()] = v);
        }
      } catch (e) {}
    }
    _loaded = true;
  }

  static void _save() {
    Prefs.achievements = jsonEncode(_store);
  }

  //已解锁成就id集合(不含内部键)
  static Map<String, dynamic> unlockedMap() {
    _load();
    Map<String, dynamic> m = {};
    _store.forEach((k, v) {
      if (k != '__flags') m[k] = v;
    });
    return m;
  }

  static int unlockedCount() => unlockedMap().length;

  static bool isUnlocked(String id) {
    _load();
    return _store.containsKey(id);
  }

  static String unlockedAt(String id) {
    _load();
    return _store[id]?.toString() ?? '';
  }

  //===== 彩蛋布尔标记(一次性事件) =====
  static Map<String, bool> get flags {
    _load();
    var f = _store['__flags'];
    if (f is Map) return Map<String, bool>.from(f.map((k, v) => MapEntry(k.toString(), v == true)));
    return {};
  }

  static void setFlag(String name) {
    _load();
    var f = flags;
    f[name] = true;
    _store['__flags'] = f;
    _save();
  }

  static bool flag(String name) => flags[name] ?? false;

  ///全部成就定义(持续扩充，目标100+；当前30枚)
  static List<AchievementDef> get defs => [
        //—— 待办 ——
        AchievementDef('todo_first', '万事开头难', '完成第一个待办',
            () => doneTodos() >= 1),
        AchievementDef('todo_10', '小有成效', '累计完成10个待办',
            () => doneTodos() >= 10),
        AchievementDef('todo_50', '执行机器', '累计完成50个待办',
            () => doneTodos() >= 50),
        AchievementDef('todo_100', '百炼成钢', '累计完成100个待办',
            () => doneTodos() >= 100),
        AchievementDef('todo_day5', '今日事今日毕', '单日完成5个待办',
            () => dayDoneMax() >= 5),
        AchievementDef('todo_day10', '一口气全干完', '单日完成10个待办',
            () => dayDoneMax() >= 10),
        AchievementDef('todo_streak3', '三连击', '连续3天都有待办完成',
            () => doneStreak() >= 3),
        AchievementDef('todo_streak7', '七日不辍', '连续7天都有待办完成',
            () => doneStreak() >= 7),
        AchievementDef('repeat_first', '细水长流', '创建第一个周期待办',
            () => Global.todoList.any((t) => t.repeating)),
        AchievementDef('extend_used', '明天再说', '使用过一键延期',
            () => flag('extendUsed')),
        AchievementDef('template_used', '复制粘贴大师', '使用模板创建过待办',
            () => flag('templateUsed')),
        AchievementDef('slack_used', '今天不想努力了', '开启过一次摆烂模式',
            () => flag('slackUsed')),
        //—— 番茄 ——
        AchievementDef('pomo_first', '第一个番茄', '完成第一次专注',
            () => PomodoroData.totalCount >= 1),
        AchievementDef('pomo_10', '十连专注', '累计完成10个番茄',
            () => PomodoroData.totalCount >= 10),
        AchievementDef('pomo_50', '专注成瘾', '累计完成50个番茄',
            () => PomodoroData.totalCount >= 50),
        AchievementDef('pomo_min600', '十小时俱乐部', '累计专注满600分钟',
            () => PomodoroData.totalMinutes >= 600),
        AchievementDef('pomo_90', '深度沉浸', '单次专注达到90分钟',
            () => maxSessionMin() >= 90),
        AchievementDef('pomo_streak7', '七日心流', '连续7天都有专注记录',
            () => pomoStreak() >= 7),
        AchievementDef('pomo_night', '夜猫子专注', '在凌晨0-5点留下过专注记录',
            () => sessionsAny((s) {
                  var d = DateTime.tryParse((s['d'] ?? '').toString());
                  return d != null && d.hour >= 0 && d.hour < 5;
                })),
        //—— 目标 ——
        AchievementDef('goal_first', 'flag已立', '创建第一个目标',
            () => Global.goalList.isNotEmpty),
        AchievementDef('goal_semester', '学期大满贯', '完成第一个学期目标',
            () => Global.goalList.any((g) => g.done && g.type == 3)),
        AchievementDef('goal_bind', '目标驱动', '第一次把待办关联到目标',
            () => Global.todoList.any((t) => t.goalId != null)),
        AchievementDef('goal_archive', '断舍离', '归档过一个目标',
            () => Global.goalList.any((g) => g.archived)),
        //—— 工具/彩蛋 ——
        AchievementDef('backup_export', '有备无患', '导出过一次数据备份',
            () => flag('backupExported')),
        AchievementDef('room_first', '自习侦察兵', '收录第一间空教室',
            () => (Prefs.roomData ?? '').isNotEmpty),
        AchievementDef('course_import', '课表在手', '成功导入过课表',
            () => (Prefs.courseData ?? '').isNotEmpty),
        AchievementDef('custom_color', '调色盘', '设置过自定义主题色',
            () => flag('customColorUsed')),
        AchievementDef('oled_night', 'OLED护眼党', '开启过纯黑模式',
            () => flag('oledUsed')),
        AchievementDef('floatball', '呼之即来', '开启过悬浮快捷球',
            () => flag('floatBallUsed')),
        AchievementDef('timeline', '回望来路', '查看过学习足迹时间轴',
            () => flag('timelineViewed')),
      ];

  //===== 条件辅助 =====
  static int doneTodos() => Global.todoList.where((t) => t.done).length;

  static int dayDoneMax() {
    Map<String, int> perDay = {};
    for (var t in Global.todoList) {
      if (!t.done || t.doneTime == null) continue;
      String k = _key(t.doneTime);
      perDay[k] = (perDay[k] ?? 0) + 1;
    }
    int maxV = 0;
    perDay.forEach((k, v) {
      if (v > maxV) maxV = v;
    });
    return maxV;
  }

  static int doneStreak() =>
      _streak((dayKey) => Global.todoList.any((t) =>
          t.done && t.doneTime != null && _key(t.doneTime) == dayKey));

  static int pomoStreak() => _streak((dayKey) =>
      PomodoroData.sessions().any((s) => (s['d'] ?? '') == dayKey));

  //从今天往前数连续天数(今天未打则从昨天起算)
  static int _streak(bool Function(String dayKey) has) {
    int streak = 0;
    DateTime cur = DateTime.now();
    if (!has(_key(cur))) cur = cur.subtract(Duration(days: 1));
    while (has(_key(cur))) {
      streak++;
      cur = cur.subtract(Duration(days: 1));
    }
    return streak;
  }

  static String _key(DateTime d) {
    String two(int x) => x < 10 ? '0' + x.toString() : x.toString();
    return '${d.year}-${two(d.month)}-${two(d.day)}';
  }

  static int maxSessionMin() {
    int maxV = 0;
    for (var s in PomodoroData.sessions()) {
      int m = s['m'] ?? 0;
      if (m > maxV) maxV = m;
    }
    return maxV;
  }

  static bool sessionsAny(bool Function(dynamic s) test) {
    for (var s in PomodoroData.sessions()) {
      if (test(s)) return true;
    }
    return false;
  }

  ///检查并解锁，返回本次新解锁列表(开启提醒时逐个弹悬浮提示)
  static List<AchievementDef> checkAll() {
    _load();
    List<AchievementDef> fresh = [];
    for (var def in defs) {
      if (_store.containsKey(def.id)) continue;
      bool ok = false;
      try {
        ok = def.condition() == true;
      } catch (e) {
        ok = false;
      }
      if (ok) {
        _store[def.id] = DateTime.now().toIso8601String();
        fresh.add(def);
      }
    }
    if (fresh.isNotEmpty) {
      _save();
      if (enabled) {
        //合并为一条短提示，避免连续弹窗过久
        String names = fresh.map((d) => d.title).join('、');
        showToast('成就解锁：' + names, duration: 2);
      }
    }
    return fresh;
  }

  //标记一次性彩蛋并立即检查
  static void markFlagAndCheck(String name) {
    setFlag(name);
    checkAll();
  }
}
