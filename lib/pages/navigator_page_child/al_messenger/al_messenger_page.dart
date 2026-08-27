//AL矿信通 - 自定义信息收藏卡片
//存储校园相关照片(校历/班车)和链接(邮箱/教务),快速查看/跳转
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

//跳转
void toAlMessengerPage(BuildContext context) {
  Navigator.of(context)
      .push(CupertinoPageRoute(builder: (context) => AlMessengerPage()));
}

///收藏条目类型
enum AlEntryType { image, link }

class AlEntry {
  String title;
  String value;//图片路径 或 URL
  AlEntryType type;
  AlEntry({@required this.title, @required this.value, @required this.type});
  Map<String,dynamic> toJson() =>
      {'title':title,'value':value,'type':type.index};
  static AlEntry fromJson(Map<String,dynamic> j) => AlEntry(
      title: j['t']?.toString()??'',
      value: j['v']?.toString()??'',
      type: (j['ty']??0)==0?AlEntryType.image:AlEntryType.link);
}

class AlMessengerPage extends StatefulWidget {
  @override
  _AlMessengerPageState createState() => _AlMessengerPageState();
}

class _AlMessengerPageState extends State<AlMessengerPage> {
  ThemeProvider themeProvider;
  List<AlEntry> entries = [];

  @override
  void initState() {
    super.initState();
    _load();
    _seedDefaults();
  }

  void _load() {
    String s = Prefs.semesterConfigs;//占位防止null
    String data = Prefs.roomData;//占位
    //使用独立存储key
    String saved = Prefs.todoTemplates;//暂时复用后续改
    //实际使用 prefs.getString('alEntries')
    String raw = Prefs.prefs.getString('alEntries') ?? '';
    if (raw.isNotEmpty) {
      try {
        var list = jsonDecode(raw) as List;
        entries = list.map((e)=>AlEntry.fromJson(Map<String,dynamic>.from(e))).toList();
      } catch(e) {}
    }
  }

  void _save() {
    Prefs.prefs.setString('alEntries', jsonEncode(entries.map((e)=>e.toJson()).toList()));
  }

  //首次使用时预填校园常用信息
  bool _seeded = false;
  void _seedDefaults() {
    if(_seeded) return;
    _seeded = true;
    if (entries.isNotEmpty) return;
    //只在完全空白时添加示例提示
  }

