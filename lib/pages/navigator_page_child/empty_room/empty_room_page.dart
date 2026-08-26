// Copyright (c) 2026 AndersOnLin4-Design. Licensed under the MIT License.
// See LICENSE-MIT in the repository root for details.

//空教室查询
//数据采集：在内置浏览器打开教务"教室课表查询"，逐间教室解析缓存
//空闲查询：按 星期+节次 对已收录教室判定占用
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:flying_kxz/cumt_spider/cumt_format.dart';
import 'package:flying_kxz/Model/prefs.dart';
import 'package:flying_kxz/flying_ui_kit/Text/text.dart';
import 'package:flying_kxz/flying_ui_kit/Theme/theme.dart';
import 'package:flying_kxz/flying_ui_kit/config.dart';
import 'package:flying_kxz/flying_ui_kit/container.dart';
import 'package:flying_kxz/flying_ui_kit/fly_chip.dart';
import 'package:flying_kxz/flying_ui_kit/toast.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:provider/provider.dart';

import 'package:flying_kxz/pages/navigator_page_child/achievement/achievement_service.dart';
import 'room_schedule_data.dart';

//教务"教室课表"入口(可在地址栏修改)
const String kDefaultRoomUrl =
    "https://jwxt.cumt.edu.cn/jwglxt/kbcx/xskbcx_cxXskbcxIndex.html?gnmkdm=N2154&layout=default";

//跳转到空教室页
void toEmptyRoomPage(BuildContext context) {
  Navigator.of(context)
      .push(CupertinoPageRoute(builder: (context) => EmptyRoomPage()));
}

class EmptyRoomPage extends StatefulWidget {
  final int initialTab;
  EmptyRoomPage({this.initialTab = 0});
  @override
  _EmptyRoomPageState createState() => _EmptyRoomPageState();
}

class _EmptyRoomPageState extends State<EmptyRoomPage> {
  ThemeProvider themeProvider;
  int tabIndex;//0采集 1查询

  //采集视图状态
  InAppWebViewController _controller;
  double progress = 0.0;
  TextEditingController _urlController;
  FocusNode _urlFocus = new FocusNode();

  //查询视图状态
  int selectedWeekday;//星期几(1~7)
  int slotIndex = 0;//节次段索引
  final List<List<int>> slots = [
    [1, 2],
    [3, 4],
    [5, 6],
    [7, 8],
    [9, 10],
    [11, 12]
  ];
  final List<String> slotNames = ['第1-2节','第3-4节','第5-6节','第7-8节','第9-10节','第11-12节'];
  final List<String> weekNames = ['周一','周二','周三','周四','周五','周六','周日'];

  @override
  void initState() {
    super.initState();
    selectedWeekday = DateTime.now().weekday;
    tabIndex = widget.initialTab;
    _urlController = new TextEditingController(text: kDefaultRoomUrl);
  }

  //跳转到地址栏中的网址
  _go() async {
    String url = _urlController.text.trim();
    if (url.isEmpty) return;
    if (!url.startsWith("http://") && !url.startsWith("https://")) {
      url = "https://" + url;
    }
    await _controller.loadUrl(urlRequest: URLRequest(url: Uri.parse(url)));
    FocusScope.of(context).requestFocus(FocusNode());
  }

  //从页面标题猜测教室名，如 "博1-B101的课表"
  String _guessRoomName(String html) {
    RegExp exp = RegExp(r'([^\s<>"，。；]{2,20}?)的课表');
    var m = exp.firstMatch(html);
    if (m == null) return '';
    return m.group(1);
  }

