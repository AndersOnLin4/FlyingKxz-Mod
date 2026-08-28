// Copyright (c) 2026 AndersOnLin4-Design. Licensed under the MIT License.
// See LICENSE-MIT in the repository root for details.

//学习足迹时间轴
//把 已完成待办/番茄专注/考完的考试/结束的目标 渲染成本地学期日记
//支持生成本地长截图保存到相册(无任何分享到网络的按钮)
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' show ImageByteFormat;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flying_kxz/flying_ui_kit/toast.dart';
import 'package:path_provider/path_provider.dart';
import 'package:flying_kxz/services/usage_tracker.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flying_kxz/flying_ui_kit/Text/text.dart';
import 'package:flying_kxz/flying_ui_kit/Theme/theme.dart';
import 'package:flying_kxz/flying_ui_kit/config.dart';
import 'package:flying_kxz/flying_ui_kit/container.dart';
import 'package:flying_kxz/flying_ui_kit/export_util.dart';
import 'package:flying_kxz/Model/global.dart';
import 'package:flying_kxz/pages/navigator_page_child/pomodoro/pomodoro_data.dart';
import 'package:flying_kxz/pages/navigator_page_child/todo/todo_data.dart';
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
  List<GlobalKey> pageKeys = []; //分页导出用(每页一个边界)
  List<_TimelineEvent> events = [];
  bool capturing = false;//生成图片瞬间垫底色/切分页布局
  int rangeIndex = 1;//统计时间段: 0今天 1本周 2本月 3全部
  Timer _statsTimer;

  @override
  void initState() {
    super.initState();
    buildEvents();
    //统计面板实时刷新(使用时长含当前会话)
    _statsTimer = Timer.periodic(Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
    try { AchievementService.markFlagAndCheck('timelineViewed'); } catch (e) {}
  }

  @override
  void dispose() {
    _statsTimer?.cancel();
    super.dispose();
  }

  void buildEvents() {
    events = [];
    //已完成待办(行状态)：普通/日/周/月分别说一嘴
    Set<String> rowKeys = {};
    for (var t in Global.todoList) {
      if (t.done && t.doneTime != null) {
        rowKeys.add('${t.doneTime.millisecondsSinceEpoch ~/ 60000}_${t.title}');
        String verb = t.repeating
            ? '完成${TodoData.typeName(t.repeatType)}待办'
            : '完成待办';
        events.add(_TimelineEvent(t.doneTime, '$verb：${t.title}', '待办'));
      }
    }
    //周期完成日志兜底：跨周期复位后行状态消失，日志保留(按分钟+标题去重)
    for (var e in TodoData.logList()) {
      DateTime t = DateTime.tryParse((e['t'] ?? '').toString());
      if (t == null) continue;
      int rt = (e['type'] ?? 0) as int;
      if (rt == 0) continue; //一次性待办由行状态覆盖
      String key = '${t.millisecondsSinceEpoch ~/ 60000}_${e['title']}';
      if (rowKeys.contains(key)) continue;
      events.add(_TimelineEvent(t,
          '完成${TodoData.typeName(rt)}待办：${e['title']}', '待办'));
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
    events.sort((a, b) => b.date.compareTo(a.date));
    //分页：每页最多10天，避免长图超出Android纹理上限
    pageKeys = [];
    int pages = (groupByDay().keys.length / 10).ceil();
    if (pages < 1) pages = 1;
    for (int i = 0; i < pages; i++) {
      pageKeys.add(GlobalKey());
    }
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

//保存长图到相册(仅本地)：超长自动分页，逐张保存
  void saveToGallery() async {
    try {
      setState(() => capturing = true);
      await Future.delayed(Duration(milliseconds: 120));
      List<Uint8List> images = [];
      for (var key in pageKeys) {
        BuildContext ctx = key.currentContext;
        if (ctx == null) continue;
        var ro = ctx.findRenderObject();
        var image = await (ro as dynamic).toImage(pixelRatio: 2.0);
        var byteData = await image.toByteData(format: ImageByteFormat.png);
        if (byteData != null) {
          images.add(byteData.buffer.asUint8List());
        }
      }
      if (images.isEmpty) {
        showToast('导出失败：页面为空');
        return;
      }
      int saved = 0;
      for (var bytes in images) {
        var result =
            await ImageGallerySaver.saveImage(Uint8List.fromList(bytes));
        bool ok = result is Map
            ? (result['isSuccess'] == true)
            : result != null;
        if (ok) saved++;
      }
      showToast(images.length > 1
          ? '已保存 $saved/${images.length} 张到相册'
          : '已保存到系统相册');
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
                Expanded(
                  child: FlyText.miniTip30('你的学期学习日记 · 共${events.length}条足迹',
                      maxLine: 1),
                ),
                SizedBox(width: spaceCardPaddingTB,),
                InkWell(
                  onTap: exportExcel,
                  borderRadius: BorderRadius.circular(100),
                  child: Container(
                    padding: EdgeInsets.symmetric(
                        horizontal: spaceCardPaddingRL * 0.6,
                        vertical: spaceCardPaddingTB / 2),
                    decoration: BoxDecoration(
                        color: themeProvider.colorMain.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(100)),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.table_chart_outlined,
                            size: fontSizeMain40,
                            color: themeProvider.colorMain),
                        SizedBox(width: fontSizeTip33 / 3,),
                        FlyText.mini30('导出Excel', color: themeProvider.colorMain),
                      ],
                    ),
                  ),
                ),
                SizedBox(width: spaceCardPaddingTB / 2,),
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
          //统计看板(不随相册导出)
          statsCard(),
          Expanded(
            child: events.isEmpty
                ? Center(
                    child: FlyText.mainTip35('暂无足迹，去完成一些事情吧~'))
                : capturing
                    //导出瞬间：纯Column全量绘制(滚动视图会跳过屏外页面导致空白)
                    ? Column(
                        children: [for (int i = 0; i < pageKeys.length; i++) timelinePage(i)],
                      )
                    : SingleChildScrollView(
                        physics: BouncingScrollPhysics(),
                        padding:
                            EdgeInsets.fromLTRB(spaceCardMarginRL, spaceCardMarginTB,
                                spaceCardMarginRL, spaceCardMarginBigTB * 3),
                        child: Column(
                          children: [for (int i = 0; i < pageKeys.length; i++) timelinePage(i)],
                        ),
                      ),
          )
        ],
      ),
    );
  }

  //统计看板：完成率/延期次数/累计使用时长(不随相册导出)
  Widget statsCard() {
    var now = DateTime.now();
    DateTime start;
    List<String> names = ['今天', '本周', '本月', '全部'];
    switch (rangeIndex) {
      case 0:
        start = DateTime(now.year, now.month, now.day);
        break;
      case 1:
        DateTime ws = now.subtract(Duration(days: now.weekday - 1));
        start = DateTime(ws.year, ws.month, ws.day);
        break;
      case 2:
        start = DateTime(now.year, now.month, 1);
        break;
      default:
        start = UsageTracker.firstLaunch;
        break;
    }
    //完成次数(act=0)与延期次数(act=1)
    int doneCnt = 0, extendCnt = 0;
    for (var e in TodoData.logList()) {
      DateTime t = DateTime.tryParse((e['t'] ?? '').toString());
      if (t == null || t.isBefore(start)) continue;
      if ((e['act'] ?? 0) == 1) {
        extendCnt++;
      } else {
        doneCnt++;
      }
    }
    //时间段内创建的待办数(用于完成率分母)
    int created = 0;
    for (var t in Global.todoList) {
      int idMs = t.id ?? 0;
      if (idMs >= start.millisecondsSinceEpoch &&
          idMs <= DateTime.now().millisecondsSinceEpoch) {
        created++;
      }
    }
    int rate = created > 0 ? ((doneCnt / created) * 100).round().clamp(0, 100) : 0;
    String usage =
        UsageTracker.formatSeconds(UsageTracker.secondsInRange(start, now));
    final names2 = names;
    return FlyContainer(
      transValue: themeProvider.transCard * 0.8,
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(spaceCardPaddingRL, spaceCardPaddingTB / 2,
          spaceCardPaddingRL, spaceCardPaddingTB),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              FlyText.main35('统计看板 · 矿信助',
                  color: themeProvider.colorNavText.withOpacity(0.6)),
              Expanded(child: Container()),
              Wrap(
                spacing: fontSizeTip33 / 2,
                children: [
                  for (int i = 0; i < names2.length; i++)
                    InkWell(
                      onTap: () => setState(() => rangeIndex = i),
                      borderRadius: BorderRadius.circular(100),
                      child: Container(
                        padding: EdgeInsets.symmetric(
                            horizontal: fontSizeTip33 / 2,
                            vertical: fontSizeTip33 / 5),
                        decoration: BoxDecoration(
                            color: rangeIndex == i
                                ? themeProvider.colorMain.withOpacity(0.15)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(100)),
                        child: FlyText.mini25(names2[i],
                            color: rangeIndex == i
                                ? themeProvider.colorMain
                                : themeProvider.colorNavText.withOpacity(0.4)),
                      ),
                    ),
                ],
              ),
            ],
          ),
          SizedBox(height: spaceCardPaddingTB / 2,),
          Row(
            children: [
              _statItem('$rate%', '待办完成率', themeProvider.colorMain),
              _statItem('$extendCnt', '延期次数', colorExamCard[1]),
              _statItem(usage, '累计使用时长', colorExamCard[2]),
            ],
          ),
        ],
      ),
    );
  }

  Widget _statItem(String value, String label, Color color) {
    return Expanded(
      child: Column(
        children: [
          FlyText.main40(value,
              fontWeight: FontWeight.bold, color: color, maxLine: 1),
          SizedBox(height: fontSizeTip33 / 4,),
          FlyText.mini25(label,
              color: themeProvider.colorNavText.withOpacity(0.4)),
        ],
      ),
    );
  }

  //导出Excel(CSV)：足迹明细按日期排序
  void exportExcel() async {
    try {
      var dir = await getApplicationDocumentsDirectory();
      var n = DateTime.now();
      String two(int x) => x < 10 ? '0' + x.toString() : x.toString();
      String name =
          '学习足迹_${n.year}${two(n.month)}${two(n.day)}_${two(n.hour)}${two(n.minute)}.csv';
      File f = File('${dir.path}/$name');
      var sb = StringBuffer();
      sb.write('\uFEFF');
      sb.writeln('日期,时间,类型,内容');
      for (var e in events) {
        sb.writeln('${e.date.year}-${two(e.date.month)}-${two(e.date.day)},'
            '${two(e.date.hour)}:${two(e.date.minute)},${e.tag},'
            '${e.text.replaceAll(',', '，')}');
      }
      await f.writeAsString(sb.toString(), encoding: utf8);
      showToast('已导出：${f.path}');
    } catch (e) {
      showToast('导出失败：' + e.toString());
    }
  }

  //时间轴分页(每页一个RepaintBoundary，导出时逐页截图)
  Widget timelinePage(int index) {
    var grouped = groupByDay();
    List<String> dayKeys = grouped.keys.toList();
    const int maxDays = 10;
    int start = index * maxDays;
    int end = (start + maxDays < dayKeys.length)
        ? start + maxDays
        : dayKeys.length;
    //自定义背景导出：平时透明融入毛玻璃，导出瞬间垫上背景图(无自定义背景则垫黑白)
    BoxDecoration bgDeco;
    if (capturing && backImgFile != null) {
      bgDeco = BoxDecoration(
          image: DecorationImage(
              image: FileImage(backImgFile),
              fit: BoxFit.cover,
              alignment: Alignment(bgDx, bgDy)));
    }
    Color bgColor = Colors.transparent;
    if (capturing && backImgFile == null) {
      bgColor = Theme.of(context).brightness == Brightness.dark
          ? Colors.black
          : Colors.white;
    }
    return RepaintBoundary(
      key: pageKeys[index],
      child: Container(
        decoration: bgDeco,
        color: bgColor,
        padding: EdgeInsets.all(spaceCardPaddingRL),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (index == 0) ...[
              FlyText.title45('我的学习足迹',
                  fontWeight: FontWeight.bold,
                  color: themeProvider.colorNavText),
              SizedBox(height: fontSizeTip33 / 2,),
              FlyText.miniTip30('矿小助改版 · 本地记录'),
              SizedBox(height: spaceCardPaddingTB,),
            ],
            for (int i = start; i < end; i++)
              daySection(dayKeys[i], grouped[dayKeys[i]]),
            SizedBox(height: spaceCardPaddingTB,),
            Center(
              child: FlyText.miniTip30(
                  '— 第 ${index + 1}/${pageKeys.length} 页 · ${events.length}条足迹 —'),
            ),
          ],
        ),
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
