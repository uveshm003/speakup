import 'dart:io' show Platform;

import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

/// What this device can run on its own.
class DeviceAiSupport {
  const DeviceAiSupport({required this.speech, required this.languageModel, this.reason = ''});

  static const DeviceAiSupport none = DeviceAiSupport(speech: false, languageModel: false, reason: 'Not available in the browser.');

  /// Voice activity and speech to text (sherpa-onnx): every platform but the web.
  final bool speech;

  /// The on-device language model (LiteRT-LM): Android 11+ on arm64, iOS, macOS 14+, Windows x64 and Linux.
  final bool languageModel;

  /// Why [languageModel] is false, in words for the user.
  final String reason;

  static Future<DeviceAiSupport> detect([DeviceInfoPlugin? plugin]) async {
    if (kIsWeb) return none;
    final DeviceInfoPlugin info = plugin ?? DeviceInfoPlugin();
    if (Platform.isAndroid) {
      final AndroidDeviceInfo a = await info.androidInfo;
      if (a.version.sdkInt < 30) {
        return const DeviceAiSupport(speech: true, languageModel: false, reason: 'The on-phone coach needs Android 11 or newer.');
      }
      if (!a.supported64BitAbis.contains('arm64-v8a')) {
        return const DeviceAiSupport(speech: true, languageModel: false, reason: "The on-phone coach doesn't run on this phone's processor.");
      }
      return const DeviceAiSupport(speech: true, languageModel: true);
    }
    if (Platform.isMacOS) {
      final MacOsDeviceInfo m = await info.macOsInfo;
      final bool ok = m.majorVersion >= 14 && m.arch == 'arm64';
      return DeviceAiSupport(speech: true, languageModel: ok, reason: ok ? '' : 'The on-device coach needs macOS 14 on Apple silicon.');
    }
    return const DeviceAiSupport(speech: true, languageModel: true);
  }
}
