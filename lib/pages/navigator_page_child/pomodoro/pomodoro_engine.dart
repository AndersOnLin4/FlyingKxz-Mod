// Copyright (c) 2026 AndersOnLin4-Design. Licensed under the MIT License.
// See LICENSE-MIT in the repository root for details.

//番茄钟全局引擎
//发现页内嵌卡片与番茄详情页共享同一状态与计时器
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flying_kxz/Model/prefs.dart';
import 'package:flying_kxz/flying_ui_kit/toast.dart';
import 'package:flying_kxz/pages/navigator_page_child/pomodoro/pomodoro_data.dart';
import 'package:flying_kxz/pages/navigator_page_child/achievement/achievement_service.dart';
import 'package:flying_kxz/pages/navigator_page_child/pomodoro/pomodoro_ringer.dart';
import 'package:wakelock/wakelock.dart';

class PomodoroEngine extends ChangeNotifier {
  static PomodoroEngine _instance;
  static PomodoroEngine get instance =>
      _instance == null ? (_instance = PomodoroEngine._internal()) : _instance;
  PomodoroEngine._internal();

  static bool toastEnabled = true; //测试环境可关闭(BotToast未初始化会异步抛错)

  void _toast(String s) {
    if (!toastEnabled) return;
    try {
      showToast(s);
    } catch (e) {}
  }

  Timer _timer;
  int remainSeconds;
  int totalSeconds;
  bool running = false;
  bool inRest = false;//是否处于休息阶段
  int doneRounds = 0;//本轮序列已完成的专注数
  String currentTag = '';//本次专注标签
  String currentTask = '';//绑定的待办标题

  //配置(持久化)
  int get workMinutes {
    int v = PomodoroData.focusMinutes;
    return (v == null || v <= 0) ? 25 : v;
  }
  int get restMinutes {
    int v = Prefs.pomodoroRestMin;
    return (v == null || v <= 0) ? 5 : v;
  }
  int get rounds {
    int v = Prefs.pomodoroRounds;
    return (v == null || v <= 0) ? 4 : v;
  }

  //状态判定
  bool get isIdle => !running && !inRest && remainSeconds == totalSeconds;
  bool get allFinished =>
      doneRounds >= rounds && !running && !inRest;

  String formatRemain() {
    int s = remainSeconds ?? workMinutes * 60;
    String two(int x) => x < 10 ? '0' + x.toString() : x.toString();
    return '${two(s ~/ 60)}:${two(s % 60)}';
  }

  double percent() {
    if (totalSeconds == null || totalSeconds <= 0) return 0;
    double p = 1 - (remainSeconds ?? totalSeconds) / totalSeconds;
    if (p < 0) p = 0;
    if (p > 1) p = 1;
    return p;
  }

  void _resetIdle() {
    inRest = false;
    running = false;
    totalSeconds = workMinutes * 60;
    remainSeconds = totalSeconds;
    notifyListeners();
  }

  void _startTimer() {
    running = true;
    _timer?.cancel();
    _timer = Timer.periodic(Duration(seconds: 1), _tick);
  }

//初始化懒加载：支持进程被杀后按墙钟时间恢复
  void ensureInit() {
    if (remainSeconds != null) return;
    int endEpoch = Prefs.pomodoroPhaseEnd ?? 0;
    bool wasRest = Prefs.pomodoroPhaseRest ?? false;
    doneRounds = Prefs.pomodoroRoundsDone ?? 0;
    //恢复标签/绑定(持久化，杀进程不丢)
    currentTag = Prefs.pomodoroTag ?? '';
    currentTask = Prefs.pomodoroTask ?? '';
    if (endEpoch <= 0) {
      _resetIdle();
      return;
    }
    //恢复到最近一次记录的阶段
    inRest = wasRest;
    totalSeconds = inRest ? restMinutes * 60 : workMinutes * 60;
    int nowSec = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    if (endEpoch > nowSec) {
      //阶段尚未结束：恢复剩余时间并继续计时
      remainSeconds = endEpoch - nowSec;
      _startTimer();
      _applyWakelock();
      return;
    }
    //阶段已错过结束点
    if (!inRest) {
      //专注阶段被错过：照常计入统计
      PomodoroData.addSession(totalSeconds ~/ 60,
          tag: currentTag, todoTitle: currentTask);
      try {
        AchievementService.checkAll();
      } catch (e) {}
    }
    if (inRest || doneRounds + 1 >= rounds) {
      //错过的是休息或已完成全部轮次 → 回到待开始
      if (!inRest) doneRounds = 0;
      _resetIdle();
    } else {
      //错过的休息直接跳过，进入下一轮专注(暂停等待用户确认)
      inRest = false;
      running = false;
      totalSeconds = workMinutes * 60;
      remainSeconds = totalSeconds;
      _persistPhase();
      notifyListeners();
    }
  }

  //按墙钟校正剩余时间(前台恢复时调用，修复Timer被系统挂起的漂移)
  void syncWithWallClock() {
    ensureInit();
    if (!running || remainSeconds == null) return;
    int endEpoch = Prefs.pomodoroPhaseEnd ?? 0;
    if (endEpoch <= 0) return;
    int nowSec = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    int diff = endEpoch - nowSec;
    if (diff <= 0) {
      //阶段实际已结束但计时器没走完 → 直接结算
      _finishPhase();
    } else if (diff < (remainSeconds ?? 0) - 1) {
      remainSeconds = diff;
      _persistPhase();
      notifyListeners();
    }
  }

