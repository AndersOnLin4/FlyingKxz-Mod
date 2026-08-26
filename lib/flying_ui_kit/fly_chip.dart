// Copyright (c) 2026 AndersOnLin4-Design. Licensed under the MIT License.
// See LICENSE-MIT in the repository root for details.

//自适应选择胶囊
//根据当前主题(深色/OLED/DIY背景)自动配色，任何背景下都清晰可辨
import 'package:flutter/material.dart';
import 'package:flying_kxz/flying_ui_kit/Text/text.dart';
import 'package:flying_kxz/flying_ui_kit/Theme/theme.dart';
import 'package:flying_kxz/flying_ui_kit/config.dart';
import 'package:provider/provider.dart';

///选中：主题色实心+自动黑白字；未选中：磨砂中性底+高对比文字
class FlyChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final bool dimmed;//锁定/禁用态整体减淡
  const FlyChip(
      {@required this.label,
      this.selected = false,
      this.onTap,
      this.dimmed = false});
  @override
  Widget build(BuildContext context) {
    final tp = Provider.of<ThemeProvider>(context);
    //DIY背景图模式按深色基调处理，配半透明磨砂底保证可读
    final bool onDark = tp.darkMode || !tp.simpleMode;
    Color bgColor;
    Color textColor;
    Color borderColor;
    if (selected) {
      bgColor = tp.colorMain;
      double lum = tp.colorMain.computeLuminance();
      textColor = lum > 0.55 ? Colors.black87 : Colors.white;
      borderColor = tp.colorMain;
    } else {
      bgColor =
          onDark ? const Color(0xE62C2C2E) : const Color(0xE8FFFFFF);
      textColor = onDark
          ? Colors.white.withOpacity(0.88)
          : Colors.black.withOpacity(0.72);
      borderColor = onDark
          ? Colors.white.withOpacity(0.16)
          : Colors.black.withOpacity(0.08);
    }
    if (dimmed) {
      bgColor = bgColor.withOpacity(bgColor.opacity * 0.55);
      textColor = textColor.withOpacity(textColor.opacity * 0.6);
      borderColor = borderColor.withOpacity(borderColor.opacity * 0.5);
    }
    return InkWell(
      borderRadius: BorderRadius.circular(100),
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.fromLTRB(spaceCardPaddingRL * 0.65,
            spaceCardPaddingTB / 2.4, spaceCardPaddingRL * 0.65, spaceCardPaddingTB / 2.4),
        decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(100),
            border: Border.all(color: borderColor, width: selected ? 0 : 1),
            boxShadow: [
              BoxShadow(
                  color: Colors.black
                      .withOpacity(selected ? 0.20 : 0.08),
                  blurRadius: 6,
                  offset: Offset(0, 2))
            ]),
        child: FlyText.main35(label, color: textColor),
      ),
    );
  }
}

///一组胶囊的便捷容器
class FlyChipGroup extends StatelessWidget {
  final List<String> names;
  final int selected;
  final ValueChanged<int> onTap;
  final bool dimmed;
  FlyChipGroup(
      {@required this.names,
      this.selected = -1,
      @required this.onTap,
      this.dimmed = false});
  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: spaceCardMarginRL / 2,
      runSpacing: spaceCardMarginRL / 2,
      children: [
        for (int i = 0; i < names.length; i++)
          FlyChip(
              label: names[i],
              selected: selected == i,
              dimmed: dimmed,
              onTap: () => onTap(i)),
      ],
    );
  }
}
