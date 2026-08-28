// Copyright (c) 2026 AndersOnLin4-Design. Licensed under the MIT License.
// See LICENSE-MIT in the repository root for details.

//备份与恢复
//导出全部业务数据为JSON(通过系统分享保存到下载/网盘/微信收藏等)
//支持从剪贴板粘贴JSON恢复；支持从备份文件导入
import 'dart:convert';
import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flying_kxz/flying_ui_kit/Text/text.dart';
import 'package:flying_kxz/flying_ui_kit/Theme/theme.dart';
import 'package:flying_kxz/flying_ui_kit/config.dart';
import 'package:flying_kxz/flying_ui_kit/container.dart';
import 'package:flying_kxz/flying_ui_kit/toast.dart';
import 'package:flying_kxz/Model/global.dart';
import 'package:flying_kxz/Model/prefs.dart';
import 'package:flying_kxz/flying_ui_kit/export_util.dart';
import 'package:flying_kxz/pages/navigator_page.dart';
import 'package:flying_kxz/pages/navigator_page_child/goal/goal_data.dart';
import 'package:flying_kxz/pages/navigator_page_child/todo/todo_data.dart';
import 'package:flying_kxz/pages/navigator_page_child/achievement/achievement_service.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

//跳转
void toBackupPage(BuildContext context) {
  Navigator.of(context)
      .push(CupertinoPageRoute(builder: (context) => BackupPage()));
}

///参与备份的键白名单(与Prefs存储键一致)
const List<String> kBackupKeys = [
  'todoData','goalData','todoLog',
  'pomodoroTotalMin','pomodoroTotalCnt','pomodoroDaily','pomodoroFocusMin',
  'pomodoroRestMin','pomodoroRounds','pomodoroSessions',
  'pomodoroTag','pomodoroTask','pomodoroTags','pomodoroMode','pomodoroRingerPath',
  'roomData',
  'importWebUrl','importExamUrl','importScoreUrl',
  'admissionDate','schoolYear','schoolTerm',
  'themeData','followSystemDark','backImgName',
  'username','name','college','className',
  'cumtLoginUsername','cumtLoginPassword','cumtLoginMethod',
  'powerBuilding','powerRoomid','power','powerMax',
  'cardNum','balance',
  'dndEnabled','catchUpRepeat','todoTemplates','slackDate',
  'discoverOrder','alEntries',
  'usageDaily','usageTotal','firstLaunch',
  'bgDx','bgDy','bgOx','bgOy','bgZoom'
];

class BackupPage extends StatefulWidget {
  @override
  _BackupPageState createState() => _BackupPageState();
}

class _BackupPageState extends State<BackupPage> {
  ThemeProvider themeProvider;

  //收集当前数据
  Map<String, dynamic> collect() {
    Map<String, dynamic> data = {};
    for (String key in kBackupKeys) {
      dynamic v = readKey(key);
      if (v != null) data[key] = v;
    }
    return data;
  }

