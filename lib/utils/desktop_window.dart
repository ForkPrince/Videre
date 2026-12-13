import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Controls the desktop window chrome.
///
/// The Linux runner implements the `videre/window` channel. Windows and macOS
/// runners keep their native title bar until they implement it too.
class DesktopWindow {
  static const _channel = MethodChannel('videre/window');

  static bool get supported => !kIsWeb && Platform.isLinux;

  static Future<void> setTitleBarVisible(bool visible) async {
    if (!supported) return;
    try {
      await _channel.invokeMethod<void>('setTitleBarVisible', visible);
    } on MissingPluginException {
      // A desktop runner without window chrome support keeps its title bar.
    }
  }
}
