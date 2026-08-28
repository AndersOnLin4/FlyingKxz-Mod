// Copyright (c) 2026 AndersOnLin4-Design. Licensed under the MIT License.
// See LICENSE-MIT in the repository root for details.

//学期多套配置
//保存多套"开学日期+考试周"配置，每学期一键应用
import 'dart:convert';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flying_kxz/flying_ui_kit/Text/text.dart';
import 'package:flying_kxz/flying_ui_kit/Theme/theme.dart';
import 'package:flying_kxz/flying_ui_kit/config.dart';
import 'package:flying_kxz/flying_ui_kit/container.dart';
import 'package:flying_kxz/flying_ui_kit/toast.dart';
import 'package:flying_kxz/Model/prefs.dart';
import 'package:flying_kxz/pages/navigator_page_child/course_table/utils/course_provider.dart';
import 'package:flying_kxz/pages/navigator_page.dart';
import 'package:provider/provider.dart';

//跳转
void toSemesterPage(BuildContext context) {
  Navigator.of(context)
      .push(CupertinoPageRoute(builder: (context) => SemesterPage()));
}

class SemesterPage extends StatefulWidget {
  @override
  _SemesterPageState createState() => _SemesterPageState();
}

class _SemesterConfig {
  String name;
  String startDate;//yyyy-MM-dd
  int examWeek;//考试周起始周(0为未设置)
  _SemesterConfig({this.name, this.startDate, this.examWeek = 0});
  Map<String, dynamic> toJson() =>
      {'name': name, 'startDate': startDate, 'examWeek': examWeek};
  static _SemesterConfig fromJson(Map<String, dynamic> j) => _SemesterConfig(
      name: j['name']?.toString() ?? '',
      startDate: j['startDate']?.toString() ?? '',
      examWeek: (j['examWeek'] ?? 0) as int);
}

class _SemesterPageState extends State<SemesterPage> {
  ThemeProvider themeProvider;
  List<_SemesterConfig> configs = [];

  @override
  void initState() {
    super.initState();
    String s = Prefs.semesterConfigs;
    if (s != null && s.isNotEmpty) {
      try {
        var raw = jsonDecode(s);
        if (raw is List) {
          for (var item in raw) {
            configs.add(_SemesterConfig.fromJson(Map<String, dynamic>.from(item)));
          }
        }
      } catch (e) {}
    }
  }

  void save() {
    Prefs.semesterConfigs =
        jsonEncode(configs.map((c) => c.toJson()).toList());
  }

