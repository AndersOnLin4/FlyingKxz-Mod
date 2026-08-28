// Copyright (c) 2026 AndersOnLin4-Design. Licensed under the MIT License.
// AL矿信通 - 发现页内嵌大卡片 + 独立详情页(信息库管理)
// 链接固定扁条，图片支持尺寸预设，信息库支持拖动排序
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flying_kxz/flying_ui_kit/Text/text.dart';
import 'package:flying_kxz/flying_ui_kit/Theme/theme.dart';
import 'package:flying_kxz/flying_ui_kit/config.dart';
import 'package:flying_kxz/flying_ui_kit/container.dart';
import 'package:flying_kxz/flying_ui_kit/my_bottom_sheet.dart';
import 'package:flying_kxz/flying_ui_kit/toast.dart';
import 'package:flying_kxz/Model/prefs.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flying_kxz/pages/crop/image_position_page.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

enum AlEntryType { image, link }

class AlEntry {
  String title;
  String value;
  AlEntryType type;
  bool visible;
  int displaySize; // 0扁条 1长方形 2方形（仅图片有效，旧数据兼容）
  double dx; //图片对齐X(-1~1，cover溢出内平移)
  double dy; //图片对齐Y
  double ox; //缩放原点X(-1~1)
  double oy; //缩放原点Y
  double z; //显示缩放(1~3)
  double aspect; //卡片宽高比(宽/高)，0=未知(旧数据)
  AlEntry({@required this.title, @required this.value, @required this.type, this.visible = true, this.displaySize = 0, this.dx = 0.0, this.dy = 0.0, this.ox = 0.0, this.oy = 0.0, this.z = 1.0, this.aspect = 0.0});
  Map<String, dynamic> toJson() => {'title': title, 'value': value, 'type': type.index, 'vis': visible, 'sz': displaySize, 'ox': dx, 'oy': dy, 'sx': ox, 'sy': oy, 'oz': z, 'oa': aspect};
  static AlEntry fromJson(Map<String, dynamic> j) => AlEntry(
      title: j['title']?.toString() ?? '',
      value: j['value']?.toString() ?? '',
      type: (j['type'] ?? 0) == 0 ? AlEntryType.image : AlEntryType.link,
      visible: j['vis'] ?? true,
      displaySize: j['sz'] ?? 0,
      dx: (j['ox'] ?? 0.0).toDouble(),
      dy: (j['oy'] ?? 0.0).toDouble(),
      ox: (j['sx'] ?? 0.0).toDouble(),
      oy: (j['sy'] ?? 0.0).toDouble(),
      z: (j['oz'] ?? 1.0).toDouble(),
      aspect: (j['oa'] ?? 0.0).toDouble());
}

List<AlEntry> _alEntries = [];
bool _alLoaded = false;

void _alLoad() {
  if (_alLoaded) return;
  String raw = Prefs.prefs.getString('alEntries') ?? '';
  if (raw.isNotEmpty) {
    try {
      var list = jsonDecode(raw) as List;
      _alEntries = list.map((e) => AlEntry.fromJson(Map<String, dynamic>.from(e))).toList();
    } catch (e) {}
  }
  if (_alEntries.isEmpty) {
    _alEntries.addAll([
      AlEntry(title: '校历', value: 'images/al_calendar.jpg', type: AlEntryType.image, displaySize: 2, aspect: 0.7074),
      AlEntry(title: '班车时刻表', value: 'images/al_bus.jpg', type: AlEntryType.image, displaySize: 2, aspect: 0.7074),
      AlEntry(title: '点我编辑大小', value: 'images/al_calendar.jpg', type: AlEntryType.image, displaySize: 3, aspect: 1.0),
      AlEntry(title: '左滑删除我信息条', value: 'https://example.com', type: AlEntryType.link, visible: false),
      AlEntry(title: '校园邮箱', value: 'https://mail.cumt.edu.cn/', type: AlEntryType.link),
      AlEntry(title: '教务系统', value: 'http://jwxt.cumt.edu.cn/jwglxt/xtgl/login_slogin.html', type: AlEntryType.link),
    ]);
    _alSave();
  }
  _alLoaded = true;
}