  //添加链接
  void _addLink() async {
    TextEditingController titleC = TextEditingController();
    TextEditingController urlC = TextEditingController();
    await showFrostedDialog(
      context: context,
      builder: (ctx) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FlyText.main40('添加链接', fontWeight: FontWeight.bold, color: themeProvider.colorNavText),
          SizedBox(height: fontSizeMini38,),
          _input('名称，如：校园邮箱', titleC),
          SizedBox(height: fontSizeMini38/2,),
          _input('网址，如：https://...', urlC),
          SizedBox(height: fontSizeMini38,),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              FlatButton(onPressed: ()=>Navigator.pop(ctx), child: FlyText.mainTip40('取消')),
              FlatButton(
                  onPressed: () {
                    String title = titleC.text.trim();
                    String url = urlC.text.trim();
                    if(title.isEmpty||url.isEmpty){ showToast('请填写完整'); return; }
                    setState(()=>entries.add(AlEntry(title:title,value:url,type:AlEntryType.link)));
                    _save();
                    Navigator.pop(ctx);
                  },
                  child: FlyText.main40('添加', color: themeProvider.colorMain)),
            ],
          ),
        ],
      ),
    );
  }

  //添加图片
  void _addImage() async {
    var picker = ImagePicker();
    var picked = await picker.getImage(source: ImageSource.gallery);
    if(picked==null) return;
    //复制到应用文档目录
    var dir = await getApplicationDocumentsDirectory();
    String fileName = 'al_${DateTime.now().millisecondsSinceEpoch}.jpg';
    File saved = await File('${dir.path}/$fileName').writeAsBytes(await File(picked.path).readAsBytes());
    TextEditingController titleC = TextEditingController();
    await showFrostedDialog(
      context: context,
      builder: (ctx) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FlyText.main40('命名这张图片', fontWeight: FontWeight.bold, color: themeProvider.colorNavText),
          SizedBox(height: fontSizeMini38,),
          _input('如：校历 / 班车时刻', titleC),
          SizedBox(height: fontSizeMini38,),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              FlatButton(onPressed: ()=>Navigator.pop(ctx), child: FlyText.mainTip40('取消')),
              FlatButton(
                  onPressed: () {
                    String title = titleC.text.trim();
                    if(title.isEmpty){ showToast('请填写名称'); return; }
                    setState(()=>entries.add(AlEntry(title:title,value:saved.path,type:AlEntryType.image)));
                    _save();
                    Navigator.pop(ctx);
                  },
                  child: FlyText.main40('保存', color: themeProvider.colorMain)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _input(String hint, TextEditingController c) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: spaceCardPaddingRL/2),
      decoration: BoxDecoration(
          color: Theme.of(context).disabledColor.withOpacity(0.5),
          borderRadius: BorderRadius.circular(borderRadiusValue)),
      child: TextField(
        controller: c,
        autofocus: true,
        style: TextStyle(fontSize: fontSizeMain40, color: themeProvider.colorNavText),
        decoration: InputDecoration(
            isDense: true, border: InputBorder.none, hintText: hint,
            hintStyle: TextStyle(fontSize: fontSizeMain40, color: themeProvider.colorNavText.withOpacity(0.3))),
      ),
    );
  }

  //查看图片(全屏)
  void _viewImage(String path) {
    Navigator.of(context).push(CupertinoPageRoute(
      builder: (context) => Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(backgroundColor: Colors.transparent, elevation: 0,
            leading: BackButton(color: Colors.white)),
        body: Center(child: InteractiveViewer(child: Image.file(File(path), fit: BoxFit.contain))),
      ),
    ));
  }

  //打开链接
  void _openLink(String url) async {
    if(!url.startsWith('http')) url = 'https://'+url;
    try { await launch(url); } catch(e) { showToast('无法打开链接'); }
  }

  @override
  Widget build(BuildContext context) {
    themeProvider = Provider.of<ThemeProvider>(context);
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        leading: BackButton(color: themeProvider.colorNavText),
        title: FlyText.title45('AL矿信通',
            color: themeProvider.colorNavText, fontWeight: FontWeight.w600),
      ),
      body: SingleChildScrollView(
        physics: BouncingScrollPhysics(),
        padding: EdgeInsets.fromLTRB(spaceCardMarginRL, spaceCardMarginTB,
            spaceCardMarginRL, spaceCardMarginBigTB*5),
        child: Wrap(
          runSpacing: spaceCardMarginTB,
          children: [
            Center(child: FlyText.miniTip30('收藏校园照片和链接，快速查看/跳转')),
            for(var entry in entries) _entryCard(entry),
            Row(
              children: [
                Expanded(child: _addButton('添加链接', Icons.link_rounded, ()=>_addLink())),
                SizedBox(width: spaceCardPaddingTB,),
                Expanded(child: _addButton('添加图片', Icons.image_outlined, ()=>_addImage())),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _addButton(String text, IconData icon, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(borderRadiusValue),
      child: FlyContainer(
        transValue: themeProvider.transCard*0.5,
        padding: EdgeInsets.symmetric(vertical: spaceCardPaddingTB),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: fontSizeMain40, color: themeProvider.colorMain),
            SizedBox(width: fontSizeTip33/3,),
            FlyText.main35(text, color: themeProvider.colorMain),
          ],
        ),
      ),
    );
  }

  Widget _entryCard(AlEntry entry) {
    bool isImage = entry.type == AlEntryType.image;
    return Dismissible(
      key: ValueKey(entry.title+entry.value),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: EdgeInsets.only(right: spaceCardPaddingRL),
        decoration: BoxDecoration(
            color: Colors.redAccent.withOpacity(0.15),
            borderRadius: BorderRadius.circular(borderRadiusValue)),
        child: Icon(Icons.delete_outline, color: Colors.redAccent),
      ),
      onDismissed: (_) {
        setState(()=>entries.remove(entry));
        _save();
        showToast('已删除');
      },
      child: InkWell(
        onTap: ()=> isImage ? _viewImage(entry.value) : _openLink(entry.value),
        onLongPress: () {
          //编辑标题
          TextEditingController c = TextEditingController(text: entry.title);
          showFrostedDialog(context: context, builder:(ctx)=>Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              FlyText.main40('重命名', fontWeight: FontWeight.bold, color: themeProvider.colorNavText),
              SizedBox(height: fontSizeMini38,),
              _input('新名称', c),
              SizedBox(height: fontSizeMini38,),
              Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                FlatButton(onPressed:()=>Navigator.pop(ctx), child: FlyText.mainTip40('取消')),
                FlatButton(onPressed:(){
                  if(c.text.trim().isNotEmpty){ setState(()=>entry.title=c.text.trim()); _save(); }
                  Navigator.pop(ctx);
                }, child: FlyText.main40('保存', color: themeProvider.colorMain)),
              ]),
            ],
          ));
        },
        borderRadius: BorderRadius.circular(borderRadiusValue),
        child: FlyContainer(
          transValue: themeProvider.transCard,
          padding: EdgeInsets.all(spaceCardPaddingTB),
          child: Row(
            children: [
              //缩略图/图标
              Container(
                width: fontSizeMini38*3,
                height: fontSizeMini38*3,
                decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(borderRadiusValue*0.6),
                    color: isImage
                        ? themeProvider.colorMain.withOpacity(0.12)
                        : colorExamCard[2].withOpacity(0.12)),
                child: isImage
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(borderRadiusValue*0.6),
                        child: Image.file(File(entry.value), fit: BoxFit.cover, errorBuilder:(c,s,d)=>Icon(Icons.broken_image_outlined,color: themeProvider.colorNavText.withOpacity(0.3))))
                    : Icon(Icons.link_rounded, color: colorExamCard[2], size: fontSizeMain40*1.2),
              ),
              SizedBox(width: spaceCardPaddingTB,),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FlyText.main35(entry.title, maxLine: 1,
                        fontWeight: FontWeight.w500,
                        color: themeProvider.colorNavText),
                    if(!isImage)
                      FlyText.mini25(entry.value,
                          maxLine: 1,
                          color: themeProvider.colorNavText.withOpacity(0.35)),
                  ],
                ),
              ),
              Icon(isImage?Icons.photo_outlined:Icons.open_in_new_rounded,
                  size: fontSizeMain40*0.9,
                  color: themeProvider.colorNavText.withOpacity(0.25)),
            ],
          ),
        ),
      ),
    );
  }
}
