// Copyright (c) 2026 AndersOnLin4-Design. Licensed under the MIT License.
// See LICENSE-MIT in the repository root for details.

//番茄钟应用外悬浮(系统级overlay，需悬浮窗权限)
import 'package:flutter/services.dart';
import 'package:flying_kxz/Model/prefs.dart';
import 'package:flying_kxz/pages/navigator_page_child/pomodoro/pomodoro_engine.dart';

class PomodoroOverlay {
  static const MethodChannel _ch = MethodChannel('pomodoro_overlay');
  static bool _showing = false;
  static bool _listening = false;
  static bool hintShown = false; //未授权提示只弹一次
  static bool _granted = false;

  //引擎tick时刷新悬浮文字(应用存活期间)
  static void init() {
    if (_listening) return;
    _listening = true;
    PomodoroEngine.instance.addListener(_onTick);
  }

  static void _onTick() {
    var e = PomodoroEngine.instance;
    //专注结束/放弃：自动收起悬浮
    if (_showing && (e.isIdle || e.allFinished)) {
      hide();
      return;
    }
    if (!_showing) return;
    try {
      _ch.invokeMethod('update', {'text': _text()});
    } catch (e) {}
  }

  static String _text() {
    var e = PomodoroEngine.instance;
    return '🍅 ${e.formatRemain()}${e.inRest ? ' 休息' : ''}';
  }

  static Future<bool> canShow() async {
    try {
      return await _ch.invokeMethod('checkPermission') == true;
    } catch (e) {
      return false;
    }
  }

  //跳转系统授权页(需前台调用)；返回是否已授权
  static Future<bool> requestPermission() async {
    try {
      bool ok = await canShow();
      if (ok) {
        _granted = true;
        return true;
      }
      await _ch.invokeMethod('requestPermission');
      return false;
    } catch (e) {
      return false;
    }
  }

  //开启悬浮(前台调用)：请求权限并立即显示
  static Future<void> start() async {
    try {
      if (!_granted) {
        _granted = await canShow();
        if (!_granted) {
          await _ch.invokeMethod('requestPermission');
          return; //未授权不显示
        }
      }
      await show();
    } catch (e) {}
  }

  static Future<void> show() async {
    if (_showing) return;
    if (!_granted) {
      _granted = await canShow();
      if (!_granted) return;
    }
    _showing = true;
    try {
      await _ch.invokeMethod('show', {'text': _text()});
    } catch (e) {}
  }

  static Future<void> hide() async {
    _showing = false;
    try {
      await _ch.invokeMethod('hide');
    } catch (e) {}
  }

  //后台时按模式显示(悬浮常显，此方法保留供外部调用)
  static Future<void> syncToBackground() async {
    var e = PomodoroEngine.instance;
    if ((Prefs.pomodoroMode ?? 2) != 2) return;
    if (e.isIdle || e.allFinished) return;
    await show();
  }
}