void _alSave() {
  Prefs.prefs.setString('alEntries', jsonEncode(_alEntries.map((e) => e.toJson()).toList()));
}

//===== 顶层共用：添加链接/图片(卡片与详情页复用) =====
//添加链接
Future<void> alAddLink(BuildContext ctx, VoidCallback onSaved) async {
  TextEditingController titleC = TextEditingController();
  TextEditingController urlC = TextEditingController();
  final tp = Provider.of<ThemeProvider>(ctx, listen: false);
  await showFrostedDialog(
    context: ctx,
    builder: (dialogCtx) => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FlyText.main40('添加链接', fontWeight: FontWeight.bold, color: tp.colorNavText),
        SizedBox(height: fontSizeMini38,),
        Container(
          padding: EdgeInsets.symmetric(horizontal: spaceCardPaddingRL / 2),
          decoration: BoxDecoration(
              color: Theme.of(dialogCtx).disabledColor.withOpacity(0.5),
              borderRadius: BorderRadius.circular(borderRadiusValue)),
          child: TextField(
            controller: titleC, autofocus: true,
            style: TextStyle(fontSize: fontSizeMain40, color: tp.colorNavText),
            decoration: InputDecoration(
                isDense: true, border: InputBorder.none, hintText: '名称',
                hintStyle: TextStyle(fontSize: fontSizeMain40, color: tp.colorNavText.withOpacity(0.3))),
          ),
        ),
        SizedBox(height: fontSizeMini38 / 2,),
        Container(
          padding: EdgeInsets.symmetric(horizontal: spaceCardPaddingRL / 2),
          decoration: BoxDecoration(
              color: Theme.of(dialogCtx).disabledColor.withOpacity(0.5),
              borderRadius: BorderRadius.circular(borderRadiusValue)),
          child: TextField(
            controller: urlC,
            style: TextStyle(fontSize: fontSizeMain40, color: tp.colorNavText),
            decoration: InputDecoration(
                isDense: true, border: InputBorder.none, hintText: '网址',
                hintStyle: TextStyle(fontSize: fontSizeMain40, color: tp.colorNavText.withOpacity(0.3))),
          ),
        ),
        SizedBox(height: fontSizeMini38,),
        Row(mainAxisAlignment: MainAxisAlignment.end, children: [
          FlatButton(onPressed: () => Navigator.pop(dialogCtx), child: FlyText.mainTip40('取消')),
          FlatButton(
              onPressed: () {
                String t = titleC.text.trim(), u = urlC.text.trim();
                if (t.isEmpty || u.isEmpty) { showToast('请填写完整'); return; }
                _alEntries.add(AlEntry(title: t, value: u, type: AlEntryType.link));
                _alSave();
                onSaved?.call();
                Navigator.pop(dialogCtx);
              },
              child: FlyText.main40('添加', color: tp.colorMain)),
        ]),
      ],
    ),
  );
}

