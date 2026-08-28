// Copyright (c) 2026 AndersOnLin4-Design. Licensed under the MIT License.
// See LICENSE-MIT in the repository root for details.

//番茄铃声：默认系统提示音 或 用户上传的音源片段
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';
import 'package:flying_kxz/Model/prefs.dart';

class PomodoroRinger {
  static AudioPlayer _player;

  //播放铃声(专注开始/结束)
  static void play() {
    try {
      String path = Prefs.pomodoroRingerPath ?? '';
      if (path.isNotEmpty && File(path).existsSync()) {
        _player ??= AudioPlayer();
        _player.play(DeviceFileSource(path));
      } else {
        //默认手机提示音
        SystemSound.play(SystemSoundType.alert);
      }
    } catch (e) {}
  }
}