  //读取指定键(显式映射到Prefs)
  dynamic readKey(String key) {
    switch (key) {
      case 'todoData': return Prefs.todoData;
      case 'goalData': return Prefs.goalData;
      case 'pomodoroTotalMin': return Prefs.pomodoroTotalMin;
      case 'pomodoroTotalCnt': return Prefs.pomodoroTotalCnt;
      case 'pomodoroDaily': return Prefs.pomodoroDaily;
      case 'pomodoroFocusMin': return Prefs.pomodoroFocusMin;
      case 'pomodoroRestMin': return Prefs.pomodoroRestMin;
      case 'pomodoroRounds': return Prefs.pomodoroRounds;
      case 'pomodoroSessions': return Prefs.pomodoroSessions;
      case 'roomData': return Prefs.roomData;
      case 'importWebUrl': return Prefs.importWebUrl;
      case 'importExamUrl': return Prefs.importExamUrl;
      case 'importScoreUrl': return Prefs.importScoreUrl;
      case 'admissionDate': return Prefs.admissionDate;
      case 'schoolYear': return Prefs.schoolYear;
      case 'schoolTerm': return Prefs.schoolTerm;
      case 'themeData': return Prefs.themeData;
      case 'followSystemDark': return Prefs.followSystemDark;
      case 'username': return Prefs.username;
      case 'name': return Prefs.name;
      case 'college': return Prefs.college;
      case 'className': return Prefs.className;
      case 'cumtLoginUsername': return Prefs.cumtLoginUsername;
      case 'cumtLoginPassword': return Prefs.cumtLoginPassword;
      case 'cumtLoginMethod': return Prefs.cumtLoginMethod;
      case 'powerBuilding': return Prefs.powerBuilding;
      case 'powerRoomid': return Prefs.powerRoomid;
      case 'power': return Prefs.power;
      case 'powerMax': return Prefs.powerMax;
      case 'cardNum': return Prefs.cardNum;
      case 'balance': return Prefs.balance;
case 'dndEnabled': return Prefs.dndEnabled;
      case 'catchUpRepeat': return Prefs.catchUpRepeat;
      case 'todoTemplates': return Prefs.todoTemplates;
      case 'slackDate': return Prefs.slackDate;
      case 'todoLog': return Prefs.todoLog;
      case 'pomodoroTag': return Prefs.pomodoroTag;
      case 'pomodoroTask': return Prefs.pomodoroTask;
      case 'pomodoroTags': return Prefs.pomodoroTags;
      case 'pomodoroMode': return Prefs.pomodoroMode;
      case 'pomodoroRingerPath': return Prefs.pomodoroRingerPath;
      case 'discoverOrder': return Prefs.discoverOrder;
      case 'alEntries': return Prefs.getStringDirect('alEntries');
      case 'usageDaily': return Prefs.usageDaily;
      case 'usageTotal': return Prefs.usageTotal;
      case 'firstLaunch': return Prefs.firstLaunch;
      case 'bgDx': return Prefs.bgDx;
      case 'bgDy': return Prefs.bgDy;
      case 'bgOx': return Prefs.bgOx;
      case 'bgOy': return Prefs.bgOy;
      case 'bgZoom': return Prefs.bgZoom;
      default: return null;
    }
  }

  //写入指定键
  Future<void> writeKey(String key, dynamic v) async {
    switch (key) {
      case 'todoData':
        Prefs.todoData = v as String;
        if (v != null) Global.todoList = TodoData.todoJsonDecode(v);
        break;
      case 'goalData':
        Prefs.goalData = v as String;
        if (v != null) Global.goalList = GoalData.goalJsonDecode(v);
        break;
      case 'pomodoroTotalMin': Prefs.pomodoroTotalMin = v as int; break;
      case 'pomodoroTotalCnt': Prefs.pomodoroTotalCnt = v as int; break;
      case 'pomodoroDaily': Prefs.pomodoroDaily = v as String; break;
      case 'pomodoroFocusMin': Prefs.pomodoroFocusMin = v as int; break;
      case 'pomodoroRestMin': Prefs.pomodoroRestMin = v as int; break;
      case 'pomodoroRounds': Prefs.pomodoroRounds = v as int; break;
      case 'pomodoroSessions': Prefs.pomodoroSessions = v as String; break;
      case 'roomData': Prefs.roomData = v as String; break;
      case 'importWebUrl': Prefs.importWebUrl = v as String; break;
      case 'importExamUrl': Prefs.importExamUrl = v as String; break;
      case 'importScoreUrl': Prefs.importScoreUrl = v as String; break;
      case 'admissionDate': Prefs.admissionDate = v as String; break;
      case 'schoolYear': Prefs.schoolYear = v as String; break;
      case 'schoolTerm': Prefs.schoolTerm = v as String; break;
      case 'themeData':
        Prefs.themeData = v as String;
        try { ThemeProvider.init(); } catch (e) {}
        break;
      case 'followSystemDark': Prefs.followSystemDark = v as bool; break;
      case 'username': Prefs.username = v as String; break;
      case 'name': Prefs.name = v as String; break;
      case 'college': Prefs.college = v as String; break;
      case 'className': Prefs.className = v as String; break;
      case 'cumtLoginUsername': Prefs.cumtLoginUsername = v as String; break;
      case 'cumtLoginPassword': Prefs.cumtLoginPassword = v as String; break;
      case 'cumtLoginMethod': Prefs.cumtLoginMethod = v as int; break;
      case 'powerBuilding': Prefs.powerBuilding = v as String; break;
      case 'powerRoomid': Prefs.powerRoomid = v as String; break;
      case 'power': Prefs.power = (v as num)?.toDouble(); break;
      case 'powerMax': Prefs.powerMax = (v as num)?.toDouble(); break;
      case 'cardNum': Prefs.cardNum = v as String; break;
      case 'balance': Prefs.balance = v as String; break;
      case 'dndEnabled': Prefs.dndEnabled = v as bool; break;
      case 'catchUpRepeat': Prefs.catchUpRepeat = v as bool; break;
      case 'todoTemplates': Prefs.todoTemplates = v as String; break;
      case 'slackDate': Prefs.slackDate = v as String; break;
      case 'todoLog': Prefs.todoLog = v as String; break;
      case 'pomodoroTag': Prefs.pomodoroTag = v as String; break;
      case 'pomodoroTask': Prefs.pomodoroTask = v as String; break;
      case 'pomodoroTags': Prefs.pomodoroTags = v as String; break;
      case 'pomodoroMode': Prefs.pomodoroMode = v as int; break;
      case 'pomodoroRingerPath': Prefs.pomodoroRingerPath = v as String; break;
      case 'discoverOrder': Prefs.discoverOrder = v as String; break;
      case 'alEntries': Prefs.setStringDirect('alEntries', v as String); break;
      case 'usageDaily': Prefs.usageDaily = v as String; break;
      case 'usageTotal': Prefs.usageTotal = v as int; break;
      case 'firstLaunch': Prefs.firstLaunch = v as String; break;
      case 'bgDx': Prefs.bgDx = (v as num)?.toDouble(); break;
      case 'bgDy': Prefs.bgDy = (v as num)?.toDouble(); break;
      case 'bgOx': Prefs.bgOx = (v as num)?.toDouble(); break;
      case 'bgOy': Prefs.bgOy = (v as num)?.toDouble(); break;
      case 'bgZoom': Prefs.bgZoom = (v as num)?.toDouble(); break;
      case 'catchUpRepeat': Prefs.catchUpRepeat = v as bool; break;
      case 'todoTemplates': Prefs.todoTemplates = v as String; break;
      default: break;
    }
  }

