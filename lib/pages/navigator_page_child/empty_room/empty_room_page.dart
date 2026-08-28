// Copyright (c) 2026 AndersOnLin4-Design. Licensed under the MIT License.
// See LICENSE-MIT in the repository root for details.

//空教室查询(内置数据)
//支持选择 周/星期/节次，默认当前时间；未开学/已结束学期做边界提示
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flying_kxz/Model/prefs.dart';
import 'package:flying_kxz/flying_ui_kit/Text/text.dart';
import 'package:flying_kxz/flying_ui_kit/Theme/theme.dart';
import 'package:flying_kxz/flying_ui_kit/config.dart';
import 'package:flying_kxz/flying_ui_kit/container.dart';
import 'package:flying_kxz/flying_ui_kit/fly_chip.dart';
import 'package:flying_kxz/flying_ui_kit/my_bottom_sheet.dart';
import 'package:flying_kxz/flying_ui_kit/toast.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:provider/provider.dart';

import 'room_schedule_data.dart';
import 'room_seed.dart';

//跳转到空教室页
void toEmptyRoomPage(BuildContext context) {
  Navigator.of(context)
      .push(CupertinoPageRoute(builder: (context) => EmptyRoomPage()));
}

class EmptyRoomPage extends StatefulWidget {
  @override
  _EmptyRoomPageState createState() => _EmptyRoomPageState();
}

class _EmptyRoomPageState extends State<EmptyRoomPage> {
  ThemeProvider themeProvider;
  bool seeded = false;

  //查询条件：周/星期/节次 + 地点筛选
  int selectedWeek; //教学周1~25
  int selectedWeekday; //星期几(1~7)
  int slotIndex = 0; //节次段索引
  int bld = 0; //楼栋: 0全部 1~5
  int zone = 0; //分区: 0全部 1=A 2=B 3=C
  int floor = 0; //楼层: 0全部 1~5
  String _search = ''; //搜索关键字
  TextEditingController _searchController = TextEditingController();
  final List<List<int>> slots = [
    [1, 2],
    [3, 4],
    [5, 6],
    [7, 8],
    [9, 10]
  ];
  final List<String> slotNames = [
    '第1-2节', '第3-4节', '第5-6节', '第7-8节', '第9-10节'
  ];
  final List<String> weekNames = [
    '周一', '周二', '周三', '周四', '周五', '周六', '周日'
  ];

  @override
  void initState() {
    super.initState();
    //默认开学日期：2026-09-07(未设置时)
    if (Prefs.admissionDate == null || Prefs.admissionDate.isEmpty) {
      Prefs.admissionDate = '2026-09-07';
    }
    seedRoomData().then((_) {
      if (mounted) setState(() => seeded = true);
    });
    //默认当前时间：星期/教学周/当前时段
    selectedWeekday = DateTime.now().weekday;
    selectedWeek = RoomScheduleData.currentWeek();
    slotIndex = _slotOfNow();
  }

  //地点筛选命中：教室名如 "博5-A301智慧"
  bool _roomMatch(String room) {
    RegExp re = RegExp(r'博(\d)-([ABC])(\d)(\d{2})');
    var m = re.firstMatch(room);
    if (m == null) return true; //不匹配命名的教室不过滤
    int rb = int.parse(m.group(1));
    int rz = m.group(2).codeUnitAt(0) - 'A'.codeUnitAt(0) + 1;
    int rf = int.parse(m.group(3));
    if (bld > 0 && rb != bld) return false;
    if (zone > 0 && rz != zone) return false;
    if (floor > 0 && rf != floor) return false;
    return true;
  }

  //当前时刻所在节次段(未到第一段取0，晚间过末段取最后一段)
  int _slotOfNow() {
    var now = DateTime.now();
    int h = now.hour, m = now.minute;
    for (int i = 0; i < slots.length; i++) {
      List<String> start = _startTimes[i];
      List<String> end = _endTimes[i];
      int sh = int.parse(start[0]), sm = int.parse(start[1]);
      int eh = int.parse(end[0]), em = int.parse(end[1]);
      if (h * 60 + m >= sh * 60 + sm && h * 60 + m < eh * 60 + em) {
        return i;
      }
    }
    if (h * 60 + m < int.parse(_startTimes[0][0]) * 60) return 0;
    return slots.length - 1;
  }

  final List<List<String>> _startTimes = [
    ['08', '00'], ['10', '15'], ['14', '00'], ['16', '15'], ['19', '00'], ['19', '00']
  ];
  final List<List<String>> _endTimes = [
    ['09', '45'], ['12', '00'], ['15', '45'], ['18', '00'], ['20', '45'], ['22', '00']
  ];

