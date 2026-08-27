import 'dart:ui';
import 'package:flutter/services.dart';

import 'package:flutter/material.dart';
import 'package:flying_kxz/flying_ui_kit/loading.dart';
import 'package:flying_kxz/pages/backImage_view.dart';
import 'package:provider/provider.dart';

import 'Theme/theme.dart';
import 'config.dart';

class FlyContainer extends StatefulWidget {
  final Widget child;
  final EdgeInsetsGeometry margin;
  final EdgeInsetsGeometry padding;
  final Decoration decoration;
  final double width;
  final Key key;
  final double transValue;
  FlyContainer(
      {@required this.child, this.margin, this.padding, this.decoration, this.key, this.width, this.transValue});
  @override
  _FlyContainerState createState() => _FlyContainerState();
}

class _FlyContainerState extends State<FlyContainer> {
  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);

    return Container(
      key: widget.key,
      margin: widget.margin,
      width: widget.width,
      padding: widget.padding,
      decoration: widget.decoration??BoxDecoration(
          borderRadius: BorderRadius.circular(borderRadiusValue),
          color: Theme.of(context)
              .cardColor
              .withOpacity(widget.transValue??themeProvider.transCard),
          border: Border.all(
              color: Colors.white.withOpacity(
                  Theme.of(context).brightness == Brightness.dark ? 0.06 : 0.15),
              width: 0.5),
          boxShadow: [
            boxShadowMain
          ]),
      child: widget.child,
    );
  }
}

class FlyNavBackground extends StatefulWidget {
  final Widget child;

  const FlyNavBackground({Key key, @required this.child}) : super(key: key);

  @override
  _FlyNavBackgroundState createState() => _FlyNavBackgroundState();
}

class _FlyNavBackgroundState extends State<FlyNavBackground> {
  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    return Stack(
      children: [
        BackImgView(),
        Positioned.fill(
          child: FlyWidgetBuilder(
            whenFirst: themeProvider.simpleMode,
            firstChild: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: themeProvider.blurBack,sigmaY: themeProvider.blurBack),
                child: Container(color: Colors.white.withOpacity(themeProvider.transBack),)),
            secondChild: ClipRect(
              //背景过滤器
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: themeProvider.blurBack,sigmaY: themeProvider.blurBack),
                child: Container(
                  color: Colors.black.withOpacity(themeProvider.transBack),
                ),
              ),
            ),
          ),
        ),
        widget.child,
      ],
    );
  }
}





///子页面通用透明脚手架：与主页签完全一致的模糊背景观感
class FlySubPageScaffold extends StatelessWidget {
  final Widget body;
  final Widget title;
  final List<Widget> actions;
  final Widget leading;
  FlySubPageScaffold(
      {@required this.body, @required this.title, this.actions, this.leading});
  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    return FlyNavBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          centerTitle: true,
          systemOverlayStyle: themeProvider.simpleMode
              ? SystemUiOverlayStyle.dark
              : SystemUiOverlayStyle.light,
          leading: leading ??
              BackButton(color: themeProvider.colorNavText),
          title: title,
          actions: actions ?? const <Widget>[],
        ),
        body: body,
      ),
    );
  }
}