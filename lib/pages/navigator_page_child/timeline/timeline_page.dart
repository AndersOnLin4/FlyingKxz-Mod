// Copyright (c) 2026 AndersOnLin4-Design. Licensed under the MIT License.
// See LICENSE-MIT in the repository root for details.

//学习足迹时间轴
//把 已完成待办/番茄专注/考完的考试/结束的目标 渲染成本地学期日记
//支持生成本地长截图保存到相册(无任何分享到网络的按钮)
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'dart:typed_data';
import 'dart:ui' show ImageByteFormat;
import 'package:flutter/rendering.dart';
import 'package:flying_kxz/flying_ui_kit/toast.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flying_kxz/flying_ui_kit/Text/text.dart';
import 'package:flying_kxz/flying_ui_kit/Theme/theme.dart';
import 'package:flying_kxz/flying_ui_kit/config.dart';
import 'package:flying_kxz/flying_ui_kit/container.dart';
import 'package:flying_kxz/flying_ui_kit/export_util.dart';
import 'package:flying_kxz/Model/global.dart';
import 'package:flying_kxz/pages/navigator_page_child/goal/goal_data.dart';
import 'package:flying_kxz/pages/navigator_page_child/pomodoro/pomodoro_data.dart';
import 'package:image_gallery_saver/image_gallery_saver.dart';
import 'package:flying_kxz/pages/navigator_page_child/achievement/achievement_service.dart';
import 'package:provider/provider.dart';

//跳转
void toTimelinePage(BuildContext context) {
  Navigator.of(context)
      .push(CupertinoPageRoute(builder: (context) => TimelinePage()));
}

class TimelinePage extends StatefulWidget {
  @override
  _TimelinePageState createState() => _TimelinePageState();
}

class _TimelineEvent {
  DateTime date;
  String text;
  String tag;//待办/专注/考试/目标
  _TimelineEvent(this.date, this.text, this.tag);
}

class _TimelinePageState extends State<TimelinePage> {
  ThemeProvider themeProvider;
  GlobalKey boundaryKey = GlobalKey();
  List<_TimelineEvent> events = [];
  bool capturing = false;//生成图片瞬间垫底色

  @override
  void initState() {
    super.initState();
    buildEvents();
    try { AchievementService.markFlagAndCheck('timelineViewed'); } catch (e) {}
  }

  void buildEvents() {
    events = [];
    //已完成待办
    for (var t in Global.todoList) {
      if (t.done && t.doneTime != null) {
        events.add(_TimelineEvent(t.doneTime, '完成待办：' + t.title, '待办'));
      }
    }
    //番茄专注
    for (var s in PomodoroData.sessions()) {
      var day = DateTime.tryParse((s['d'] ?? '').toString());
      if (day == null) continue;
      int m = s['m'] ?? 0;
      String extra = (s['tag'] ?? '').toString();
      String text = '专注 $m 分钟' +
          (extra.isEmpty ? '' : ' · ' + extra) +
          ((s['todo'] ?? '').toString().isEmpty
              ? ''
              : '｜' + s['todo'].toString());
      events.add(_TimelineEvent(day, text, '专注'));
    }
    //考完的考试
    for (var e in Global.examList) {
      if (!e.out) continue;
      events.add(_TimelineEvent(DateTime(e.year, e.month, e.day),
          '考完试：' + e.courseName, '考试'));
    }
    //结束的目标
    for (var g in Global.goalList) {
      if (g.done && g.doneTime != null) {
        events.add(_TimelineEvent(g.doneTime, '达成目标：' + g.title, '目标'));
      }
    }
    events.sort((a, b) => b.date.compareTo(a.date));
  }

  Map<String, List<_TimelineEvent>> groupByDay() {
    Map<String, List<_TimelineEvent>> map = {};
    for (var e in events) {
      String two(int x) => x < 10 ? '0' + x.toString() : x.toString();
      String key =
          '${e.date.year}-${two(e.date.month)}-${two(e.date.day)}';
      if (map[key] == null) map[key] = [];
      map[key].add(e);
    }
    return map;
  }