  //解析当前网页为一间教室的课表并收录
  _parseCurrentRoom() async {
    var html = await _controller.getHtml();
    List<dynamic> list = CumtFormat.courseHtmlToList(html);
    if (list == null || list.isEmpty) {
      list = CumtFormat.courseHtmlToListGeneric(html);
    }
    if (list == null || list.isEmpty) {
      showToast('未识别到课程表格，请先在页面中查出一间教室的课表');
      return;
    }
    String guess = _guessRoomName(html);
    TextEditingController nameController =
        new TextEditingController(text: guess);
    bool confirmed = await showDialog(
        context: context,
        builder: (context) => AlertDialog(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.all(Radius.circular(10))),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  FlyText.main40('确认教室名称'),
                  SizedBox(height: spaceCardPaddingTB,),
                  Container(
                    padding: EdgeInsets.fromLTRB(spaceCardPaddingRL / 2, 0,
                        spaceCardPaddingRL / 2, 0),
                    decoration: BoxDecoration(
                        color: Theme.of(context).disabledColor,
                        borderRadius: BorderRadius.circular(borderRadiusValue)),
                    child: TextField(
                      controller: nameController,
                      autofocus: true,
                      decoration: InputDecoration(
                          border: InputBorder.none, hintText: '如：博1-B101'),
                    ),
                  ),
                  SizedBox(height: spaceCardPaddingTB,),
                  FlyText.miniTip30('将收录 ${list.length} 条占用记录')
                ],
              ),
              actions: <Widget>[
                FlatButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  child: FlyText.mainTip40('取消'),
                ),
                FlatButton(
                  onPressed: () => Navigator.of(context).pop(true),
                  child: FlyText.main40('收录', color: themeProvider.colorMain),
                ),
              ],
            ));
    if (confirmed != true) return;
    String room = nameController.text.trim();
    if (room.isEmpty) {
      showToast('教室名不能为空');
      return;
    }
    int n = RoomScheduleData.add(room, list);
    try { AchievementService.markFlagAndCheck('room_first'); } catch (e) {}
    setState(() {});
    showToast(n > 0 ? '已收录「' + room + '」（' + n.toString() + ' 条占用）' : '收录失败');
  }

  @override
  Widget build(BuildContext context) {
    themeProvider = Provider.of<ThemeProvider>(context);
    return FlySubPageScaffold(
      title: FlyText.title45('空教室',
          color: themeProvider.colorNavText, fontWeight: FontWeight.w600),
      body: Column(
        children: [
          tabBar(),
          Expanded(
            child: tabIndex == 0 ? collectView() : queryView(),
          )
        ],
      ),
    );
  }

