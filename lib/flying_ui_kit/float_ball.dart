// Copyright (c) 2026 AndersOnLin4-Design. Licensed under the MIT License.
// See LICENSE-MIT in the repository root for details.

//全局悬浮快捷球
//开启后任意页面内可拖动，点击呼出磨砂快速添加待办；长按关闭
import 'package:flutter/material.dart';
import 'package:flying_kxz/Model/global.dart';
import 'package:flying_kxz/Model/prefs.dart';
import 'package:flying_kxz/flying_ui_kit/config.dart';
import 'package:flying_kxz/flying_ui_kit/my_bottom_sheet.dart';
import 'package:flying_kxz/flying_ui_kit/toast.dart';
import 'package:flying_kxz/pages/navigator_page.dart';
import 'package:flying_kxz/pages/navigator_page_child/achievement/achievement_service.dart';
import 'package:flying_kxz/pages/navigator_page_child/todo/todo_data.dart';
import 'package:flying_kxz/pages/navigator_page_child/todo/todo_notify.dart';

///悬浮球状态管理(在MyApp根Overlay挂载)
class FloatBallService {
  static VoidCallback onStateChanged;

  static bool get enabled => Prefs.floatBallEnabled ?? false;

  static void setEnabled(bool v) {
    Prefs.floatBallEnabled = v;
    if (v) {
      AchievementService.markFlagAndCheck('floatBallUsed');
    }
    if (onStateChanged != null) onStateChanged();
  }
}

class FloatBallOverlay extends StatefulWidget {
  @override
  _FloatBallOverlayState createState() => _FloatBallOverlayState();
}

class _FloatBallOverlayState extends State<FloatBallOverlay> {
  double _dx = 0, _dy = 0;

  @override
  void initState() {
    super.initState();
    FloatBallService.onStateChanged = () {
      if (mounted) setState(() {});
    };
  }

  @override
  Widget build(BuildContext context) {
    if (!FloatBallService.enabled) return SizedBox();
    var size = MediaQuery.of(context).size;
    Offset base = Offset(size.width - 90, size.height * 0.35);
    return Positioned(
      left: base.dx + _dx,
      top: base.dy + _dy,
      child: GestureDetector(
        onPanUpdate: (d) {
          setState(() {
            _dx += d.delta.dx;
            _dy += d.delta.dy;
            if (base.dx + _dx < 0) _dx = -base.dx;
            if (base.dx + _dx > size.width - 60) {
              _dx = size.width - 60 - base.dx;
            }
            if (base.dy + _dy < 80) _dy = 80 - base.dy;
            if (base.dy + _dy > size.height - 160) {
              _dy = size.height - 160 - base.dy;
            }
          });
        },
        onTap: () {
          BuildContext navCtx =
              FlyNavigatorPageState.navigatorKey.currentContext ?? context;
          showQuickAdd(navCtx);
        },
        onLongPress: () {
          FloatBallService.setEnabled(false);
          showToast('悬浮球已关闭\n可在 待办页右上角设置 中重新开启');
        },
        child: Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Theme.of(context).cardColor.withOpacity(0.92),
              boxShadow: [
                BoxShadow(
                    color: Colors.black.withOpacity(0.2),
                    blurRadius: 12,
                    offset: Offset(0, 4))
              ]),
          child: Icon(Icons.add_task_rounded, color: colorMain, size: 28),
        ),
      ),
    );
  }

  //磨砂快速添加弹窗
  void showQuickAdd(BuildContext context) {
    TextEditingController controller = new TextEditingController();
    showFrostedDialog(
      context: context,
      builder: (context) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('快速添加待办',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          SizedBox(height: 14,),
          TextField(
            autofocus: true,
            controller: controller,
            style: TextStyle(fontSize: 17),
            decoration: InputDecoration(
                isDense: true,
                hintText: '想到什么就记下来',
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10))),
            onSubmitted: (_) => _submit(context, controller),
          ),
          SizedBox(height: 12,),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              FlatButton(
                  onPressed: () => Navigator.pop(context),
                  child:
                      Text('取消', style: TextStyle(color: Colors.grey))),
              FlatButton(
                  onPressed: () => _submit(context, controller),
                  child: Text('添加',
                      style: TextStyle(
                          color: colorMain, fontWeight: FontWeight.bold))),
            ],
          )
        ],
      ),
    );
  }

  void _submit(BuildContext context, TextEditingController controller) {
    String title = controller.text.trim();
    if (title.isEmpty) {
      showToast('先输入内容~');
      return;
    }
    Global.todoList.add(TodoData(title: title));
    TodoData.saveAll(Global.todoList);
    TodoNotify.rescheduleAll();
    try {
      AchievementService.checkAll();
    } catch (e) {}
    Navigator.pop(context);
    showToast('已添加');
  }
}