  //当前使用的开学日期
  String get activeDate => Prefs.admissionDate ?? '';

void apply(_SemesterConfig c) async {
    bool ok = await showDialog(
        context: context,
        builder: (context) => Theme(
              data: _dialogTheme(context),
              child: AlertDialog(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.all(Radius.circular(10))),
              content: FlyText.main40('应用「${c.name}」？\n课表周次将按该学期重新计算'),
              actions: [
                FlatButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: FlyText.mainTip40('取消')),
                FlatButton(
                    onPressed: () => Navigator.pop(context, true),
                    child:
                        FlyText.main40('应用', color: themeProvider.colorMain)),
              ],
            )));
    if (ok != true) return;
    Prefs.admissionDate = c.startDate;
    try {
      //触发课表页按新学期重算
      CourseProvider().setAdmissionDateTime(c.startDate);
    } catch (e) {}
    setState(() {});
    showToast('已应用「${c.name}」');
    sendInfo('学期配置', '应用了学期:' + c.name);
  }

  void addOrEdit({_SemesterConfig editItem, int editIndex}) async {
    TextEditingController nameController =
        new TextEditingController(text: editItem?.name ?? '');
    DateTime picked;
    if (editItem != null && editItem.startDate.isNotEmpty) {
      picked = DateTime.tryParse(editItem.startDate);
    }
    int examWeek = editItem?.examWeek ?? 0;
bool ok = await showDialog(
        context: context,
        builder: (context) => Theme(
              data: _dialogTheme(context),
              child: StatefulBuilder(builder: (context, setDState) {
              return AlertDialog(
                shape: RoundedRectangleBorder(
                    borderRadius:
                        BorderRadius.all(Radius.circular(borderRadiusValue))),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FlyText.main40(editItem == null ? '新建学期' : '编辑学期',
                        fontWeight: FontWeight.w600),
                    SizedBox(height: fontSizeMini38,),
                    TextField(
                      controller: nameController,
                      style: TextStyle(fontSize: fontSizeMain40),
                      decoration: InputDecoration(
                          isDense: true,
                          hintText: '名称，如：大二上',
                          hintStyle: TextStyle(fontSize: fontSizeMain40)),
                    ),
                    SizedBox(height: fontSizeMini38 / 2,),
                    InkWell(
                      onTap: () async {
                        Locale myLocale = Localizations.localeOf(context);
                        var d = await showDatePicker(
                            context: context,
                            initialDate: picked ?? DateTime.now(),
                            firstDate: DateTime(2010),
                            lastDate: DateTime(2100),
                            locale: myLocale,
                            helpText: '选择开学日期',
                            builder: (ctx, child) =>
                                Theme(data: _dialogTheme(ctx), child: child));
                        if (d != null) setDState(() => picked = d);
                      },
                      child: Container(
                        padding:
                            EdgeInsets.symmetric(vertical: spaceCardPaddingTB / 2),
                        child: Row(
                          children: [
                            FlyText.main35('开学日期  ',
                                color:
                                    themeProvider.colorNavText.withOpacity(0.6)),
                            Expanded(
                              child: FlyText.main35(
                                  picked == null
                                      ? '点击选择'
                                      : '${picked.year}-${picked.month}-${picked.day}',
                                  textAlign: TextAlign.right,
                                  color: picked == null
                                      ? themeProvider.colorNavText.withOpacity(0.35)
                                      : themeProvider.colorNavText),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Row(
                      children: [
                        FlyText.main35('考试周  ',
                            color: themeProvider.colorNavText.withOpacity(0.6)),
                        Expanded(child: Container()),
                        IconButton(
                          onPressed: () =>
                              setDState(() => examWeek = (examWeek > 0 ? examWeek - 1 : 0)),
                          icon: Icon(Icons.remove_circle_outline,
                              size: fontSizeMain40 * 1.1,
                              color: themeProvider.colorNavText.withOpacity(0.5)),
                        ),
                        FlyText.main35(examWeek == 0 ? '未设置' : '第$examWeek周',
                            color: examWeek == 0
                                ? themeProvider.colorNavText.withOpacity(0.35)
                                : themeProvider.colorMain),
                        IconButton(
                          onPressed: () =>
                              setDState(() => examWeek = examWeek + 1),
                          icon: Icon(Icons.add_circle_outline,
                              size: fontSizeMain40 * 1.1,
                              color: themeProvider.colorNavText.withOpacity(0.5)),
                        ),
                      ],
                    )
                  ],
                ),
                actions: [
                  FlatButton(
                      onPressed: () => Navigator.pop(context, false),
                      child: FlyText.mainTip40('取消')),
                  FlatButton(
                      onPressed: () => Navigator.pop(context, true),
                      child: FlyText.main40('保存', color: themeProvider.colorMain)),
                ],
);
            })));
    if (ok != true) return;
    if (nameController.text.trim().isEmpty || picked == null) {
      showToast('名称与开学日期不能为空');
      return;
    }
    var c = _SemesterConfig(
        name: nameController.text.trim(),
        startDate:
            '${picked.year}-${picked.month}-${picked.day}',
        examWeek: examWeek);
    setState(() {
      if (editIndex != null) {
        configs[editIndex] = c;
      } else {
        configs.add(c);
      }
      save();
    });
  }

void deleteAt(int index) async {
    bool ok = await showDialog(
        context: context,
        builder: (context) => Theme(
              data: _dialogTheme(context),
              child: AlertDialog(
              content: FlyText.main40('删除「${configs[index].name}」？'),
              actions: [
                FlatButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: FlyText.mainTip40('取消')),
                FlatButton(
                    onPressed: () => Navigator.pop(context, true),
                    child:
                        FlyText.main40('删除', color: Colors.redAccent)),
              ],
            )));
    if (ok != true) return;
    setState(() {
      configs.removeAt(index);
      save();
    });
  }

//透明磨砂对话框主题(跟随明暗模式，自定义背景下保证可读)
  ThemeData _dialogTheme(BuildContext ctx) {
    var t = Theme.of(ctx);
    bool dark = themeProvider.darkMode;
    Color bg = dark
        ? Color(0xFF26262E).withOpacity(0.97)
        : Colors.white.withOpacity(0.95);
    Color text = dark ? Colors.white : Colors.black87;
    return t.copyWith(
      colorScheme: t.colorScheme.copyWith(
        primary: themeProvider.colorMain,
        onPrimary: Colors.white,
        surface: bg,
        onSurface: text,
      ),
      dialogBackgroundColor: bg,
      dialogTheme: DialogTheme(
          backgroundColor: bg,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(borderRadiusValue))),
      textTheme: t.textTheme.apply(bodyColor: text, displayColor: text),
    );
  }

  @override
  Widget build(BuildContext context) {
    themeProvider = Provider.of<ThemeProvider>(context);
    return FlySubPageScaffold(
      title: FlyText.title45('学期配置',
          color: themeProvider.colorNavText, fontWeight: FontWeight.w600),
      body: SingleChildScrollView(
        physics: BouncingScrollPhysics(),
        padding: EdgeInsets.fromLTRB(spaceCardMarginRL, spaceCardMarginTB,
            spaceCardMarginRL, spaceCardMarginBigTB * 3),
        child: Wrap(
          runSpacing: spaceCardMarginTB,
          children: [
            Center(
              child: FlyText.miniTip30(
                  '保存多套学期配置，换学期一键切换开学日期\n当前使用：$activeDate'),
            ),
            for (int i = 0; i < configs.length; i++) configCard(i, configs[i]),
            InkWell(
              onTap: () => addOrEdit(),
              borderRadius: BorderRadius.circular(borderRadiusValue),
              child: FlyContainer(
                transValue: themeProvider.transCard * 0.6,
                width: double.infinity,
                padding: EdgeInsets.all(spaceCardPaddingTB),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.add_circle_outline,
                        color: themeProvider.colorMain),
                    SizedBox(width: fontSizeTip33 / 2,),
                    FlyText.main35('新建学期配置',
                        color: themeProvider.colorMain),
                  ],
                ),
              ),
            )
          ],
        ),
      ),
    );
  }

