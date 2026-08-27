$enc = [Text.UTF8Encoding]::new($false)
$p = "G:\Andersonlin4-Design\Andersonlin4-design 矿小助改版\FlyingKxz-1.4.10-master\lib\pages\navigator_page_child\al_messenger\al_messenger_page.dart"
$content = @'
import 'dart:convert';
import 'dart:io';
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
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

enum AlEntryType { image, link }

class AlEntry {
  String title;
  String value;
  AlEntryType type;
  bool visible;
  int displaySize; // 0=flat 1=rect 2=square
  AlEntry({@required this.title, @required this.value, @required this.type, this.visible = true, this.displaySize = 0});
  Map<String, dynamic> toJson() => {'title': title, 'value': value, 'type': type.index, 'vis': visible, 'sz': displaySize};
  static AlEntry fromJson(Map<String, dynamic> j) => AlEntry(
      title: j['title']?.toString() ?? '',
      value: j['value']?.toString() ?? '',
      type: (j['type'] ?? 0) == 0 ? AlEntryType.image : AlEntryType.link,
      visible: j['vis'] ?? true,
      displaySize: j['sz'] ?? 0);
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
    _alEntries.add(AlEntry(title: '校园邮箱', value: 'https://mail.cumt.edu.cn/', type: AlEntryType.link));
    _alEntries.add(AlEntry(title: '教务系统', value: 'https://authserver.cumt.edu.cn/authserver/login', type: AlEntryType.link));
    _alSave();
  }
  _alLoaded = true;
}

void _alSave() {
  Prefs.prefs.setString('alEntries', jsonEncode(_alEntries.map((e) => e.toJson()).toList()));
}

List<AlEntry> alVisibleEntries() {
  _alLoad();
  return _alEntries.where((e) => e.visible).toList();
}

// ===== AlMessengerCard: discover page embedded card =====
class AlMessengerCard extends StatefulWidget {
  final VoidCallback onChanged;
  AlMessengerCard({this.onChanged});
  @override
  _AlMessengerCardState createState() => _AlMessengerCardState();
}

class _AlMessengerCardState extends State<AlMessengerCard> {
  ThemeProvider themeProvider;

  @override
  Widget build(BuildContext context) {
    themeProvider = Provider.of<ThemeProvider>(context);
    _alLoad();
    var visible = alVisibleEntries();
    return FlyContainer(
      transValue: themeProvider.transCard,
      width: double.infinity,
      padding: EdgeInsets.all(spaceCardPaddingRL),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            FlyText.main35('AL矿信通',
                fontWeight: FontWeight.bold,
                color: themeProvider.colorNavText.withOpacity(0.7)),
            Expanded(child: Container()),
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
          ]),
          SizedBox(height: spaceCardPaddingTB),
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

  Widget _buildEntryLayout(List<AlEntry> visible) {
    List<Widget> rows = [];
    int i = 0;
    while (i < visible.length) {
      var entry = visible[i];
      bool isImg = entry.type == AlEntryType.image;
      if (isImg && entry.displaySize == 2 &&
          i + 1 < visible.length &&
          visible[i + 1].type == AlEntryType.image &&
          visible[i + 1].displaySize == 2) {
        rows.add(_pairRow(entry, visible[i + 1]));
        i += 2;
      } else {
        rows.add(_fullEntry(entry));
        i += 1;
      }
    }
    return Column(children: rows);
  }

  Widget _pairRow(AlEntry a, AlEntry b) {
    return Padding(
      padding: EdgeInsets.only(bottom: spaceCardPaddingTB / 2),
      child: Row(children: [
        Expanded(child: _imageThumb(a, ScreenUtil().setHeight(160))),
        SizedBox(width: spaceCardPaddingTB / 2),
        Expanded(child: _imageThumb(b, ScreenUtil().setHeight(160))),
      ]),
    );
  }

