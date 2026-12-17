import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'package:speakup/config/app.dart';
import 'package:speakup/core/ai/ai_services.dart';
import 'package:speakup/core/bootstrap/data_bootstrap.dart';
import 'package:speakup/core/utils/app_bloc_observer.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Global error reporting — silent in release, logged in debug.
  FlutterError.onError = (FlutterErrorDetails details) {
    if (kDebugMode) {
      FlutterError.dumpErrorToConsole(details);
    }
  };
  PlatformDispatcher.instance.onError = (Object error, StackTrace stack) {
    if (kDebugMode) {
      debugPrint('Unhandled error: $error\n$stack');
    }
    return true;
  };

  await Hive.initFlutter();
  await bootstrapDataLayer(enableObjectBox: !kIsWeb);
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(<String>['Silero VAD'], await rootBundle.loadString('assets/coach/models/LICENSE-silero-vad.txt'));
  });
  // Starts the AI layer (device check, downloaded models, cloud) without holding up the first frame.
  unawaited(AiServices.shared);
  if (kDebugMode) {
    Bloc.observer = AppBlocObserver();
  }
  runApp(const SpeakUpApp());
}
