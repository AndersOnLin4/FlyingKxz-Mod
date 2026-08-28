// Copyright (c) 2026 AndersOnLin4-Design. Licensed under the MIT License.
// 图片框选页 - 自由调整框选区域(不裁剪原图)，默认全图或屏幕比例
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flying_kxz/flying_ui_kit/Text/text.dart';

class ImagePositionPage extends StatefulWidget {
  final String value;
  final double defaultAspect; //默认框显示比例(宽/高)，null=全图，背景传屏幕比例
  final bool viewFirst; //true=先看原图(可缩放)，点"调整显示"再进框选；false=直接框选(背景用)
  final void Function(Alignment origin, double zoom, double aspect, Alignment align, int size) onSelect;

  ImagePositionPage({this.value, this.defaultAspect, this.viewFirst = false, this.onSelect});

  @override
  _ImagePositionPageState createState() => _ImagePositionPageState();
}

class _ImagePositionPageState extends State<ImagePositionPage> {
  bool loading = false;
  bool cropMode = false;
  int _presetSize = 3; //框选形状预设: 0小 1中 2方 3自由

  ui.Image _img;
  Rect _cropRect = Rect.fromLTWH(0.0, 0.0, 1.0, 1.0); //归一化0~1

  Rect _startCrop;
  Offset _startPoint;
  String _dragMode = '';