//添加图片
Future<void> alAddImage(BuildContext ctx, VoidCallback onSaved) async {
  var picker = ImagePicker();
  var picked = await picker.getImage(source: ImageSource.gallery);
  if (picked == null) return;
  var dir = await getApplicationDocumentsDirectory();
  String fileName = 'al_${DateTime.now().millisecondsSinceEpoch}.jpg';
  File saved = await File('${dir.path}/$fileName')
      .writeAsBytes(await File(picked.path).readAsBytes());
  double aspect0 = 0.0;
  try {
    final img = await decodeImageFromList(await saved.readAsBytes());
    aspect0 = img.width / img.height;
  } catch (e) {}
  TextEditingController titleC = TextEditingController();
  final tp = Provider.of<ThemeProvider>(ctx, listen: false);
  await showFrostedDialog(
    context: ctx,
    builder: (dialogCtx) => Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        FlyText.main40('命名图片', fontWeight: FontWeight.bold, color: tp.colorNavText),
        SizedBox(height: fontSizeMini38,),
        Container(
          padding: EdgeInsets.symmetric(horizontal: spaceCardPaddingRL / 2),
          decoration: BoxDecoration(
              color: Theme.of(dialogCtx).disabledColor.withOpacity(0.5),
              borderRadius: BorderRadius.circular(borderRadiusValue)),
          child: TextField(
            controller: titleC, autofocus: true,
            style: TextStyle(fontSize: fontSizeMain40, color: tp.colorNavText),
            decoration: InputDecoration(
                isDense: true, border: InputBorder.none, hintText: '如：校历 / 班车',
                hintStyle: TextStyle(fontSize: fontSizeMain40, color: tp.colorNavText.withOpacity(0.3))),
          ),
        ),
        SizedBox(height: fontSizeMini38,),
        Row(mainAxisAlignment: MainAxisAlignment.end, children: [
          FlatButton(onPressed: () => Navigator.pop(dialogCtx), child: FlyText.mainTip40('取消')),
          FlatButton(
              onPressed: () {
                String t = titleC.text.trim();
                if (t.isEmpty) { showToast('请填写名称'); return; }
                _alEntries.insert(0, AlEntry(title: t, value: saved.path, type: AlEntryType.image, aspect: aspect0));
                _alSave();
                onSaved?.call();
                Navigator.pop(dialogCtx);
              },
              child: FlyText.main40('保存', color: tp.colorMain)),
        ]),
      ],
    ),
  );
}

List<AlEntry> alVisibleEntries() {
  _alLoad();
  return _alEntries.where((e) => e.visible).toList();
}

//===== 发现页内嵌大卡片 =====
class AlMessengerCard extends StatefulWidget {
  @override
  _AlMessengerCardState createState() => _AlMessengerCardState();
}

class _AlMessengerCardState extends State<AlMessengerCard> {
  ThemeProvider themeProvider;

  //旧数据/未知比例：懒解析图片尺寸补上aspect
  Future<void> _resolveImageAspect(AlEntry e) async {
    try {
      Uint8List bytes = e.value.startsWith('images/')
          ? (await rootBundle.load(e.value)).buffer.asUint8List()
          : await File(e.value).readAsBytes();
      final img = await decodeImageFromList(bytes);
      e.aspect = img.width / img.height;
      _alSave();
      if (mounted) setState(() {});
    } catch (err) {}
  }

