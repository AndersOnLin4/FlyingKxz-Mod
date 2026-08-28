//背景图片
import 'package:flutter/cupertino.dart';
import 'package:flying_kxz/flying_ui_kit/config.dart';

GlobalKey<BackImgViewState> backImgViewKey = new GlobalKey<BackImgViewState>();
class BackImgView extends StatefulWidget {
  @override
  BackImgViewState createState() => BackImgViewState();
}
class BackImgViewState extends State<BackImgView> {
  void refresh() => setState(() {});
  @override
  Widget build(BuildContext context) {
    return backImgFile==null?Positioned.fill(
      child: Transform.scale(scale: bgZoom, alignment: Alignment(bgOx, bgOy),
        child: Image.asset("images/background.png",fit: BoxFit.cover, alignment: Alignment(bgDx, bgDy))),
    ):Positioned.fill(
      child: Transform.scale(scale: bgZoom, alignment: Alignment(bgOx, bgOy),
        child: Image.file(backImgFile,fit: BoxFit.cover, alignment: Alignment(bgDx, bgDy))),
    );
  }
}