  //保存长图到相册(仅本地)
  void saveToGallery() async {
    try {
      setState(() => capturing = true);
      await Future.delayed(Duration(milliseconds: 80));
      BuildContext ctx = boundaryKey.currentContext;
      if (ctx == null) return;
      var ro = ctx.findRenderObject();
      uiImage() async {
        return await (ro as dynamic).toImage(pixelRatio: 2.0);
      }

      var image = await uiImage();
      var byteData =
          await image.toByteData(format: ImageByteFormat.png);
      var bytes = byteData.buffer.asUint8List();
      var result = await ImageGallerySaver.saveImage(Uint8List.fromList(bytes));
      bool success = false;
      if (result is Map && result['isSuccess'] != null) {
        success = result['isSuccess'] == true;
      } else {
        success = result != null;
      }
      showToast(success ? '已保存到系统相册' : '保存失败');
    } catch (e) {
      showToast('保存失败：' + e.toString());
    } finally {
      if (mounted) setState(() => capturing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    themeProvider = Provider.of<ThemeProvider>(context);
    var grouped = groupByDay();
    return FlySubPageScaffold(
      title: FlyText.title45('学习足迹',
          color: themeProvider.colorNavText, fontWeight: FontWeight.w600),
      body: Column(
        children: [
          Padding(
            padding: EdgeInsets.symmetric(horizontal: spaceCardMarginRL),
            child: Row(
              children: [
                FlyText.miniTip30('你的学期学习日记 · 共${events.length}条足迹'),
                Expanded(child: Container()),
                InkWell(
                  onTap: saveToGallery,
                  borderRadius: BorderRadius.circular(100),
                  child: Container(
                    padding: EdgeInsets.symmetric(
                        horizontal: spaceCardPaddingRL * 0.8,
                        vertical: spaceCardPaddingTB / 2),
                    decoration: BoxDecoration(
                        color: themeProvider.colorMain.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(100)),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.photo_album_outlined,
                            size: fontSizeMain40,
                            color: themeProvider.colorMain),
                        SizedBox(width: fontSizeTip33 / 3,),
                        FlyText.mini30('存相册', color: themeProvider.colorMain),
                      ],
                    ),
                  ),
                )
              ],
            ),
          ),
          Expanded(
            child: events.isEmpty
                ? Center(
                    child: FlyText.mainTip35('暂无足迹，去完成一些事情吧~'))
                : SingleChildScrollView(
                    physics: BouncingScrollPhysics(),
                    padding:
                        EdgeInsets.fromLTRB(spaceCardMarginRL, spaceCardMarginTB,
                            spaceCardMarginRL, spaceCardMarginBigTB * 3),
                    child: RepaintBoundary(
                      key: boundaryKey,
                      child: Container(
                        //平时透明融入毛玻璃背景；仅生成长图瞬间垫底色
                        color: capturing
                            ? (Theme.of(context).brightness == Brightness.dark
                                ? Colors.black
                                : Colors.white)
                            : Colors.transparent,
                        padding: EdgeInsets.all(spaceCardPaddingRL),
                        child: Column(
                          children: [
                            FlyText.title45('我的学习足迹',
                                fontWeight: FontWeight.bold,
                                color: themeProvider.colorNavText),
                            SizedBox(height: fontSizeTip33 / 2,),
                            FlyText.miniTip30('矿小助改版 · 本地记录'),
                            SizedBox(height: spaceCardPaddingTB,),
                            for (var key in grouped.keys) daySection(key, grouped[key])
                          ],
                        ),
                      ),
                    ),
                  ),
          )
        ],
      ),
    );
  }

Widget daySection(String dayKey, List<_TimelineEvent> list) {
    var date = DateTime.tryParse(dayKey);
    final weekNames = ['周一','周二','周三','周四','周五','周六','周日'];
    String week = date == null ? '' : weekNames[date.weekday - 1];
    return Stack(
      children: [
        //左侧时间轴竖线
        Positioned(
          left: fontSizeTip33 * 1.1,
          top: fontSizeMain40 * 2,
          bottom: 0,
          width: 2,
          child: Container(color: themeProvider.colorNavText.withOpacity(0.12)),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(0, 0, 0, spaceCardPaddingTB),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: fontSizeTip33 * 1.4,
                    height: fontSizeTip33 * 1.4,
                    decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: themeProvider.colorMain.withOpacity(0.85)),
                  ),
                  SizedBox(width: spaceCardPaddingTB,),
                  FlyText.main40(dayKey.substring(5).replaceFirst('-', '月') + '日',
                      fontWeight: FontWeight.bold,
                      color: themeProvider.colorNavText),
                  SizedBox(width: fontSizeTip33 / 2,),
                  FlyText.mini30(week,
                      color: themeProvider.colorNavText.withOpacity(0.4)),
                ],
              ),
              SizedBox(height: spaceCardPaddingTB / 2,),
              for (var e in list)
                Padding(
                  padding: EdgeInsets.fromLTRB(fontSizeMini38 * 3, 0, 0, 0),
                  child: Container(
                    margin: EdgeInsets.fromLTRB(0, 0, 0, spaceCardPaddingTB / 3),
                    padding: EdgeInsets.all(spaceCardPaddingTB / 2),
                    decoration: BoxDecoration(
                        color:
                            Theme.of(context).cardColor.withOpacity(themeProvider.transCard),
                        borderRadius: BorderRadius.circular(borderRadiusValue),
                        boxShadow: [boxShadowMain]),
                    child: Row(
                      children: [
                        tagBadge(e.tag),
                        SizedBox(width: spaceCardPaddingTB / 2,),
                        Expanded(
                            child: FlyText.main35(e.text,
                                maxLine: 2,
                                color:
                                    themeProvider.colorNavText.withOpacity(0.85))),
                      ],
                    ),
                  ),
                )
            ],
          ),
        )
      ],
    );
  }

  Widget tagBadge(String tag) {
    Map<String, Color> colors = {
      '待办': Colors.green,
      '专注': colorExamCard[2],
      '考试': colorExamCard[1],
      '目标': Colors.purpleAccent
    };
    Color c = colors[tag] ?? Colors.grey;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: fontSizeTip33 / 2),
      decoration: BoxDecoration(
          color: c.withOpacity(0.12), borderRadius: BorderRadius.circular(100)),
      child: FlyText.mini25(tag, color: c),
    );
  }
}