  @override
  Widget build(BuildContext context) {
    themeProvider = Provider.of<ThemeProvider>(context);
    var visible = alVisibleEntries();
    for (final e in visible) {
      if (e.type == AlEntryType.image && e.aspect <= 0.0) _resolveImageAspect(e);
    }
    return FlyContainer(
      transValue: themeProvider.transCard,
      width: double.infinity,
      padding: EdgeInsets.all(spaceCardPaddingRL),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              FlyText.main35('AL矿信通',
                  fontWeight: FontWeight.bold,
                  color: themeProvider.colorNavText.withOpacity(0.7)),
              SizedBox(width: spaceCardPaddingTB / 2,),
              Expanded(
                child: FlyText.mini25('你的快捷信息库',
                    maxLine: 1,
                    color: themeProvider.colorNavText.withOpacity(0.35)),
              ),
              //快速新增
              InkWell(
                onTap: () => _quickAdd(context),
                borderRadius: BorderRadius.circular(100),
                child: Container(
                  padding: EdgeInsets.all(fontSizeTip33 / 4),
                  decoration: BoxDecoration(
                      color: themeProvider.colorMain.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(100)),
                  child: Icon(Icons.add_rounded,
                      size: fontSizeMain40 * 1.1,
                      color: themeProvider.colorMain),
                ),
              ),
              SizedBox(width: spaceCardPaddingTB / 2,),
              InkWell(
                onTap: () => _openDetail(context),
                borderRadius: BorderRadius.circular(100),
                child: Container(
                  padding: EdgeInsets.symmetric(horizontal: fontSizeTip33, vertical: fontSizeTip33 / 4),
                  decoration: BoxDecoration(
                      color: themeProvider.colorMain.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(100)),
                  child: FlyText.mini30('信息库 (${_alEntries.length})',
                      color: themeProvider.colorMain),
                ),
              ),
            ],
          ),
          SizedBox(height: spaceCardPaddingTB,),
          if (visible.isEmpty)
            Center(child: Padding(
              padding: EdgeInsets.all(spaceCardPaddingTB),
              child: FlyText.miniTip30('去信息库勾选要展示的内容', textAlign: TextAlign.center),
            ))
          else
            _buildEntryLayout(visible),
        ],
      ),
    );
  }

  //渲染图片（支持asset和file两种来源）
  Widget _entryImage(String value, {BoxFit fit = BoxFit.cover, Alignment alignment = Alignment.center}) {
    if (value.startsWith('images/')) {
      return Image.asset(value, fit: fit, alignment: alignment);
    }
    return Image.file(File(value), fit: fit, alignment: alignment,
        errorBuilder: (c, s, d) => Container(
            color: Theme.of(context).disabledColor,
            child: Center(child: Icon(Icons.broken_image_outlined,
                color: themeProvider.colorNavText.withOpacity(0.3), size: fontSizeTitle50))));
  }

  //智能布局：小框4个/行，中框·方形2个/行，自由全宽，链接扁条
  Widget _buildEntryLayout(List<AlEntry> visible) {
    List<Widget> rows = [];
    int i = 0;
    while (i < visible.length) {
      var e = visible[i];
      if (e.type != AlEntryType.image) {
        rows.add(_compactEntry(e));
        i++;
        continue;
      }
      int sz = e.displaySize;
      if (sz == 0 || sz == 1 || sz == 2) {
        int perRow = (sz == 0) ? 4 : 2;
        List<AlEntry> group = [e];
        int end = i;
        while (group.length < perRow && end + 1 < visible.length) {
          var n = visible[end + 1];
          if (n.type != AlEntryType.image) break;
          int nsz = n.displaySize;
          if (nsz == 0 && sz == 0) {
            group.add(n);
            end++;
          } else if ((nsz == 1 || nsz == 2) && (sz == 1 || sz == 2)) {
            group.add(n);
            end++;
          } else {
            break;
          }
        }
        rows.add(_tileRow(group, sz));
        i = end + 1;
      } else {
        rows.add(_compactEntry(e));
        i++;
      }
    }
    return Column(children: rows);
  }

  //一行平铺的小/中/方形框
  Widget _tileRow(List<AlEntry> group, int sz) {
    double innerW = MediaQuery.of(context).size.width -
        spaceCardMarginRL * 2 -
        spaceCardPaddingRL * 2;
    int perRow = (sz == 0) ? 4 : 2;
    double gap = spaceCardPaddingTB / 2;
    double tileW = (innerW - gap * (perRow - 1)) / perRow;
    return Padding(
      padding: EdgeInsets.only(bottom: gap),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (int k = 0; k < group.length; k++) ...[
            if (k > 0) SizedBox(width: gap,),
            Expanded(child: _tileImage(group[k], sz, tileW)),
          ],
          if (group.length < perRow) Expanded(child: Container()),
        ],
      ),
    );
  }

  //小框(仅名字扁条)/中框(仅名字扁条)/方形(显示图片)
  Widget _tileImage(AlEntry entry, int sz, double tileW) {
    bool showImg = sz == 2;
    //小/中框与链接一样扁，只显示名字
    double h = showImg ? tileW : fontSizeMain40 * 3.2;
    return InkWell(
      onTap: () => _viewImage(context, entry),
      borderRadius: BorderRadius.circular(borderRadiusValue),
      child: Container(
        height: h,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(borderRadiusValue),
            boxShadow: [boxShadowMain],
            color: Theme.of(context).cardColor.withOpacity(themeProvider.transCard)),
        child: showImg
            ? Stack(fit: StackFit.expand, children: [
                Transform.scale(
                  scale: entry.z,
                  alignment: Alignment(entry.ox, entry.oy),
                  child: _entryImage(entry.value,
                      alignment: Alignment(entry.dx, entry.dy)),
                ),
                Positioned(
                    bottom: 0, left: 0, right: 0,
                    child: Container(
                        padding: EdgeInsets.all(4),
                        decoration: BoxDecoration(
                            gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [Colors.transparent, Colors.black.withOpacity(0.6)])),
                        child: FlyText.main40(entry.title,
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            maxLine: 1))),
              ])
            : Padding(
                padding: EdgeInsets.symmetric(horizontal: 6),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.image_outlined,
                        size: fontSizeMain40 * 0.9,
                        color: themeProvider.colorNavText.withOpacity(0.35)),
                    SizedBox(height: fontSizeTip33 / 4,),
                    FlyText.main35(entry.title,
                        maxLine: 1,
                        textAlign: TextAlign.center,
                        fontWeight: FontWeight.w500,
                        color: themeProvider.colorNavText),
                  ],
                ),
              ),
      ),
    );
  }

  //卡片右上角快速新增
  void _quickAdd(BuildContext ctx) {
    showFrostedDialog(
      context: ctx,
      builder: (dialogCtx) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FlyText.main40('新增信息', fontWeight: FontWeight.bold, color: themeProvider.colorNavText),
          SizedBox(height: fontSizeMini38,),
          for (var item in [
            ['添加链接', Icons.link_rounded],
            ['添加图片', Icons.image_outlined],
          ]) ...[
            InkWell(
              onTap: () {
                Navigator.pop(dialogCtx);
                if (item[0] == '添加链接') {
                  alAddLink(ctx, () {
                    if (mounted) setState(() {});
                  });
                } else {
                  alAddImage(ctx, () {
                    if (mounted) setState(() {});
                  });
                }
              },
              borderRadius: BorderRadius.circular(borderRadiusValue),
              child: Container(
                width: double.infinity,
                margin: EdgeInsets.only(bottom: fontSizeMini38 / 2),
                padding: EdgeInsets.all(fontSizeMini38),
                decoration: BoxDecoration(
                    color: themeProvider.colorMain.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(borderRadiusValue)),
                child: Row(children: [
                  Icon(item[1] as IconData, size: fontSizeMain40 * 1.2, color: themeProvider.colorMain),
                  SizedBox(width: spaceCardPaddingTB,),
                  FlyText.main40(item[0] as String, color: themeProvider.colorNavText),
                ]),
              ),
            ),
          ],
        ],
      ),
    );
  }

  void _openDetail(BuildContext context) {
    Navigator.of(context).push(CupertinoPageRoute(
        builder: (context) => AlMessengerDetailPage(onChanged: () { if (mounted) setState(() {}); })));
  }

  Widget _compactEntry(AlEntry entry) {
    bool isImg = entry.type == AlEntryType.image;
    double cardHeight;
    if (!isImg) {
      cardHeight = fontSizeMain40 * 3.2;
    } else if (entry.aspect > 0) {
      //按图片比例显示，保证全图可见（横图变矮、竖图变高）
      double innerW = MediaQuery.of(context).size.width - spaceCardMarginRL * 2 - spaceCardPaddingRL * 2;
      cardHeight = (innerW / entry.aspect).clamp(90.0, 600.0).toDouble();
    } else {
      switch (entry.displaySize) {
        case 0: cardHeight = fontSizeMain40 * 3.2; break;
        case 2: cardHeight = ScreenUtil().setHeight(140); break;
        case 1:
        default: cardHeight = ScreenUtil().setHeight(280); break;
      }
    }
    return Padding(
      padding: EdgeInsets.fromLTRB(0, 0, 0, spaceCardPaddingTB / 2),
      child: InkWell(
        onTap: () => isImg ? _viewImage(context, entry) : _openLink(entry.value),
        borderRadius: BorderRadius.circular(borderRadiusValue),
        child: Container(
          width: double.infinity,
          height: cardHeight,
          decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(borderRadiusValue),
              boxShadow: [boxShadowMain]),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(borderRadiusValue),
            child: isImg
                ? Stack(
                    fit: StackFit.expand,
                    children: [
                      Transform.scale(
                        scale: entry.z,
                        alignment: Alignment(entry.ox, entry.oy),
                        child: _entryImage(entry.value, alignment: Alignment(entry.dx, entry.dy)),
                      ),
                      Positioned(
                        bottom: 0, left: 0, right: 0,
                        child: Container(
                          padding: EdgeInsets.all(spaceCardPaddingTB / 2),
                          decoration: BoxDecoration(
                              gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [Colors.transparent, Colors.black.withOpacity(0.6)]),
                          ),
                          child: FlyText.main40(entry.title,
                              color: Colors.white, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  )
                : Container(
                    padding: EdgeInsets.symmetric(horizontal: spaceCardPaddingTB),
                    color: Theme.of(context).cardColor.withOpacity(themeProvider.transCard * 0.7),
                    child: Row(children: [
                      Icon(Icons.link_rounded, color: colorExamCard[2], size: fontSizeMain40),
                      SizedBox(width: spaceCardPaddingTB,),
                      Expanded(child: FlyText.main35(entry.title, maxLine: 1, fontWeight: FontWeight.w500, color: themeProvider.colorNavText)),
                      Icon(Icons.arrow_forward_ios_rounded, size: fontSizeMain40*0.7, color: themeProvider.colorNavText.withOpacity(0.2)),
                    ],
                  ),
          ),
        ),
      ),
      ),
    );
  }

void _viewImage(BuildContext context, AlEntry entry) {
    Navigator.of(context).push(CupertinoPageRoute(
      builder: (context) => ImagePositionPage(
        value: entry.value,
        viewFirst: true,
        onSelect: (origin, z, aspect, align, size) {
          entry.displaySize = size;
          entry.ox = origin.x;
          entry.oy = origin.y;
          entry.z = z;
          entry.aspect = aspect;
          entry.dx = align.x;
          entry.dy = align.y;
          _alSave();
          if (mounted) setState(() {});
        },
      ),
    ));
  }

  void _openLink(String url) async {
    if (!url.startsWith('http')) url = 'https://' + url;
    try { await launch(url); } catch (e) { showToast('无法打开链接'); }
  }
}