  //阶段结束结算(_tick与syncWithWallClock共用)
  void _finishPhase() {
    _timer?.cancel();
    _timer = null;
    running = false;
    //结束铃声提示
    try { PomodoroRinger.play(); } catch (e) {}
    try {
      HapticFeedback.vibrate();
    } catch (e) {}
    if (!inRest) {
      PomodoroData.addSession(totalSeconds ~/ 60,
          tag: currentTag, todoTitle: currentTask);
      doneRounds++;
      try { AchievementService.checkAll(); } catch (e) {}
      if (doneRounds >= rounds) {
        _toast('太棒了！已完成' + rounds.toString() + '轮专注');
        doneRounds = 0;
        _resetIdle();
        _persistPhase();
        _applyWakelock();
        return;
      }
      _toast('第' + doneRounds.toString() + '轮完成，自动休息~');
      inRest = true;
      totalSeconds = restMinutes * 60;
      remainSeconds = totalSeconds;
      _persistPhase();
      _startTimer();//自动轮：休息结束自动开始下一轮
    } else {
      _toast('休息结束，继续加油！');
      inRest = false;
      totalSeconds = workMinutes * 60;
      remainSeconds = totalSeconds;
      _persistPhase();
      _startTimer();
    }
    notifyListeners();
  }

//持久化当前阶段结束时间(供进程重启恢复)
  void _persistPhase() {
    int end = DateTime.now().millisecondsSinceEpoch ~/ 1000 +
        (remainSeconds ?? 0);
    Prefs.pomodoroPhaseEnd =
        running ? end : 0;
    Prefs.pomodoroPhaseRest = inRest;
    Prefs.pomodoroRoundsDone = doneRounds;
    Prefs.pomodoroTag = currentTag ?? '';
    Prefs.pomodoroTask = currentTask ?? '';
  }

  void _applyWakelock() {
    try {
      if (running) {
        Wakelock.enable();
      } else {
        Wakelock.disable();
      }
    } catch (e) {}
  }

//测试专用：取消定时器且不产生副作用
  @visibleForTesting
  void cancelTimerForTest() {
    _timer?.cancel();
    _timer = null;
  }

//开始/暂停
  void startOrPause() {
    ensureInit();
    if (allFinished) doneRounds = 0;
    if (running) {
      running = false;
      _timer?.cancel();
    } else {
      _startTimer();
      //专注开始播放铃声(休息阶段不响)
      if (!inRest) {
        try { PomodoroRinger.play(); } catch (e) {}
      }
    }
    _persistPhase();
    _applyWakelock();
    notifyListeners();
  }

  //放弃当前阶段并复位(中断也计入累计)
  void abandon() {
    _timer?.cancel();
    _timer = null;
    //如果正在专注中(含暂停态)，把已专注时长计入统计
    if (!inRest && totalSeconds != null && remainSeconds != null) {
      int elapsedSec = totalSeconds - remainSeconds;
      if (elapsedSec > 60) {
        //专注超过1分钟才计入
        PomodoroData.addSession(elapsedSec ~/ 60,
            tag: currentTag, todoTitle: currentTask, interrupted: true);
      }
    }
    doneRounds = 0;
    inRest = false;
    running = false;
    totalSeconds = workMinutes * 60;
    remainSeconds = totalSeconds;
    _persistPhase();
    _applyWakelock();
    notifyListeners();
  }

  //跳过当前休息/阶段
  void skipPhase() {
    if (!inRest) return;
    inRest = false;
    totalSeconds = workMinutes * 60;
    remainSeconds = totalSeconds;
    running = true;
    _startTimer();
    notifyListeners();
  }

void chooseWork(int minutes) {
    if (running || inRest) return;
    if (minutes == workMinutes && isIdle) return;
    //暂停中已开始计时的阶段不允许换时长(避免吞掉已专注时间)
    if (totalSeconds != null && remainSeconds != null &&
        remainSeconds < totalSeconds) {
      return;
    }
    PomodoroData.focusMinutes = minutes;
    doneRounds = 0;
    totalSeconds = minutes * 60;
    remainSeconds = totalSeconds;
    notifyListeners();
  }

  void chooseRest(int minutes) {
    if (minutes < 1) return;
    Prefs.pomodoroRestMin = minutes;
    if (inRest) {
      totalSeconds = minutes * 60;
      if (remainSeconds > totalSeconds) remainSeconds = totalSeconds;
    }
    notifyListeners();
  }

  void chooseRounds(int n) {
    if (n < 1) return;
    Prefs.pomodoroRounds = n;
    if (doneRounds > n) doneRounds = n;
    notifyListeners();
  }

//选择专注标签(计时中锁定)
  void chooseTag(String tag) {
    if (running || inRest) return;
    currentTag = tag == currentTag ? '' : tag;
    notifyListeners();
  }

  //绑定待办任务
  void chooseTask(String title) {
    currentTask = title;
    notifyListeners();
  }

  void clearTask() {
    currentTask = '';
    notifyListeners();
  }

void _tick(Timer t) {
    if (!running) return;
    if (remainSeconds > 0) {
      remainSeconds--;
      if (remainSeconds % 5 == 0) _persistPhase();
      notifyListeners();
      return;
    }
    //本阶段结束
    _finishPhase();
  }
}
