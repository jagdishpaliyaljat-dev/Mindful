/*
 *
 *  * Copyright (c) 2024 Mindful (https://github.com/akaMrNagar/Mindful)
 *  * Author : Pawan Nagar (https://github.com/akaMrNagar)
 *  *
 *  * This source code is licensed under the GPL-2.0 license license found in the
 *  * LICENSE file in the root directory of this source tree.
 *
 */

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindful/core/services/bg_executor_service.dart';
import 'package:mindful/core/services/crash_log_service.dart';
import 'package:mindful/core/services/drift_db_service.dart';
import 'package:mindful/core/services/method_channel_service.dart';
import 'package:mindful/mindful_app.dart';

/// Dart background
@pragma('vm:entry-point')
Future<void> initBgExecutorService() async {
  WidgetsFlutterBinding.ensureInitialized();
  await BgExecutorService.instance.init();
}

/// Flutter main app
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  /// In profile builds Flutter renders a failed widget as a blank grey box,
  /// which hides what actually broke. Show the exception and stack instead.
  ErrorWidget.builder = (details) => _StartupErrorWidget(details);

  /// Initialize method channel and drift Database
  await MethodChannelService.instance.init();
  await DriftDbService.instance.init();

  FlutterError.onError = (errorDetails) {
    CrashLogService.instance.recordCrashError(
      errorDetails.exception.toString(),
      errorDetails.stack.toString(),
    );

    if (kDebugMode) {
      FlutterError.presentError(errorDetails);
    }
  };

  PlatformDispatcher.instance.onError = (error, stack) {
    CrashLogService.instance.recordCrashError(
      error.toString(),
      stack.toString(),
    );
    return !kDebugMode;
  };

  /// Scale app from edge-edge behind system ui
  SystemChrome.setEnabledSystemUIMode(
    SystemUiMode.edgeToEdge,
    overlays: [SystemUiOverlay.top],
  );

  /// run main app
  runApp(
    const ProviderScope(
      child: MindfulApp(),
    ),
  );

  /// Diagnostic heartbeat: if the Dart UI thread freezes, these lines stop
  /// while the native watchdog reports whether the Android main thread is
  /// blocked. Together they say which side of the bridge hung.
  Timer.periodic(
    const Duration(seconds: 5),
    (_) => MethodChannelService.instance.trace("heartbeat"),
  );
}

/// Profile-safe replacement for Flutter's blank error box.
class _StartupErrorWidget extends StatelessWidget {
  const _StartupErrorWidget(this.details);

  final FlutterErrorDetails details;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFF141120),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Text(
            "${details.exception}\n\n${details.stack ?? ""}",
            style: const TextStyle(
              color: Color(0xFFFF8A80),
              fontSize: 10.5,
              height: 1.45,
            ),
          ),
        ),
      ),
    );
  }
}