//===== 详情页(信息库管理) =====
class AlMessengerDetailPage extends StatefulWidget {
  final VoidCallback onChanged;
  AlMessengerDetailPage({this.onChanged});
  @override
  _AlMessengerDetailPageState createState() => _AlMessengerDetailPageState();
}

class _AlMessengerDetailPageState extends State<AlMessengerDetailPage> {
  ThemeProvider themeProvider;

  void _saveAndRefresh() {
    _alSave();
    if (widget.onChanged != null) widget.onChanged();
    setState(() {});
  }

  void _addLink() {
    alAddLink(context, () {
      widget.onChanged?.call();
      setState(() {});
    });
  }

  void _addImage() {
    alAddImage(context, () {
      widget.onChanged?.call();
      setState(() {});
    });
  }

  //大号添加按钮(图标+文字)
  Widget _addBigBtn(String label, IconData icon, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(100),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: fontSizeTip33, vertical: fontSizeMini38 / 2),
        decoration: BoxDecoration(
            color: themeProvider.colorMain.withOpacity(0.12),
            borderRadius: BorderRadius.circular(100)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: fontSizeMain40 * 1.2, color: themeProvider.colorMain),
          SizedBox(width: fontSizeTip33 / 2,),
          FlyText.main35('+' + label, color: themeProvider.colorMain, fontWeight: FontWeight.w600),
        ]),
      ),
    );
  }

  Widget _input(String hint, TextEditingController c) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: spaceCardPaddingRL / 2),
      decoration: BoxDecoration(
          color: Theme.of(context).disabledColor.withOpacity(0.5),
          borderRadius: BorderRadius.circular(borderRadiusValue)),
      child: TextField(
        controller: c, autofocus: true,
        style: TextStyle(fontSize: fontSizeMain40, color: themeProvider.colorNavText),
        decoration: InputDecoration(
            isDense: true, border: InputBorder.none, hintText: hint,
            hintStyle: TextStyle(fontSize: fontSizeMain40, color: themeProvider.colorNavText.withOpacity(0.3))),
      ),
    );
  }

