// Copyright (c) 2026 AndersOnLin4-Design. Licensed under the MIT License.
// 图片选择工具 - 供矿信通图片和自定义背景使用
import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:image_picker/image_picker.dart';

///打开图片选择器并返回选中的图片文件
///后续版本可集成裁剪功能
Future<File> pickAndCropImage(BuildContext context,
    {int ratioX, int ratioY}) async {
  var picker = ImagePicker();
  var picked = await picker.getImage(source: ImageSource.gallery, maxWidth: 1920);
  if (picked == null) return null;
  return File(picked.path);
}
