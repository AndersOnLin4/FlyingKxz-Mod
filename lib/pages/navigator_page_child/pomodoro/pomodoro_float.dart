// Copyright (c) 2026 AndersOnLin4-Design. Licensed under the MIT License.
// See LICENSE-MIT in the repository root for details.

//番茄悬浮球：专注进行时显示剩余时间，点击回到全屏，长按暂停
import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flying_kxz/flying_ui_kit/Text/text.dart';
import 'package:flying_kxz/pages/navigator_page.dart';
import 'package:flying_kxz/pages/navigator_page_child/pomodoro/pomodoro_engine.dart';
import 'package:flying_kxz/pages/navigator_page_child/pomodoro/pomodoro_focus_page.dart';

class PomodoroFloat {
  static bool visible = false;

  static void show() {
    visible = true;
    PomodoroFloatOverlay.overlayKey.currentState?.setState(() {});
  }

  static void hide() {
    visible = false;
    PomodoroFloatOverlay.overlayKey.currentState?.setState(() {});
  }
}

class PomodoroFloatOverlay extends StatefulWidget {
  static final GlobalKey<PomodoroFloatOverlayState> overlayKey =
      GlobalKey<PomodoroFloatOverlayState>();

  @override
  PomodoroFloatOverlayState createState() => PomodoroFloatOverlayState();
}

class PomodoroFloatOverlayState extends State<PomodoroFloatOverlay> {
  Timer _timer;
  Offset _pos = Offset(16, 300);
  bool _dragging = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    var engine = PomodoroEngine.instance;
    if (!PomodoroFloat.visible) return SizedBox.shrink();
    //仅完全空闲/全部完成时隐藏(暂停中保持显示，保证随时可回全屏)
    if (engine.isIdle || engine.allFinished) {
      if (PomodoroFloat.visible) {
        PomodoroFloat.hide();
      }
      return SizedBox.shrink();
    }
    String text = engine.formatRemain();
    return Positioned(
      left: _pos.dx,
      top: _pos.dy,
      child: GestureDetector(
        onPanUpdate: (d) {
          setState(() => _pos = _pos + d.delta);
        },
        onPanEnd: (_) {
          //贴边
          var mq = MediaQuery.of(context).size;
          setState(() {
            _pos = _pos.dx < mq.width / 2
                ? Offset(8, _pos.dy.clamp(40, mq.height - 120))
                : Offset(mq.width - 76, _pos.dy.clamp(40, mq.height - 120));
          });
        },
        onTap: () {
          //单击：进入全屏(防重复进入)
          if (PomodoroFocusPage.isOpen) return;
          PomodoroFloat.hide(); //全屏期间收起悬浮球
          var ctx = FlyNavigatorPageState.navigatorKey.currentContext;
          if (ctx == null) return;
          Navigator.of(ctx).push(CupertinoPageRoute(
              builder: (_) => PomodoroFocusPage()));
        },
        onLongPress: () {
          //长按：暂停/继续
          engine.startOrPause();
        },
        child: Container(
          width: 72,
          height: 72,
          decoration: BoxDecoration(
              color: engine.inRest
                  ? Colors.deepOrangeAccent.withOpacity(0.85)
                  : Color(0xFF4FC3F7).withOpacity(0.85),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(color: Colors.black38, blurRadius: 8, offset: Offset(0, 3)),
              ]),
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                FlyText.main40(text,
                    fontWeight: FontWeight.bold, color: Colors.white),
                FlyText.mini25('点开全屏', color: Colors.white70),
              ],
            ),
          ),
        ),
      ),
    );
  }
}