  //学期边界：'before'未开学 / 'after'已结束 / 'in'正常
  String _semesterState() {
    String adm = Prefs.admissionDate;
    if (adm == null) return 'in';
    try {
      DateTime d = DateTime.parse(adm);
      var now = DateTime.now();
      if (now.isBefore(d)) return 'before';
      if (RoomScheduleData.currentWeek() > 25) return 'after';
      return 'in';
    } catch (e) {
      return 'in';
    }
  }

  @override
  Widget build(BuildContext context) {
    themeProvider = Provider.of<ThemeProvider>(context);
    return FlySubPageScaffold(
      title: FlyText.title45('空教室',
          color: themeProvider.colorNavText, fontWeight: FontWeight.w600),
      actions: [
        InkWell(
          onTap: () async {
            Prefs.roomData = null;
            RoomScheduleData.reload();
            await seedRoomData();
            if (mounted) setState(() => seeded = true);
            showToast('已恢复内置数据');
          },
          child: Padding(
            padding: EdgeInsets.only(right: spaceCardPaddingRL),
            child: Center(
              child: FlyText.mini30('重置数据',
                  color: themeProvider.colorNavText.withOpacity(0.5)),
            ),
          ),
        ),
      ],
      body: queryView(),
    );
  }

  //========== 空闲查询视图 ==========
  Widget queryView() {
    Map<String, List<dynamic>> rooms = RoomScheduleData.all();
    List<int> slot = slots[slotIndex];
    List<String> freeRooms = [];
    Map<String, String> busyMap = {};
    int shown = 0;
    rooms.forEach((room, records) {
      if (!_roomMatch(room)) return;
      //先按时间过滤出命中当前周/日/节次的记录
      List<dynamic> hits = [];
      for (var rec in records) {
        if (rec['weekNum'] != selectedWeekday) continue;
        var ls = rec['lessonNum'];
        if (ls == null) continue;
        int du = rec['durationNum'] ?? 2;
        if (ls + du - 1 < slot[0] || ls > slot[1]) continue;
        List wl = rec['weekList'] ?? [];
        if (wl.contains(selectedWeek)) hits.add(rec);
      }
      //搜索只匹配命中当前时段的记录(避免跨时段误匹配)
      if (_search != null && _search.trim().isNotEmpty) {
        String kw = _search.trim().toLowerCase();
        bool roomHit = room.toLowerCase().contains(kw);
        bool courseHit = false;
        for (var rec in hits) {
          if (((rec['title'] ?? '').toString().toLowerCase().contains(kw))) {
            courseHit = true;
            break;
          }
        }
        if (!roomHit && !courseHit) return;
      }
      shown++;
      if (hits.isEmpty) {
        freeRooms.add(room);
      } else {
        busyMap[room] = (hits.first['title'] ?? '').toString();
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
          searchCard(),
          timeSelectorCard(),
          placeSelectorCard(),
          boundaryNotice(),
          summaryCard(freeRooms.length, shown),
          !seeded
              ? loadingTip()
              : rooms.length == 0
                  ? emptyTip()
                  : Column(
                      children: [
                        for (String room in freeRooms) roomRow(room, null),
                        for (String room in busyMap.keys)
                          roomRow(room, busyMap[room])
                      ],
                    )
        ],
      ),
    );
  }

  //搜索输入条
  Widget searchCard() {
    return FlyContainer(
      transValue: themeProvider.transCard,
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(spaceCardPaddingRL / 2, spaceCardPaddingTB / 4,
          spaceCardPaddingRL / 2, spaceCardPaddingTB / 4),
      child: Row(
        children: [
          Icon(Icons.search, size: fontSizeMain40, color: themeProvider.colorNavText.withOpacity(0.4)),
          SizedBox(width: fontSizeTip33 / 2,),
          Expanded(
            child: TextField(
              controller: _searchController,
              style: TextStyle(fontSize: fontSizeTip33, color: themeProvider.colorNavText),
              decoration: InputDecoration(
                  isDense: true,
                  border: InputBorder.none,
                  hintText: '搜索教室名或课程名，如：能源系统工程',
                  hintStyle: TextStyle(
                      fontSize: fontSizeTip33,
                      color: themeProvider.colorNavText.withOpacity(0.35))),
              onChanged: (v) => setState(() => _search = v),
            ),
          ),
          if (_search != null && _search.isNotEmpty)
            InkWell(
              onTap: () {
                _searchController.clear();
                setState(() => _search = '');
              },
              child: Padding(
                padding: EdgeInsets.all(spaceCardPaddingTB / 4),
                child: Icon(Icons.close, size: fontSizeMain40 * 0.9,
                    color: themeProvider.colorNavText.withOpacity(0.4)),
              ),
            ),
        ],
      ),
    );
  }