  //导出备份
  void exportBackup() async {
    try {
      var payload = {
        'app': 'kxz-mod',
        'version': '1.4.10',
        'exportedAt': DateTime.now().toIso8601String(),
        'data': collect()
      };
      var dir = await getApplicationDocumentsDirectory();
      var now = DateTime.now();
      String two(int x) => x < 10 ? '0' + x.toString() : x.toString();
      String fileName = 'kxz_backup_${now.year}${two(now.month)}${two(now.day)}_${two(now.hour)}${two(now.minute)}.json';
      File f = File('${dir.path}/' + fileName);
      await f.writeAsString(jsonEncode(payload), flush: true);
      await Share.shareFiles([f.path],
          text: '矿小助改版·数据备份文件（可用于恢复全部数据）');
      sendInfo('备份', '导出了备份文件');
      try { AchievementService.markFlagAndCheck('backupExported'); } catch (e) {}
    } catch (e) {
      showToast('导出失败：' + e.toString());
    }
  }

  //复制备份到剪贴板
  void copyBackupToClipboard() async {
    var payload = {
      'app': 'kxz-mod',
      'version': '1.4.10',
      'exportedAt': DateTime.now().toIso8601String(),
      'data': collect()
    };
    await Clipboard.setData(ClipboardData(text: jsonEncode(payload)));
    showToast('已复制到剪贴板');
  }

  //从剪贴板恢复
  void restoreFromClipboard() async {
    var clip = await Clipboard.getData(Clipboard.kTextPlain);
    String text = clip?.text;
    if (text == null || text.isEmpty) {
      showToast('剪贴板为空，请先复制或分享备份内容');
      return;
    }
    restoreFromText(text);
  }