  @override
  void initState() {
    super.initState();
    cropMode = !widget.viewFirst;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && cropMode) _loadImage();
    });
  }

  //四种预设形状：直接设定框选区域比例(与矿信通卡片形状对应)
  void _applyPreset(int size) {
    _presetSize = size;
    if (_img == null) {
      setState(() {});
      return;
    }
    final Ai = _img.width / _img.height;
    if (size == 3) {
      _cropRect = Rect.fromLTWH(0.0, 0.0, 1.0, 1.0);
      setState(() {});
      return;
    }
    double target = size == 0 ? 0.6 : (size == 1 ? 1.2 : 1.0); //显示宽高比
    final k = target / Ai; //归一化框的宽高比 rw/rh
    double rw, rh;
    if (k >= 1.0) {
      rw = 1.0;
      rh = 1.0 / k;
    } else {
      rh = 1.0;
      rw = k;
    }
    setState(() {
      _cropRect = Rect.fromLTWH((1 - rw) / 2, (1 - rh) / 2, rw, rh);
    });
  }

  Widget _imgWidget({BoxFit fit = BoxFit.cover}) {
    if (widget.value.startsWith('images/')) {
      return Image.asset(widget.value, fit: fit);
    }
    return Image.file(File(widget.value), fit: fit,
        errorBuilder: (c, s, d) => Container(
            color: Colors.black26,
            child: Center(child: Icon(Icons.broken_image_outlined, color: Colors.white70))));
  }

  Future<void> _loadImage() async {
    if (_img != null || loading) return;
    setState(() => loading = true);
    try {
      Uint8List bytes = widget.value.startsWith('images/')
          ? (await rootBundle.load(widget.value)).buffer.asUint8List()
          : await File(widget.value).readAsBytes();
      final img = await decodeImageFromList(bytes);
      if (mounted) setState(() {
        _img = img;
        loading = false;
        //默认框：全图 或 屏幕比例(占满图片的宽或高)
        if (widget.defaultAspect != null) {
          final Ai = img.width / img.height;
          final k = widget.defaultAspect / Ai; //归一化框的宽高比
          double rw, rh;
          if (k >= 1.0) {
            rw = 1.0;
            rh = 1.0 / k;
          } else {
            rh = 1.0;
            rw = k;
          }
          _cropRect = Rect.fromLTWH((1 - rw) / 2, (1 - rh) / 2, rw, rh);
        }
      });
    } catch (e) {
      if (mounted) setState(() => loading = false);
    }
  }

  //框选确认：不裁剪原图，计算缩放/原点/对齐使框选区域正好填满卡片
  void _confirmCrop() {
    if (_img == null) return;
    final r = _cropRect;
    final Ai = _img.width / _img.height;
    final M = max(r.width, r.height);
    final Kx = max(1.0, r.height / r.width);
    final Ky = max(1.0, r.width / r.height);
    double ox2 = 0.0, oy2 = 0.0, dx2 = 0.0, dy2 = 0.0, z2 = 1.0;
    if (M < 0.999) {
      //子区域：放大到占满卡片，缩放原点保证选区居中
      z2 = (1.0 / M).clamp(1.0, 3.0).toDouble();
      final dz = z2 - 1.0;
      ox2 = -z2 * Kx * (1 - 2 * r.center.dx) / dz;
      oy2 = -z2 * Ky * (1 - 2 * r.center.dy) / dz;
    } else {
      //整行/整列带：用图片对齐平移
      if (Kx > 1.001) dx2 = Kx * (2 * r.center.dx - 1) / (Kx - 1);
      if (Ky > 1.001) dy2 = Ky * (2 * r.center.dy - 1) / (Ky - 1);
    }
    final aspect = (r.width / r.height) * Ai;
    if (widget.onSelect != null) {
      widget.onSelect(Alignment(ox2, oy2), z2, aspect, Alignment(dx2, dy2), _presetSize);
    }
    Navigator.pop(context);
  }

  //框选命中检测：角点>边>内部
  String _hitTest(Rect d, Offset p) {
    const double h = 26.0;
    if ((p - d.topLeft).distance <= h) return 'tl';
    if ((p - d.topRight).distance <= h) return 'tr';
    if ((p - d.bottomLeft).distance <= h) return 'bl';
    if ((p - d.bottomRight).distance <= h) return 'br';
    if ((p.dx - d.left).abs() <= h && p.dy > d.top && p.dy < d.bottom) return 'l';
    if ((p.dx - d.right).abs() <= h && p.dy > d.top && p.dy < d.bottom) return 'r';
    if ((p.dy - d.top).abs() <= h && p.dx > d.left && p.dx < d.right) return 't';
    if ((p.dy - d.bottom).abs() <= h && p.dx > d.left && p.dx < d.right) return 'b';
    if (d.contains(p)) return 'move';
    return 'none';
  }

  Widget _buildCropBody(Size area) {
    if (_img == null) {
      return Center(
          child: loading
              ? CircularProgressIndicator()
              : FlyText.miniTip30('图片加载失败', textAlign: TextAlign.center));
    }
    final fs = min(area.width / _img.width, area.height / _img.height);
    final fitSize = Size(_img.width * fs, _img.height * fs);
    final fitOffset = Offset((area.width - fitSize.width) / 2, (area.height - fitSize.height) / 2);
    final disp = Rect.fromLTWH(
        fitOffset.dx + _cropRect.left * fitSize.width,
        fitOffset.dy + _cropRect.top * fitSize.height,
        _cropRect.width * fitSize.width,
        _cropRect.height * fitSize.height);
    return Stack(children: [
      Positioned(
        left: fitOffset.dx, top: fitOffset.dy,
        width: fitSize.width, height: fitSize.height,
        child: _imgWidget(fit: BoxFit.fill),
      ),
      Positioned.fill(
        child: GestureDetector(
          onPanStart: (d) {
            _startCrop = _cropRect;
            _startPoint = d.localPosition;
            _dragMode = _hitTest(disp, d.localPosition);
          },
          onPanUpdate: (d) {
            if (_dragMode == 'none' || _dragMode == '') return;
            final ndx = (d.localPosition.dx - _startPoint.dx) / fitSize.width;
            final ndy = (d.localPosition.dy - _startPoint.dy) / fitSize.height;
            setState(() {
              final r = _startCrop;
              double L = r.left, T = r.top, Rt = r.right, B = r.bottom;
              switch (_dragMode) {
                case 'tl':
                  L = (r.left + ndx).clamp(0.0, r.right - 0.05).toDouble();
                  T = (r.top + ndy).clamp(0.0, r.bottom - 0.05).toDouble();
                  break;
                case 'tr':
                  Rt = (r.right + ndx).clamp(r.left + 0.05, 1.0).toDouble();
                  T = (r.top + ndy).clamp(0.0, r.bottom - 0.05).toDouble();
                  break;
                case 'bl':
                  L = (r.left + ndx).clamp(0.0, r.right - 0.05).toDouble();
                  B = (r.bottom + ndy).clamp(r.top + 0.05, 1.0).toDouble();
                  break;
                case 'br':
                  Rt = (r.right + ndx).clamp(r.left + 0.05, 1.0).toDouble();
                  B = (r.bottom + ndy).clamp(r.top + 0.05, 1.0).toDouble();
                  break;
                case 't':
                  T = (r.top + ndy).clamp(0.0, r.bottom - 0.05).toDouble();
                  break;
                case 'b':
                  B = (r.bottom + ndy).clamp(r.top + 0.05, 1.0).toDouble();
                  break;
                case 'l':
                  L = (r.left + ndx).clamp(0.0, r.right - 0.05).toDouble();
                  break;
                case 'r':
                  Rt = (r.right + ndx).clamp(r.left + 0.05, 1.0).toDouble();
                  break;
                case 'move':
                  final w = r.width, h = r.height;
                  L = (r.left + ndx).clamp(0.0, 1.0 - w).toDouble();
                  T = (r.top + ndy).clamp(0.0, 1.0 - h).toDouble();
                  Rt = L + w;
                  B = T + h;
                  break;
              }
              if (Rt - L < 0.05) { Rt = L + 0.05; }
              if (B - T < 0.05) { B = T + 0.05; }
              _cropRect = Rect.fromLTRB(L, T, Rt, B);
            });
          },
          child: CustomPaint(painter: _CropPainter(rect: disp, area: area, accent: Color(0xFF4FC3F7))),
        ),
      ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: BackButton(color: Colors.white),
        actions: cropMode
            ? [
                Padding(
                  padding: EdgeInsets.only(right: 8),
                  child: InkWell(
                    onTap: () => setState(() {
                      _cropRect = Rect.fromLTWH(0.0, 0.0, 1.0, 1.0);
                    }),
                    child: Center(child: FlyText.main40('重置', color: Colors.white)),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.only(right: 16),
                  child: InkWell(
                    onTap: () {
                      if (loading) return;
                      _confirmCrop();
                    },
                    child: Center(child: FlyText.main40('完成', color: Color(0xFF4FC3F7))),
                  ),
                ),
              ]
            : [
                //查看模式：点击进入框选调整
                Padding(
                  padding: EdgeInsets.only(right: 16),
                  child: InkWell(
                    onTap: () {
                      setState(() => cropMode = true);
                      _loadImage();
                    },
                    child: Center(child: FlyText.main40('调整显示', color: Color(0xFF4FC3F7))),
                  ),
                ),
              ],
      ),
      body: cropMode
          ? Column(children: [
              Expanded(
                child: LayoutBuilder(
                  builder: (ctx, c) => _buildCropBody(Size(c.maxWidth, c.maxHeight)),
                ),
              ),
              //四种预设形状
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 12),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  alignment: WrapAlignment.center,
                  children: [
                    for (int s = 0; s < 4; s++)
                      InkWell(
                        onTap: () => _applyPreset(s),
                        borderRadius: BorderRadius.circular(100),
                        child: Container(
                          padding: EdgeInsets.symmetric(
                              horizontal: 14, vertical: 6),
                          decoration: BoxDecoration(
                              color: _presetSize == s
                                  ? Color(0xFF4FC3F7).withOpacity(0.2)
                                  : Colors.white.withOpacity(0.06),
                              borderRadius: BorderRadius.circular(100),
                              border: Border.all(
                                  color: _presetSize == s
                                      ? Color(0xFF4FC3F7)
                                      : Colors.white24,
                                  width: 1)),
                          child: FlyText.main35(['小', '中', '方', '自由'][s],
                              color: _presetSize == s
                                  ? Color(0xFF4FC3F7)
                                  : Colors.white70),
                        ),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: EdgeInsets.all(12),
                child: FlyText.miniTip30('预设形状一键框选 · 也可拖动四角/边自由调整 · 不裁剪原图', textAlign: TextAlign.center),
              ),
            ])
          //查看模式：默认全览(铺满屏幕比例)，支持放大
          : InteractiveViewer(
              panEnabled: true,
              scaleEnabled: true,
              minScale: 1.0,
              maxScale: 4.0,
              child: Center(
                child: _imgWidget(fit: BoxFit.contain),
              ),
            ),
    );
  }
}

class _CropPainter extends CustomPainter {
  final Rect rect;
  final Size area;
  final Color accent;

  _CropPainter({this.rect, this.area, this.accent});

  @override
  void paint(Canvas canvas, Size size) {
    final fill = Paint()..color = Colors.black.withOpacity(0.55);
    canvas.drawRect(Rect.fromLTRB(0, 0, size.width, rect.top), fill);
    canvas.drawRect(Rect.fromLTRB(0, rect.bottom, size.width, size.height), fill);
    canvas.drawRect(Rect.fromLTRB(0, rect.top, rect.left, rect.bottom), fill);
    canvas.drawRect(Rect.fromLTRB(rect.right, rect.top, size.width, rect.bottom), fill);
    final border = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..color = accent;
    canvas.drawRect(rect, border);
    final handle = Paint()..color = accent;
    const double r = 6.0;
    for (final p in [rect.topLeft, rect.topRight, rect.bottomLeft, rect.bottomRight]) {
      canvas.drawRect(Rect.fromCenter(center: p, width: r * 2, height: r * 2), handle);
    }
    for (final p in [
      Offset(rect.center.dx, rect.top),
      Offset(rect.center.dx, rect.bottom),
      Offset(rect.left, rect.center.dy),
      Offset(rect.right, rect.center.dy),
    ]) {
      canvas.drawRect(Rect.fromCenter(center: p, width: r * 2, height: r * 2), handle);
    }
    final tp = TextPainter(
      text: TextSpan(
        text: ' ${(rect.width / rect.height).toStringAsFixed(2)} ',
        style: TextStyle(color: Colors.white, fontSize: 12, backgroundColor: Colors.black54),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(rect.left, max(0.0, rect.top - tp.height - 4)));
  }

  @override
  bool shouldRepaint(_CropPainter old) => old.rect != rect || old.area != area;
}