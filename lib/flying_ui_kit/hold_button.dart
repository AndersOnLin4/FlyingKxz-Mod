// Copyright (c) 2026 AndersOnLin4-Design. Licensed under the MIT License.
// See LICENSE-MIT in the repository root for details.

//长按1秒确认按钮(防误触)：按下开始填充动画，满1秒执行；松手取消
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flying_kxz/flying_ui_kit/Text/text.dart';
import 'package:flying_kxz/flying_ui_kit/Theme/theme.dart';
import 'package:flying_kxz/flying_ui_kit/config.dart';
import 'package:flying_kxz/flying_ui_kit/toast.dart';
import 'package:provider/provider.dart';

class HoldButton extends StatefulWidget {
  final String label;
  final VoidCallback onConfirm;
  final Color color; //进度/主色
  final String holdHint; //按下时的提示
  final double width; //null=自适应
  const HoldButton({
    this.label = '放弃',
    this.onConfirm,
    this.color = Colors.redAccent,
    this.holdHint = '长按1秒放弃',
    this.width,
  });

  @override
  _HoldButtonState createState() => _HoldButtonState();
}

class _HoldButtonState extends State<HoldButton> {
  double _progress = 0.0;
  Timer _timer;
  bool _holding = false;

  void _start() {
    if (_holding) return;
    _holding = true;
    setState(() => _progress = 0.0);
    _timer = Timer.periodic(Duration(milliseconds: 50), (t) {
      setState(() {
        _progress += 0.05;
        if (_progress >= 1.0) {
          t.cancel();
          _timer = null;
          _holding = false;
          widget.onConfirm?.call();
        }
      });
    });
  }

  void _cancel() {
    _timer?.cancel();
    _timer = null;
    if (_holding) {
      setState(() => _progress = 0.0);
    }
    _holding = false;
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Color c = widget.color;
    final Color textC = Provider.of<ThemeProvider>(context).colorNavText;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onLongPressStart: (_) => _start(),
      onLongPressEnd: (_) => _cancel(),
      onLongPressCancel: _cancel,
      onTap: () => showToast(widget.holdHint),
      child: Container(
        width: widget.width,
        padding: EdgeInsets.symmetric(
            vertical: fontSizeTip33 / 2,
            horizontal: widget.width == null ? fontSizeTip33 * 1.4 : 0),
        decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(100),
            color: Theme.of(context).disabledColor.withOpacity(0.5),
            border: Border.all(
                color: _holding
                    ? c.withOpacity(0.55)
                    : c.withOpacity(0.22),
                width: 1)),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          alignment: Alignment.center,
          children: [
            //长按进度填充(动效)；无界约束时跳过填充避免断言
            if (_progress > 0)
              LayoutBuilder(
                builder: (ctx, cons) {
                  if (!cons.maxWidth.isFinite) return SizedBox.shrink();
                  return Align(
                    alignment: Alignment.centerLeft,
                    child: FractionallySizedBox(
                      widthFactor: _progress,
                      child: Container(color: c.withOpacity(0.25)),
                    ),
                  );
                },
              ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  _holding ? Icons.timer_outlined : Icons.delete_outline,
                  size: fontSizeMain40 * 0.75,
                  color: textC.withOpacity(0.55),
                ),
                SizedBox(width: fontSizeTip33 / 4,),
                FlyText.main35(
                    _holding ? '${(_progress * 100).round()}%' : widget.label,
                    color: textC.withOpacity(0.55)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}