Widget configCard(int index, _SemesterConfig c) {
    bool active = activeDate == c.startDate;
    return Dismissible(
      key: ValueKey(c.name + c.startDate),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: EdgeInsets.only(right: spaceCardPaddingRL),
        decoration: BoxDecoration(
            color: Colors.redAccent.withOpacity(0.15),
            borderRadius: BorderRadius.circular(borderRadiusValue)),
        child: Icon(Icons.delete_outline, color: Colors.redAccent),
      ),
      onDismissed: (_) => deleteAt(index),
      child: FlyContainer(
        transValue: themeProvider.transCard,
        width: double.infinity,
        padding: EdgeInsets.fromLTRB(spaceCardPaddingRL, spaceCardPaddingTB,
            spaceCardPaddingRL, spaceCardPaddingTB),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                    child: FlyText.main40(c.name,
                        fontWeight: FontWeight.bold,
                        color: themeProvider.colorNavText)),
                active
                    ? Container(
                        padding:
                            EdgeInsets.symmetric(horizontal: fontSizeTip33),
                        decoration: BoxDecoration(
                            color: themeProvider.colorMain.withOpacity(0.12),
                            borderRadius: BorderRadius.circular(100)),
                        child: FlyText.mini25('使用中',
                            color: themeProvider.colorMain))
                    : InkWell(
                        onTap: () => apply(c),
                        child: Container(
                          padding: EdgeInsets.symmetric(horizontal: fontSizeTip33),
                          decoration: BoxDecoration(
                              color: Theme.of(context).disabledColor,
                              borderRadius: BorderRadius.circular(100)),
                          child: FlyText.mini25('应用',
                              color: themeProvider.colorNavText.withOpacity(0.6)),
                        ),
                      )
              ],
            ),
            SizedBox(height: fontSizeTip33 / 4,),
            FlyText.mini30('开学 ${c.startDate}' +
                (c.examWeek > 0 ? ' · 考试周第${c.examWeek}周' : ''),
                color: themeProvider.colorNavText.withOpacity(0.5)),
            SizedBox(height: fontSizeTip33 / 2,),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                InkWell(
                    onTap: () =>
                        addOrEdit(editItem: c, editIndex: index),
                    child: FlyText.mini30('编辑',
                        color: themeProvider.colorMain.withOpacity(0.8))),
                SizedBox(width: spaceCardPaddingRL,),
                InkWell(
                    onTap: () => deleteAt(index),
                    child: FlyText.mini30('删除',
                        color: Colors.redAccent.withOpacity(0.8))),
              ],
            )
          ],
        ),
      ),
    );
  }
}