  //解析并恢复
  void restoreFromText(String text) async {
    bool ok = await showDialog(
        context: context,
        builder: (context) => AlertDialog(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.all(Radius.circular(10))),
              content: FlyText.main40('恢复将覆盖当前全部数据\n确定继续？'),
              actions: [
                FlatButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: FlyText.mainTip40('取消'),
                ),
                FlatButton(
                  onPressed: () => Navigator.pop(context, true),
                  child:
                      FlyText.main40('覆盖恢复', color: Colors.redAccent),
                ),
              ],
            ));
    if (ok != true) return;
    try {
      var payload = jsonDecode(text);
      if (payload is! Map || payload['app'] != 'kxz-mod') {
        showToast('不是有效的矿小助改版备份');
        return;
      }
      var data = payload['data'];
      if (data is! Map) {
        showToast('备份内容为空');
        return;
      }
      int count = 0;
      for (var key in (data as Map).keys) {
        if (!kBackupKeys.contains(key)) continue;
        await writeKey(key.toString(), data[key]);
        count++;
      }
      setState(() {});
      showToast('恢复成功：$count 项数据');
      sendInfo('备份', '从备份恢复了$count项数据');
    } catch (e) {
      showToast('恢复失败：备份格式错误\n' + e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    themeProvider = Provider.of<ThemeProvider>(context);
    int todoCount = Global.todoList.length;
    int goalCount = Global.goalList.length;
    return FlySubPageScaffold(
      title: FlyText.title45('备份与恢复',
          color: themeProvider.colorNavText, fontWeight: FontWeight.w600),
      body: SingleChildScrollView(
        physics: BouncingScrollPhysics(),
        padding: EdgeInsets.fromLTRB(spaceCardMarginRL, spaceCardMarginTB,
            spaceCardMarginRL, spaceCardMarginBigTB * 3),
        child: Wrap(
          runSpacing: spaceCardMarginBigTB,
          children: [
            overviewCard(todoCount, goalCount),
            exportCard(),
            importCard(),
            Center(
              child: FlyText.miniTip30(
                  '提示：备份文件包含课表/待办/目标/番茄/主题等全部本地数据\n请妥善保管，避免泄露给他人'),
            )
          ],
        ),
      ),
    );
  }

Widget overviewCard(int todoCount, int goalCount) {
    return FlyContainer(
      transValue: themeProvider.transCard,
      width: double.infinity,
      padding: EdgeInsets.all(spaceCardPaddingRL),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          Column(children: [FlyText.title45('$todoCount', fontWeight: FontWeight.bold,color: themeProvider.colorNavText), FlyText.mini30('条待办',color: themeProvider.colorNavText.withOpacity(0.5))]),
          Column(children: [FlyText.title45('$goalCount', fontWeight: FontWeight.bold,color: themeProvider.colorNavText), FlyText.mini30('个目标',color: themeProvider.colorNavText.withOpacity(0.5))]),
          Column(children: [FlyText.title45('${Global.goalList.where((g)=>g.done).length}', fontWeight: FontWeight.bold,color: themeProvider.colorNavText), FlyText.mini30('已达成',color: themeProvider.colorNavText.withOpacity(0.5))]),
        ],
      ),
    );
  }

  Widget actionPill(String text, IconData icon, VoidCallback onTap,
      {bool danger = false}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(borderRadiusValue),
      child: Container(
        padding: EdgeInsets.symmetric(vertical: spaceCardPaddingTB),
        decoration: BoxDecoration(
            color: Theme.of(context).disabledColor.withOpacity(0.5),
            borderRadius: BorderRadius.circular(borderRadiusValue)),
        child: Row(
          children: [
            SizedBox(width: spaceCardPaddingRL,),
            Icon(icon, color: danger ? Colors.redAccent : themeProvider.colorMain,),
            SizedBox(width: spaceCardPaddingTB / 2,),
            Expanded(child: FlyText.main35(text, color: themeProvider.colorNavText)),
            Icon(Icons.chevron_right,
                color: themeProvider.colorNavText.withOpacity(0.3)),
            SizedBox(width: spaceCardPaddingRL / 2,)
          ],
        ),
      ),
    );
  }

  Widget exportCard() {
    return FlyContainer(
      transValue: themeProvider.transCard,
      width: double.infinity,
      padding: EdgeInsets.all(spaceCardPaddingTB),
      child: Wrap(
        runSpacing: spaceCardMarginTB,
        children: [
          FlyText.main40('备份', fontWeight: FontWeight.bold,color: themeProvider.colorNavText),
          actionPill('导出备份文件（分享保存）', Icons.file_download_outlined, exportBackup),
          actionPill('复制备份到剪贴板', Icons.copy_outlined, copyBackupToClipboard),
        ],
      ),
    );
  }

  Widget importCard() {
    return FlyContainer(
      transValue: themeProvider.transCard,
      width: double.infinity,
      padding: EdgeInsets.all(spaceCardPaddingTB),
      child: Wrap(
        runSpacing: spaceCardMarginTB,
        children: [
          FlyText.main40('恢复', fontWeight: FontWeight.bold,color: themeProvider.colorNavText),
          actionPill('从剪贴板粘贴恢复', Icons.content_paste_go_rounded, restoreFromClipboard, danger: true),
        ],
      ),
    );
  }
}