  Widget _fullEntry(AlEntry entry) {
    bool isImg = entry.type == AlEntryType.image;
    double h = fontSizeMain40 * 3.2;
    if (isImg && entry.displaySize == 1) h = ScreenUtil().setHeight(280);
    if (!isImg) h = fontSizeMain40 * 3.2;
    return Padding(
      padding: EdgeInsets.only(bottom: spaceCardPaddingTB / 2),
      child: InkWell(
        onTap: () => isImg ? _viewImage(context, entry.value) : _openLink(entry.value),
        borderRadius: BorderRadius.circular(borderRadiusValue),
        child: Container(
          width: double.infinity,
          height: h,
          decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(borderRadiusValue),
              boxShadow: [boxShadowMain]),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(borderRadiusValue),
            child: isImg
                ? Stack(fit: StackFit.expand, children: [
                    Image.file(File(entry.value), fit: BoxFit.cover,
                        errorBuilder: (c, s, d) => Container(
                            color: Theme.of(context).disabledColor,
                            child: Center(child: Icon(Icons.broken_image_outlined,
                                color: themeProvider.colorNavText.withOpacity(0.3), size: fontSizeTitle50)))),
                    Positioned(bottom: 0, left: 0, right: 0,
                        child: Container(
                            padding: EdgeInsets.all(spaceCardPaddingTB / 2),
                            decoration: BoxDecoration(
                                gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter,
                                    colors: [Colors.transparent, Colors.black.withOpacity(0.6)])),
                            child: FlyText.main35(entry.title, color: Colors.white, fontWeight: FontWeight.w500))),
                  ])
                : Container(
                    padding: EdgeInsets.symmetric(horizontal: spaceCardPaddingTB),
                    color: Theme.of(context).cardColor.withOpacity(themeProvider.transCard * 0.7),
                    child: Row(children: [
                      Icon(Icons.link_rounded, color: colorExamCard[2], size: fontSizeMain40),
                      SizedBox(width: spaceCardPaddingTB),
                      Expanded(child: FlyText.main35(entry.title, maxLine: 1, fontWeight: FontWeight.w500, color: themeProvider.colorNavText)),
                      Icon(Icons.arrow_forward_ios_rounded, size: fontSizeMain40 * 0.7, color: themeProvider.colorNavText.withOpacity(0.2)),
                    ]),
                  ),
          ),
        ),
      ),
    );
  }

  Widget _imageThumb(AlEntry entry, double h) {
    return InkWell(
      onTap: () => _viewImage(context, entry.value),
      borderRadius: BorderRadius.circular(borderRadiusValue),
      child: Container(
        height: h,
        decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(borderRadiusValue),
            boxShadow: [boxShadowMain]),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(borderRadiusValue),
          child: Stack(fit: StackFit.expand, children: [
            Image.file(File(entry.value), fit: BoxFit.cover,
                errorBuilder: (c, s, d) => Container(
                    color: Theme.of(context).disabledColor,
                    child: Center(child: Icon(Icons.broken_image_outlined,
                        color: themeProvider.colorNavText.withOpacity(0.3))))),
            Positioned(bottom: 0, left: 0, right: 0,
                child: Container(
                    padding: EdgeInsets.all(spaceCardPaddingTB / 3),
                    decoration: BoxDecoration(
                        gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter,
                            colors: [Colors.transparent, Colors.black.withOpacity(0.6)])),
                    child: FlyText.mini30(entry.title, color: Colors.white, maxLine: 1))),
          ]),
        ),
      ),
    );
  }

  void _viewImage(BuildContext context, String path) {
    Navigator.of(context).push(CupertinoPageRoute(
      builder: (context) => Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(backgroundColor: Colors.transparent, elevation: 0, leading: BackButton(color: Colors.white)),
        body: Center(child: InteractiveViewer(child: Image.file(File(path), fit: BoxFit.contain))),
      ),
    ));
  }

  void _openLink(String url) async {
    if (!url.startsWith('http')) url = 'https://' + url;
    try { await launch(url); } catch (e) { showToast('无法打开链接'); }
  }

  void _openDetail(BuildContext context) {
    Navigator.of(context).push(CupertinoPageRoute(
        builder: (context) => AlMessengerDetailPage(onChanged: () { if (mounted) setState(() {}); })));
  }
}

// ===== Detail Page =====
class AlMessengerDetailPage extends StatefulWidget {
  final VoidCallback onChanged;
  AlMessengerDetailPage({this.onChanged});
  @override
  _AlMessengerDetailPageState createState() => _AlMessengerDetailPageState();
}

class _AlMessengerDetailPageState extends State<AlMessengerDetailPage> {
  ThemeProvider themeProvider;