void _viewImage(AlEntry entry) {
    Navigator.of(context).push(CupertinoPageRoute(
      builder: (context) => ImagePositionPage(
        value: entry.value,
        viewFirst: true,
        onSelect: (origin, z, aspect, align, size) {
          entry.displaySize = size;
          entry.ox = origin.x;
          entry.oy = origin.y;
          entry.z = z;
          entry.aspect = aspect;
          entry.dx = align.x;
          entry.dy = align.y;
          _alSave();
          widget.onChanged?.call();
          if (mounted) setState(() {});
        },
      ),
    ));
  }

  void _openLink(String url) async {
    if (!url.startsWith('http')) url = 'https://' + url;
    try { await launch(url); } catch (e) { showToast('无法打开链接'); }
  }

  @override
  Widget build(BuildContext context) {
    themeProvider = Provider.of<ThemeProvider>(context);
    _alLoad();
    return FlyNavBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent, elevation: 0, centerTitle: true,
          leading: BackButton(color: themeProvider.colorNavText),
          title: FlyText.title45('AL矿信通 · 信息库',
              color: themeProvider.colorNavText, fontWeight: FontWeight.w600),
        ),
        body: Column(
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(spaceCardMarginRL, spaceCardPaddingTB/2, spaceCardMarginRL, 0),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                FlyText.miniTip30('左滑删除 · 勾选展示 · 长按拖动排序'),
                SizedBox(height: spaceCardPaddingTB/2,),
                Row(children: [
                  _addBigBtn('添加链接', Icons.link_rounded, _addLink),
                  SizedBox(width: spaceCardPaddingTB,),
                  _addBigBtn('添加图片', Icons.image_outlined, _addImage),
                  Expanded(child: Container()),
                ]),
              ]),
            ),
            Expanded(
              child: _alEntries.isEmpty
                  ? Center(child: FlyText.miniTip30('暂无收藏\n点右上角添加', textAlign: TextAlign.center))
                : ReorderableListView.builder(
                    physics: BouncingScrollPhysics(),
                    padding: EdgeInsets.fromLTRB(spaceCardMarginRL, spaceCardPaddingTB, spaceCardMarginRL, spaceCardMarginBigTB*3),
                    itemCount: _alEntries.length,
                    proxyDecorator: (child, index, animation) {
                      return Material(
                        color: Theme.of(context).cardColor.withOpacity(0.95),
                        elevation: 4,
                        borderRadius: BorderRadius.circular(borderRadiusValue),
                        child: child,
                      );
                    },
                    onReorder: (oldIdx, newIdx) {
                        setState(() {
                          if (newIdx > oldIdx) newIdx--;
                          var item = _alEntries.removeAt(oldIdx);
                          _alEntries.insert(newIdx, item);
                        });
                        _alSave(); widget.onChanged?.call();
                      },
                      itemBuilder: (ctx, i) => _entryRow(i, _alEntries[i]),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _entryRow(int index, AlEntry entry) {
    bool isImg = entry.type == AlEntryType.image;
    return Dismissible(
      key: ValueKey(entry.title + entry.value + index.toString()),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: EdgeInsets.only(right: spaceCardPaddingRL),
        margin: EdgeInsets.fromLTRB(0, 0, 0, spaceCardPaddingTB/2),
        decoration: BoxDecoration(
            color: Colors.redAccent.withOpacity(0.15),
            borderRadius: BorderRadius.circular(borderRadiusValue)),
        child: Icon(Icons.delete_outline, color: Colors.redAccent),
      ),
      onDismissed: (_) {
        setState(() => _alEntries.removeAt(index));
        _alSave(); widget.onChanged?.call();
        showToast('已删除');
      },
      child: Container(
        margin: EdgeInsets.fromLTRB(0, 0, 0, spaceCardPaddingTB/2),
        decoration: BoxDecoration(
            color: Theme.of(context).cardColor.withOpacity(themeProvider.transCard),
            borderRadius: BorderRadius.circular(borderRadiusValue),
            border: Border.all(color: Colors.white.withOpacity(0.06), width: 0.5)),
        child: Row(
          children: [
            //拖动手柄
            ReorderableDragStartListener(
              index: index,
              child: Padding(
                padding: EdgeInsets.all(spaceCardPaddingTB/2),
                child: Icon(Icons.drag_indicator_rounded,
                    size: fontSizeMain40, color: themeProvider.colorNavText.withOpacity(0.25)),
              ),
            ),
            //勾选框
            InkWell(
              onTap: () { setState(()=>entry.visible=!entry.visible); _alSave(); widget.onChanged?.call(); },
              child: Padding(
                padding: EdgeInsets.all(spaceCardPaddingTB/2),
                child: Icon(
                  entry.visible ? Icons.check_box_rounded : Icons.check_box_outline_blank_rounded,
                  size: fontSizeMain40*1.1,
                  color: entry.visible ? themeProvider.colorMain : themeProvider.colorNavText.withOpacity(0.25)),
              ),
            ),
            //缩略图/图标
            InkWell(
              onTap: () => isImg ? _viewImage(entry) : _openLink(entry.value),
              child: Container(
                width: fontSizeMini38*2.5,
                height: fontSizeMini38*2.5,
                decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(borderRadiusValue*0.5),
                    color: isImg ? themeProvider.colorMain.withOpacity(0.1) : colorExamCard[2].withOpacity(0.12)),
                child: isImg
                    ? ClipRRect(borderRadius: BorderRadius.circular(borderRadiusValue*0.5),
                        child: Image.file(File(entry.value), fit: BoxFit.cover, alignment: Alignment(entry.dx, entry.dy),
                            errorBuilder:(c,s,d)=>Icon(Icons.broken_image_outlined,color: themeProvider.colorNavText.withOpacity(0.3),size:fontSizeMain40)))
                    : Icon(Icons.link_rounded, color: colorExamCard[2], size: fontSizeMain40),
              ),
            ),
            SizedBox(width: spaceCardPaddingTB/2,),
            //标题+尺寸切换(仅图片)
            Expanded(
              child: InkWell(
                onTap: () => isImg ? _viewImage(entry) : _openLink(entry.value),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  FlyText.main35(entry.title, maxLine: 1, fontWeight: FontWeight.w500, color: themeProvider.colorNavText),
                  if(!isImg) FlyText.mini25(entry.value, maxLine: 1, color: themeProvider.colorNavText.withOpacity(0.3)),
                  if(isImg) SizedBox(height: fontSizeTip33/4,),
                  if(isImg) Wrap(spacing: fontSizeTip33/2, children: [
                    for(int sz=0; sz<4; sz++)
                      InkWell(
                        onTap:(){ setState(()=>entry.displaySize=sz); _alSave(); widget.onChanged?.call(); },
                        borderRadius:BorderRadius.circular(100),
                        child:Container(
                          padding:EdgeInsets.symmetric(horizontal:fontSizeTip33/2,vertical:fontSizeTip33/5),
                          decoration:BoxDecoration(
                            color:entry.displaySize==sz?themeProvider.colorMain.withOpacity(0.15):Colors.transparent,
                            borderRadius:BorderRadius.circular(100),
                          ),
                          child:FlyText.mini25(['小','中','方形','自由'][sz],
                              color:entry.displaySize==sz?themeProvider.colorMain:themeProvider.colorNavText.withOpacity(0.35)),
                        ),
                      ),
                  ]),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