Widget tabBar() {
    List<String> names = ['数据采集', '空闲查询'];
    return Container(
      padding: EdgeInsets.fromLTRB(spaceCardMarginRL, spaceCardPaddingTB / 2,
          spaceCardMarginRL, spaceCardPaddingTB / 2),
      child: Row(
        children: [
          for (int i = 0; i < names.length; i++)
            Expanded(
              child: InkWell(
                borderRadius: BorderRadius.circular(borderRadiusValue),
                onTap: () => setState(() => tabIndex = i),
                child: Container(
                  padding:
                      EdgeInsets.symmetric(vertical: spaceCardPaddingTB / 2),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                      color: tabIndex == i
                          ? themeProvider.colorMain.withOpacity(0.15)
                          : Theme.of(context)
                              .cardColor
                              .withOpacity(themeProvider.transCard * 0.5),
                      borderRadius: BorderRadius.circular(borderRadiusValue),
                      border: Border.all(
                          color: tabIndex == i
                              ? themeProvider.colorMain
                              : Colors.transparent,
                          width: 2)),
                  child: FlyText.main35(names[i],
                      color: tabIndex == i
                          ? themeProvider.colorMain
                          : themeProvider.colorNavText.withOpacity(0.6)),
                ),
              ),
            )
        ],
      ),
    );
  }

  //========== 数据采集视图 ==========
  Widget collectView() {
    return Column(
      children: [
        //可编辑地址栏
        Container(
          color: Theme.of(context).cardColor,
          padding: EdgeInsets.fromLTRB(spaceCardPaddingRL / 2,
              spaceCardPaddingTB / 4, spaceCardPaddingRL / 4, spaceCardPaddingTB / 4),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _urlController,
                  focusNode: _urlFocus,
                  style: TextStyle(fontSize: fontSizeTip33),
                  decoration: InputDecoration(
                      isDense: true,
                      border: InputBorder.none,
                      hintText: '输入教务"教室课表查询"网址',
                      hintStyle: TextStyle(fontSize: fontSizeTip33)),
                  onSubmitted: (_) => _go(),
                ),
              ),
              IconButton(
                icon: Icon(Icons.refresh, size: fontSizeMain40 * 1.2,),
                onPressed: () => _go(),
              )
            ],
          ),
        ),
        LinearProgressIndicator(
          value: progress > 0.99 ? 0 : progress,
          valueColor: AlwaysStoppedAnimation<Color>(colorMain),
        ),
        Expanded(
          child: Stack(
            alignment: Alignment.center,
            children: [
              InAppWebView(
                initialOptions: InAppWebViewGroupOptions(android:
                    AndroidInAppWebViewOptions(useHybridComposition: true)),
                initialUrlRequest:
                    URLRequest(url: Uri.parse(kDefaultRoomUrl)),
                onWebViewCreated: (controller) {
                  _controller = controller;
                },
                onLoadStop: (controller, url) {
                  if (url != null && !_urlFocus.hasFocus) {
                    _urlController.text = url.toString();
                  }
                  if (mounted) setState(() {});
                },
                onProgressChanged: (controller, p) {
                  setState(() => progress = p / 100.0);
                },
              ),
              Positioned(
                bottom: 30,
                child: InkWell(
                  onTap: () => _parseCurrentRoom(),
                  child: Container(
                    padding: EdgeInsets.fromLTRB(spaceCardPaddingRL * 1.5,
                        spaceCardPaddingTB, spaceCardPaddingRL * 1.5, spaceCardPaddingTB),
                    decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(100),
                        color: themeProvider.colorMain.withOpacity(0.92),
                        boxShadow: [boxShadowMain]),
                    child: FlyText.title45('解析当前教室课表',
                        color: Colors.white, fontWeight: FontWeight.bold),
                  ),
                ),
              )
            ],
          ),
        ),
        Container(
          width: double.infinity,
          padding: EdgeInsets.all(spaceCardPaddingTB / 2),
          color: Colors.black.withOpacity(0.25),
          child: FlyText.mini30(
              '在页面中切换到某间教室的课表后点下方按钮；多收录几间常去的教室即可开始查询',
              color: Colors.white,
              maxLine: 3),
        )
      ],
    );
  }

  //========== 空闲查询视图 ==========
  Widget queryView() {
    Map<String, List<dynamic>> rooms = RoomScheduleData.all();
    int week = RoomScheduleData.currentWeek();
    List<int> slot = slots[slotIndex];
    List<String> freeRooms = [];
    Map<String, String> busyMap = {};
    rooms.forEach((room, records) {
      if (RoomScheduleData.isFree(
          records, selectedWeekday, slot[0], slot[1], week)) {
        freeRooms.add(room);
      } else {
        busyMap[room] = RoomScheduleData.busyTitle(
            records, selectedWeekday, slot[0], slot[1], week);
      }
    });
    freeRooms.sort((a, b) => a.compareTo(b));
    return SingleChildScrollView(
      physics: BouncingScrollPhysics(),
      padding: EdgeInsets.fromLTRB(spaceCardMarginRL, 0, spaceCardMarginRL,
          spaceCardMarginBigTB * 3),
      child: Wrap(
        runSpacing: spaceCardMarginTB,
        children: [
          selectorCard(),
          summaryCard(freeRooms.length, rooms.length, week),
          rooms.length == 0
              ? emptyTip()
              : Column(
                  children: [
                    for (String room in freeRooms) roomRow(room, null),
                    for (String room in busyMap.keys) roomRow(room, busyMap[room])
                  ],
                )
        ],
      ),
    );
  }

  Widget emptyTip() {
    return FlyContainer(
      transValue: themeProvider.transCard * 0.6,
      width: double.infinity,
      padding: EdgeInsets.all(spaceCardMarginBigTB),
      child: Row(
        children: [
          Expanded(
            child: FlyText.main35('还没有教室数据，去「数据采集」里收录几间吧',
                textAlign: TextAlign.center,
                color: themeProvider.colorNavText.withOpacity(0.4)),
          )
        ],
      ),
    );
  }

  Widget selectorCard() {
    return FlyContainer(
      transValue: themeProvider.transCard,
      width: double.infinity,
      padding: EdgeInsets.all(spaceCardPaddingTB),
      child: Wrap(
        spacing: spaceCardMarginRL / 2,
        runSpacing: spaceCardMarginRL / 2,
        children: [
          for (int w = 1; w <= 7; w++)
            FlyChip(
                label: weekNames[w - 1],
                selected: selectedWeekday == w,
                onTap: () => setState(() => selectedWeekday = w)),
          for (int i = 0; i < slotNames.length; i++)
            FlyChip(
                label: slotNames[i],
                selected: slotIndex == i,
                onTap: () => setState(() => slotIndex = i)),
        ],
      ),
    );
  }

  Widget summaryCard(int freeCount, int total, int week) {
    Color c = freeCount > 0 ? Colors.green : Colors.redAccent;
    return FlyContainer(
      transValue: themeProvider.transCard,
      width: double.infinity,
      padding: EdgeInsets.all(spaceCardPaddingTB),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          FlyText.title45(weekNames[selectedWeekday - 1] + ' ' + slotNames[slotIndex],
              color: themeProvider.colorNavText.withOpacity(0.7)),
          SizedBox(width: spaceCardPaddingRL,),
          Text(freeCount.toString(),
              style: TextStyle(
                  fontSize: ScreenUtil().setSp(70),
                  fontWeight: FontWeight.bold,
                  color: c)),
          FlyText.main35('/' + total.toString() + ' 间空闲（第' + week.toString() + '周）',
              color: themeProvider.colorNavText.withOpacity(0.5)),
        ],
      ),
    );
  }

  Widget roomRow(String room, String busyTitle) {
    bool free = busyTitle == null;
    Color tagColor = free ? Colors.green : Colors.redAccent;
    return Dismissible(
      key: ValueKey(room),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: EdgeInsets.only(right: spaceCardPaddingRL),
        decoration: BoxDecoration(
            color: Colors.redAccent.withOpacity(0.15),
            borderRadius: BorderRadius.circular(borderRadiusValue)),
        child: Icon(Icons.delete_outline, color: Colors.redAccent,),
      ),
      onDismissed: (_) {
        RoomScheduleData.remove(room);
        showToast('已移除 ' + room);
        setState(() {});
      },
      child: Container(
        margin: EdgeInsets.fromLTRB(0, 0, 0, spaceCardPaddingTB / 2),
        padding: EdgeInsets.fromLTRB(spaceCardPaddingRL, spaceCardPaddingTB / 2,
            spaceCardPaddingRL, spaceCardPaddingTB / 2),
        decoration: BoxDecoration(
            color: Theme.of(context).cardColor.withOpacity(themeProvider.transCard),
            borderRadius: BorderRadius.circular(borderRadiusValue),
            boxShadow: [boxShadowMain]),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FlyText.main35(room,
                      fontWeight: FontWeight.w500,
                      color: themeProvider.colorNavText),
                  !free
                      ? FlyText.mini25(busyTitle == '' ? '有课' : '占用：' + busyTitle,
                          color: tagColor.withOpacity(0.8))
                      : Container()
                ],
              ),
            ),
            Container(
              padding: EdgeInsets.symmetric(horizontal: fontSizeTip33),
              decoration: BoxDecoration(
                  color: tagColor.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(100)),
              child: FlyText.mini30(free ? '空闲' : '占用', color: tagColor),
            )
          ],
        ),
      ),
    );
  }
}