  void _saveRefresh() { _alSave(); widget.onChanged?.call(); setState(() {}); }

  void _addLink() async {
    TextEditingController titleC = TextEditingController();
    TextEditingController urlC = TextEditingController();
    await showFrostedDialog(
      context: context,
      builder: (ctx) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        FlyText.main40('添加链接', fontWeight: FontWeight.bold, color: themeProvider.colorNavText),
        SizedBox(height: fontSizeMini38),
        _input('名称', titleC),
        SizedBox(height: fontSizeMini38 / 2),
        _input('网址', urlC),
        SizedBox(height: fontSizeMini38),
        Row(mainAxisAlignment: MainAxisAlignment.end, children: [
          FlatButton(onPressed: () => Navigator.pop(ctx), child: FlyText.mainTip40('取消')),
          FlatButton(
              onPressed: () {
                String t = titleC.text.trim(), u = urlC.text.trim();
                if (t.isEmpty || u.isEmpty) { showToast('请填写完整'); return; }
                setState(() { _alEntries.add(AlEntry(title: t, value: u, type: AlEntryType.link)); _alSave(); });
                widget.onChanged?.call(); Navigator.pop(ctx);
              },
              child: FlyText.main40('添加', color: themeProvider.colorMain)),
        ]),
      ]),
    );
  }

  void _addImage() async {
    var picker = ImagePicker();
    var picked = await picker.getImage(source: ImageSource.gallery);
    if (picked == null) return;
    var dir = await getApplicationDocumentsDirectory();
    String fileName = 'al_${DateTime.now().millisecondsSinceEpoch}.jpg';
    File saved = await File('${dir.path}/$fileName').writeAsBytes(await File(picked.path).readAsBytes());
    TextEditingController titleC = TextEditingController();
    await showFrostedDialog(
      context: context,
      builder: (ctx) => Column(mainAxisSize: MainAxisSize.min, children: [
        FlyText.main40('命名图片', fontWeight: FontWeight.bold, color: themeProvider.colorNavText),
        SizedBox(height: fontSizeMini38),
        _input('如：校历 / 班车', titleC),
        SizedBox(height: fontSizeMini38),
        Row(mainAxisAlignment: MainAxisAlignment.end, children: [
          FlatButton(onPressed: () => Navigator.pop(ctx), child: FlyText.mainTip40('取消')),
          FlatButton(
              onPressed: () {
                String t = titleC.text.trim();
                if (t.isEmpty) { showToast('请填写名称'); return; }
                setState(() { _alEntries.insert(0, AlEntry(title: t, value: saved.path, type: AlEntryType.image)); _alSave(); });
                widget.onChanged?.call(); Navigator.pop(ctx);
              },
              child: FlyText.main40('保存', color: themeProvider.colorMain)),
        ]),
      ]),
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

  void _viewImage(String path) {
    Navigator.of(context).push(CupertinoPageRoute(
      builder: (context) => Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(backgroundColor: Colors.transparent, elevation: 0, leading: BackButton(color: Colors.white)),
        body: Center(child: InteractiveViewer(child: Image.file(File(path), fit: BoxFit.contain))),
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
                color: themeProvider.colorNavText, fontWeight: FontWeight.w600)),
        body: Column(children: [
          Padding(
            padding: EdgeInsets.fromLTRB(spaceCardMarginRL, spaceCardPaddingTB / 2, spaceCardMarginRL, 0),
            child: Row(children: [
              FlyText.miniTip30('左滑删除 · 勾选展示 · 长按拖动排序'),
              Expanded(child: Container()),
              InkWell(onTap: _addLink, child: Icon(Icons.link_rounded, size: fontSizeMain40 * 1.1, color: themeProvider.colorMain)),
              SizedBox(width: spaceCardPaddingTB),
              InkWell(onTap: _addImage, child: Icon(Icons.image_outlined, size: fontSizeMain40 * 1.1, color: themeProvider.colorMain)),
            ]),
          ),
          Expanded(
            child: _alEntries.isEmpty
                ? Center(child: FlyText.miniTip30('暂无收藏\n点右上角添加', textAlign: TextAlign.center))
                : ReorderableListView.builder(
                    physics: BouncingScrollPhysics(),
                    padding: EdgeInsets.fromLTRB(spaceCardMarginRL, spaceCardPaddingTB, spaceCardMarginRL, spaceCardMarginBigTB * 3),
                    itemCount: _alEntries.length,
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
        ]),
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
        margin: EdgeInsets.only(bottom: spaceCardPaddingTB / 2),
        decoration: BoxDecoration(
            color: Colors.redAccent.withOpacity(0.15),
            borderRadius: BorderRadius.circular(borderRadiusValue)),
        child: Icon(Icons.delete_outline, color: Colors.redAccent),
      ),
      onDismissed: (_) {
        setState(() => _alEntries.removeAt(index));
        _alSave(); widget.onChanged?.call(); showToast('已删除');
      },
      child: Container(
        margin: EdgeInsets.only(bottom: spaceCardPaddingTB / 2),
        decoration: BoxDecoration(
            color: Theme.of(context).cardColor.withOpacity(themeProvider.transCard),
            borderRadius: BorderRadius.circular(borderRadiusValue),
            border: Border.all(color: Colors.white.withOpacity(0.06), width: 0.5)),
        child: Row(children: [
          ReorderableDragStartListener(
            index: index,
            child: Padding(
                padding: EdgeInsets.all(spaceCardPaddingTB / 2),
                child: Icon(Icons.drag_indicator_rounded, size: fontSizeMain40, color: themeProvider.colorNavText.withOpacity(0.25)))),
          InkWell(
            onTap: () { setState(() => entry.visible = !entry.visible); _alSave(); widget.onChanged?.call(); },
            child: Padding(
                padding: EdgeInsets.all(spaceCardPaddingTB / 2),
                child: Icon(entry.visible ? Icons.check_box_rounded : Icons.check_box_outline_blank_rounded,
                    size: fontSizeMain40 * 1.1,
                    color: entry.visible ? themeProvider.colorMain : themeProvider.colorNavText.withOpacity(0.25)))),
          InkWell(
            onTap: () => isImg ? _viewImage(entry.value) : _openLink(entry.value),
            child: Container(
                width: fontSizeMini38 * 2.5,
                height: fontSizeMini38 * 2.5,
                decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(borderRadiusValue * 0.5),
                    color: isImg ? themeProvider.colorMain.withOpacity(0.1) : colorExamCard[2].withOpacity(0.12)),
                child: isImg
                    ? ClipRRect(borderRadius: BorderRadius.circular(borderRadiusValue * 0.5),
                        child: Image.file(File(entry.value), fit: BoxFit.cover,
                            errorBuilder: (c, s, d) => Icon(Icons.broken_image_outlined, color: themeProvider.colorNavText.withOpacity(0.3), size: fontSizeMain40)))
                    : Icon(Icons.link_rounded, color: colorExamCard[2], size: fontSizeMain40))),
            SizedBox(width: spaceCardPaddingTB / 2),
            Expanded(
              child: InkWell(
                onTap: () => isImg ? _viewImage(entry.value) : _openLink(entry.value),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  FlyText.main35(entry.title, maxLine: 1, fontWeight: FontWeight.w500, color: themeProvider.colorNavText),
                  if (!isImg) FlyText.mini25(entry.value, maxLine: 1, color: themeProvider.colorNavText.withOpacity(0.3)),
                  if (isImg) SizedBox(height: fontSizeTip33 / 4),
                  if (isImg) Wrap(spacing: fontSizeTip33 / 2, children: [
                    for (int sz = 0; sz < 3; sz++)
                      InkWell(
                        onTap: () { setState(() => entry.displaySize = sz); _alSave(); widget.onChanged?.call(); },
                        borderRadius: BorderRadius.circular(100),
                        child: Container(
                            padding: EdgeInsets.symmetric(horizontal: fontSizeTip33 / 2, vertical: fontSizeTip33 / 5),
                            decoration: BoxDecoration(
                                color: entry.displaySize == sz ? themeProvider.colorMain.withOpacity(0.15) : Colors.transparent,
                                borderRadius: BorderRadius.circular(100)),
                            child: FlyText.mini25(['扁条', '长方', '方形'][sz],
                                color: entry.displaySize == sz ? themeProvider.colorMain : themeProvider.colorNavText.withOpacity(0.35)))),
                  ]),
                ]),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}
'@
[System.IO.File]::WriteAllText($p, $content, $enc)
Write-Output "written $($content.Length) chars"
