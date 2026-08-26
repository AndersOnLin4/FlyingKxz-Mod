// Copyright (c) 2026 AndersOnLin4-Design. Licensed under the MIT License.
// See LICENSE-MIT in the repository root for details.

//成就徽章页(只展示已解锁的，未解锁完全隐藏)
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flying_kxz/flying_ui_kit/Text/text.dart';
import 'package:flying_kxz/flying_ui_kit/Theme/theme.dart';
import 'package:flying_kxz/flying_ui_kit/container.dart';
import 'package:flying_kxz/flying_ui_kit/my_bottom_sheet.dart';
import 'package:flying_kxz/flying_ui_kit/toast.dart';
import 'package:flying_kxz/Model/prefs.dart';
import 'package:provider/provider.dart';

import 'achievement_service.dart';

//跳转
void toAchievementPage(BuildContext context) {
  Navigator.of(context)
      .push(CupertinoPageRoute(builder: (context) => AchievementPage()));
}

class AchievementPage extends StatefulWidget {
  @override
  _AchievementPageState createState() => _AchievementPageState();
}

class _AchievementPageState extends State<AchievementPage> {
  ThemeProvider themeProvider;

  @override
  void initState() {
    super.initState();
    //进入页面即触发一次检查
    AchievementService.checkAll();
  }

  @override
  Widget build(BuildContext context) {
    themeProvider = Provider.of<ThemeProvider>(context);
    var defs = AchievementService.defs;
    List unlockedDefs = [];
    for (var d in defs) {
      if (AchievementService.isUnlocked(d.id)) unlockedDefs.add(d);
    }
    bool remindOn = AchievementService.enabled;
    return FlySubPageScaffold(
      title: FlyText.title45('成就徽章',
          color: themeProvider.colorNavText, fontWeight: FontWeight.w600),
      body: SingleChildScrollView(
        physics: BouncingScrollPhysics(),
        padding: EdgeInsets.fromLTRB(spaceCardMarginRL, spaceCardMarginTB,
            spaceCardMarginRL, spaceCardMarginBigTB * 3),
        child: Wrap(
          runSpacing: spaceCardMarginBigTB,
          children: [
            FlyContainer(
              transValue: themeProvider.transCard,
              width: double.infinity,
              padding: EdgeInsets.all(spaceCardPaddingRL),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(unlockedDefs.length.toString(),
                          style: TextStyle(
                              fontSize: fontSizeTitle50 * 1.2,
                              fontWeight: FontWeight.bold,
                              color: themeProvider.colorMain)),
                      FlyText.main35(' / 神秘总数',
                          color: themeProvider.colorNavText.withOpacity(0.4)),
                    ],
                  ),
                  SizedBox(height: fontSizeTip33 / 2,),
                  FlyText.miniTip30('已收集徽章 · 更多成就等你发现'),
                ],
              ),
            ),
            unlockedDefs.isEmpty
                ? FlyContainer(
                    transValue: themeProvider.transCard * 0.6,
                    width: double.infinity,
                    padding: EdgeInsets.all(spaceCardMarginBigTB),
                    child: Center(
                        child: FlyText.mainTip35(
                            '还没有解锁任何成就\n完成待办、专注、立目标都会触发彩蛋',
                        textAlign: TextAlign.center)),
                  )
                : GridView.count(
                    crossAxisCount: 3,
                    shrinkWrap: true,
                    physics: NeverScrollableScrollPhysics(),
                    mainAxisSpacing: spaceCardPaddingTB / 2,
                    crossAxisSpacing: spaceCardPaddingTB / 2,
                    childAspectRatio: 0.95,
                    children: [
                      for (var d in unlockedDefs) badgeCard(d.title, d.desc, d)
                    ],
                  ),
            //提醒开关
            FlyContainer(
              transValue: themeProvider.transCard * 0.6,
              width: double.infinity,
              padding:
                  EdgeInsets.fromLTRB(spaceCardPaddingRL, spaceCardPaddingTB / 2,
                      spaceCardPaddingRL, spaceCardPaddingTB / 2),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        FlyText.main35('解锁悬浮提醒',
                            color: themeProvider.colorNavText.withOpacity(0.8)),
                        FlyText.miniTip30('关闭后仅静默记录，不再弹窗'),
                      ],
                    ),
                  ),
                  Switch(
                      value: remindOn,
                      activeColor: themeProvider.colorMain,
                      onChanged: (v) {
                        Prefs.achievementsEnabled = v;
                        setState(() {});
                      })
                ],
              ),
            )
          ],
        ),
      ),
    );
  }

  //成就详细说明弹窗
  void showDetail(BuildContext context, String id, String title, String desc,
      String dateStr) {
    showFrostedDialog(
      context: context,
      builder: (context) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: fontSizeTitle50 * 1.2,
                    height: fontSizeTitle50 * 1.2,
                    decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: themeProvider.colorMain.withOpacity(0.15)),
                    child: Icon(Icons.emoji_events_rounded,
                        color: themeProvider.colorMain,
                        size: fontSizeTitle50 * 0.7),
                  ),
                  SizedBox(width: spaceCardPaddingTB,),
                  Expanded(
                    child: FlyText.main40(title,
                        fontWeight: FontWeight.bold,
                        color: themeProvider.colorNavText),
                  )
                ],
              ),
              SizedBox(height: spaceCardPaddingTB,),
              FlyText.main35(desc,
                  color: themeProvider.colorNavText.withOpacity(0.8)),
              SizedBox(height: fontSizeTip33 / 2,),
              FlyText.miniTip30('解锁于 ' + dateStr.replaceAll('-', '.')),
              SizedBox(height: fontSizeTip33,),
              Align(
                alignment: Alignment.centerRight,
                child: FlatButton(
                    onPressed: () => Navigator.pop(context),
                    child: FlyText.main40('知道了',
                        color: themeProvider.colorMain)),
              )
            ],
          ),
    );
  }
  Widget badgeCard(String title, String desc, dynamic def) {
    var at = AchievementService.unlockedAt(def.id);
    String dateStr = '';
    if (at.length >= 10) dateStr = at.substring(0, 10).replaceAll('-', '.');
    return FlyContainer(
      transValue: themeProvider.transCard * 0.6,
      padding: EdgeInsets.all(spaceCardPaddingTB / 2),
      child: InkWell(
        onTap: () => showDetail(context, def.id, title, desc, dateStr),
        onLongPress: () => showToast(def.desc),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: fontSizeTitle50,
              height: fontSizeTitle50,
              decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: themeProvider.colorMain.withOpacity(0.15)),
              child: Icon(Icons.emoji_events_rounded,
                  color: themeProvider.colorMain, size: fontSizeTitle50 * 0.55),
            ),
            SizedBox(height: fontSizeTip33 / 3,),
            FlyText.mini30(title,
                maxLine: 1,
                textAlign: TextAlign.center,
                fontWeight: FontWeight.bold,
                color: themeProvider.colorNavText),
            SizedBox(height: fontSizeTip33 / 5,),
            FlyText.mini25(dateStr,
                color: themeProvider.colorNavText.withOpacity(0.35)),
          ],
        ),
      ),
    );
  }
}
