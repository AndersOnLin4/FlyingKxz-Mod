// Copyright (c) 2026 AndersOnLin4-Design. Licensed under the MIT License.
// See LICENSE-MIT in the repository root for details.

//数据导出工具：CSV/截图分享(全部本地生成，不上传网络)
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flying_kxz/flying_ui_kit/toast.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

class ExportUtil {
  //把文本写入临时文件并调起系统分享
  static Future<void> shareTextFile(
      String content, String fileName, String subject) async {
    try {
      var dir = await getApplicationDocumentsDirectory();
      File f = File('${dir.path}/' + fileName);
      //UTF-8 BOM 保证Excel打开中文不乱码
      await f.writeAsString('\uFEFF' + content, flush: true);
      await Share.shareFiles([f.path], text: subject);
    } catch (e) {
      showToast('导出失败：' + e.toString());
    }
  }

  //待办列表CSV
  static String todosCsv(List<dynamic> todos, Map<int, String> goalNames) {
    StringBuffer sb = StringBuffer();
    sb.writeln('内容,等级,状态,截止时间,提醒时间,周期,关联目标,完成时间');
    for (var t in todos) {
      String status = t.done ? '已完成' : (t.overdue ? '已过期' : '未完成');
      sb.write(_esc(t.title) + ',');
      sb.write((t.priority ?? 0).toString() + ',');
      sb.write(status + ',');
      sb.write(_dt(t.deadline) + ',');
      sb.write(_dt(t.remindTime) + ',');
      int rt = t.repeatType ?? 0;
      sb.write(rt == 0 ? '' : ['每天', '每周', '每月'][rt - 1] + ',');
      sb.write(goalNames[t.goalId] ?? '');
      sb.write(',');
      sb.writeln(_dt(t.doneTime));
    }
    return sb.toString();
  }

  //番茄会话CSV
  static String pomodoroCsv(List<dynamic> sessions) {
    StringBuffer sb = StringBuffer();
    sb.writeln('日期,专注分钟,标签,绑定任务');
    for (var s in sessions) {
      sb.writeln([
        s['d'] ?? '',
        (s['m'] ?? 0).toString(),
        _esc((s['tag'] ?? '').toString()),
        _esc((s['todo'] ?? '').toString())
      ].join(','));
    }
    return sb.toString();
  }

  static String _esc(String s) {
    if (s == null) return '';
    if (s.contains(',') || s.contains('"') || s.contains('\n')) {
      return '"' + s.replaceAll('"', '""') + '"';
    }
    return s;
  }

  static String _dt(DateTime d) {
    if (d == null) return '';
    String two(int x) => x < 10 ? '0' + x.toString() : x.toString();
    return '${d.year}-${two(d.month)}-${two(d.day)} ${two(d.hour)}:${two(d.minute)}';
  }

  ///把RepaintBoundary内容生成图片并分享(本地生成)
  static Future<void> shareWidgetPng(GlobalKey boundaryKey, String name) async {
    try {
      BuildContext ctx = boundaryKey.currentContext;
      if (ctx == null) {
        showToast('生成图片失败');
        return;
      }
      RenderObject ro = ctx.findRenderObject();
      // ignore: unnecessary_type_check
      if (ro is RenderRepaintBoundary) {
        ui.Image image = await ro.toImage(pixelRatio: 2.0);
        ByteData byteData =
            await image.toByteData(format: ui.ImageByteFormat.png);
        Uint8List pngBytes = byteData.buffer.asUint8List();
        var dir = await getApplicationDocumentsDirectory();
        File f = File('${dir.path}/' + name);
        await f.writeAsBytes(pngBytes, flush: true);
        await Share.shareFiles([f.path], text: '矿小助改版·统计看板');
      }
    } catch (e) {
      showToast('生成图片失败：' + e.toString());
    }
  }
}