  //已占用教室：点击查看该时段课程信息
  void showRoomDetail(String room, List<dynamic> records) {
    List<dynamic> hits = [];
    List<int> slot = slots[slotIndex];
    for (var rec in records) {
      if (rec['weekNum'] != selectedWeekday) continue;
      var ls = rec['lessonNum'];
      if (ls == null) continue;
      int du = rec['durationNum'] ?? 2;
      if (ls + du - 1 < slot[0] || ls > slot[1]) continue;
      List wl = rec['weekList'] ?? [];
      if (!wl.contains(selectedWeek)) continue;
      hits.add(rec);
    }
    if (hits.isEmpty) {
      showToast('该时段暂无占用记录');
      return;
    }
    showFrostedDialog(
      context: context,
      builder: (ctx) => Container(
        width: double.infinity,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FlyText.title45(room,
                fontWeight: FontWeight.bold, color: themeProvider.colorNavText),
            SizedBox(height: fontSizeTip33 / 2,),
            FlyText.miniTip30('第${selectedWeek}周 ${weekNames[selectedWeekday - 1]} ${slotNames[slotIndex]} 占用课程'),
            SizedBox(height: spaceCardPaddingTB / 2,),
            for (var rec in hits) ...[
              Container(
                width: double.infinity,
                margin: EdgeInsets.only(bottom: spaceCardPaddingTB / 2),
                padding: EdgeInsets.all(spaceCardPaddingTB / 2),
                decoration: BoxDecoration(
                    color: themeProvider.colorMain.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(borderRadiusValue)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FlyText.main35((rec['title'] ?? '').toString(),
                        fontWeight: FontWeight.w600,
                        maxLine: 2,
                        color: themeProvider.colorNavText),
                    SizedBox(height: fontSizeTip33 / 3,),
                    FlyText.mini25(
                        '教师：${(rec['teacher'] ?? '未知').toString()} · 学分：${(rec['credit'] ?? '-').toString()}',
                        color: themeProvider.colorNavText.withOpacity(0.6)),
                    FlyText.mini25(
                        '节次：第${rec['lessonNum']}节起（${rec['durationNum']}节） · 周次：${(rec['weekList'] ?? []).toString()}',
                        color: themeProvider.colorNavText.withOpacity(0.6)),
                  ],
                ),
              ),
            ],
            FlyText.mini25('（教务数据不含班级信息）',
                color: themeProvider.colorNavText.withOpacity(0.35)),
          ],
        ),
      ),
    );
  }

  Widget loadingTip() {
    return FlyContainer(
      transValue: themeProvider.transCard * 0.6,
      width: double.infinity,
      padding: EdgeInsets.all(spaceCardMarginBigTB),
      child: Center(
        child: FlyText.main35('正在加载内置教室数据…',
            color: themeProvider.colorNavText.withOpacity(0.4)),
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
            child: FlyText.main35('暂无教室数据',
                textAlign: TextAlign.center,
                color: themeProvider.colorNavText.withOpacity(0.4)),
          )
        ],
      ),
    );
  }

  //学期边界提示
  Widget boundaryNotice() {
    String state = _semesterState();
    if (state == 'in') return SizedBox(height: 0);
    String adm = Prefs.admissionDate;
    String text;
    if (state == 'before') {
      String d = adm == null ? '' : adm.substring(5, 10).replaceAll('-', '月') + '日';
      text = '尚未开学（$d 开学），课表为下学期数据，仅供参考';
    } else {
      text = '本学期已结束，以下为上学期课表数据，仅供参考';
    }
    return FlyContainer(
      transValue: themeProvider.transCard * 0.6,
      width: double.infinity,
      padding: EdgeInsets.all(spaceCardPaddingTB),
      child: Row(
        children: [
          Icon(Icons.info_outline, size: fontSizeMain40, color: colorExamCard[1]),
          SizedBox(width: spaceCardPaddingTB / 2,),
          Expanded(
            child: FlyText.main35(text,
                color: colorExamCard[1], maxLine: 2),
          ),
        ],
      ),
    );
  }

  //时间筛选卡：周/星期/节次
  Widget timeSelectorCard() {
    return FlyContainer(
      transValue: themeProvider.transCard,
      width: double.infinity,
      padding: EdgeInsets.all(spaceCardPaddingTB),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              FlyText.main35('时间',
                  color: themeProvider.colorNavText.withOpacity(0.5)),
              Expanded(child: Container()),
              FlyText.main35('第', color: themeProvider.colorNavText.withOpacity(0.6)),
              InkWell(
                onTap: () => setState(() {
                  if (selectedWeek > 1) selectedWeek--;
                }),
                child: Padding(
                  padding: EdgeInsets.all(4),
                  child: Icon(Icons.remove_circle_outline,
                      size: fontSizeMain40 * 1.1,
                      color: themeProvider.colorMain),
                ),
              ),
              FlyText.main40('${selectedWeek}周',
                  fontWeight: FontWeight.bold, color: themeProvider.colorNavText),
              InkWell(
                onTap: () => setState(() {
                  if (selectedWeek < 25) selectedWeek++;
                }),
                child: Padding(
                  padding: EdgeInsets.all(4),
                  child: Icon(Icons.add_circle_outline,
                      size: fontSizeMain40 * 1.1,
                      color: themeProvider.colorMain),
                ),
              ),
              SizedBox(width: fontSizeTip33,),
              FlyText.mini25('当前${RoomScheduleData.currentWeek()}周',
                  color: themeProvider.colorNavText.withOpacity(0.35)),
              SizedBox(width: spaceCardPaddingRL,),
              InkWell(
                onTap: () => setState(() => selectedWeek = RoomScheduleData.currentWeek()),
                child: Container(
                  padding: EdgeInsets.symmetric(
                      horizontal: fontSizeTip33, vertical: fontSizeTip33 / 4),
                  decoration: BoxDecoration(
                      color: themeProvider.colorMain.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(100)),
                  child: FlyText.mini25('回当前周', color: themeProvider.colorMain),
                ),
              ),
            ],
          ),
          SizedBox(height: spaceCardPaddingTB / 2,),
          Wrap(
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
        ],
      ),
    );
  }

  //地点筛选卡：楼栋/分区/楼层分类规整
  Widget placeSelectorCard() {
    return FlyContainer(
      transValue: themeProvider.transCard,
      width: double.infinity,
      padding: EdgeInsets.all(spaceCardPaddingTB),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              FlyText.main35('地点',
                  color: themeProvider.colorNavText.withOpacity(0.5)),
              Expanded(child: Container()),
              if (bld > 0 || zone > 0 || floor > 0)
                InkWell(
                  onTap: () => setState(() {
                    bld = 0;
                    zone = 0;
                    floor = 0;
                  }),
                  child: Container(
                    padding: EdgeInsets.symmetric(
                        horizontal: fontSizeTip33, vertical: fontSizeTip33 / 4),
                    decoration: BoxDecoration(
                        color: themeProvider.colorMain.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(100)),
                    child: FlyText.mini25('清除筛选', color: themeProvider.colorMain),
                  ),
                ),
            ],
          ),
          SizedBox(height: spaceCardPaddingTB / 2,),
          _filterRow('楼栋', 5, bld, (v) => setState(() => bld = v),
              (i) => i == 0 ? '全部' : '博$i'),
          _filterRow('分区', 3, zone, (v) => setState(() => zone = v),
              (i) => i == 0 ? '全部' : ['A', 'B', 'C'][i - 1] + '区'),
          _filterRow('楼层', 5, floor, (v) => setState(() => floor = v),
              (i) => i == 0 ? '全部' : '$i层'),
        ],
      ),
    );
  }

  //分类筛选行：标签 + 胶囊
  Widget _filterRow(String label, int maxVal, int selected,
      ValueChanged<int> onTap, String Function(int) nameOf) {
    return Padding(
      padding: EdgeInsets.only(bottom: spaceCardPaddingTB / 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: fontSizeMini38 * 2.2,
            padding: EdgeInsets.only(top: fontSizeTip33 / 4),
            child: FlyText.mini30(label,
                color: themeProvider.colorNavText.withOpacity(0.5)),
          ),
          Expanded(
            child: Wrap(
              spacing: spaceCardMarginRL / 2,
              runSpacing: spaceCardMarginRL / 2,
              children: [
                for (int i = 0; i <= maxVal; i++)
                  FlyChip(
                      label: nameOf(i),
                      selected: selected == i,
                      onTap: () => onTap(i)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget summaryCard(int freeCount, int total) {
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
          FlyText.main35('/' + total.toString() + ' 间空闲（第' + selectedWeek.toString() + '周）',
              color: themeProvider.colorNavText.withOpacity(0.5)),
        ],
      ),
    );
  }

  Widget roomRow(String room, String busyTitle) {
    bool free = busyTitle == null;
    Color tagColor = free ? Colors.green : Colors.redAccent;
    Map<String, List<dynamic>> rooms = RoomScheduleData.all();
    return InkWell(
      onTap: () => showRoomDetail(room, rooms[room] ?? []),
      borderRadius: BorderRadius.circular(borderRadiusValue),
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
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              FlyText.mini30(free ? '空闲' : '占用', color: tagColor),
              if (!free) ...[
                SizedBox(width: fontSizeTip33 / 3,),
                Icon(Icons.chevron_right, size: fontSizeTip33 * 1.1, color: tagColor),
              ],
            ]),
          )
        ],
      ),
    ),
    );
  }
}