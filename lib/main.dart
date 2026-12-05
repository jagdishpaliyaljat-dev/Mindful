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
import 'package:mindful/ui/common/mindful_error_screen.dart';

/// Dart background
@pragma('vm:entry-point')
Future<void> initBgExecutorService() async {
  WidgetsFlutterBinding.ensureInitialized();
  await BgExecutorService.instance.init();
}

/// Flutter main app
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  /// Surface the complete build error (including the stack) instead of the
  /// default one-line red screen. This makes it possible to diagnose a failed
  /// build from a screenshot, in debug and release builds alike.
  ErrorWidget.builder = (details) => MindfulErrorScreen(details);

  /// Initialize method channel and drift Database
  await MethodChannelService.instance.init();
  await DriftDbService.instance.init();

  /// Export stored crash logs before the UI is built. Logs survive app
  /// updates, so this recovers the stack trace of a crash from a previous
  /// build even when that build could not render its own UI.
  await CrashLogService.instance.exportAllLogsToDownloads();

  FlutterError.onError = (errorDetails) {
    _reportFatalError(
      errorDetails.exception,
      errorDetails.stack,
    );

    if (kDebugMode) {
      FlutterError.presentError(errorDetails);
    }
  };

  PlatformDispatcher.instance.onError = (error, stack) {
    _reportFatalError(error, stack);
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
}

/// Records an unhandled error in the app database and, in debug builds, also
/// exports it to the public Downloads directory.
///
/// A failing debug build can replace the whole UI with an error screen, which
/// makes the in-app crash log list unreachable. The exported file keeps the
/// full stack trace readable from outside the app.
void _reportFatalError(Object error, StackTrace? stack) {
  final errorText = error.toString();
  final stackText = stack?.toString() ?? '';

  try {
    unawaited(
      CrashLogService.instance
          .recordCrashError(errorText, stackText)
          .catchError((_) {}),
    );
  } catch (_) {
    // Nothing else we can do if even the crash log database is unavailable.
  }

  if (!kDebugMode) return;

  /// Avoid flooding Downloads when the same error is reported every frame.
  final fingerprint = '$errorText\n${stackText.split('\n').take(3).join('\n')}';
  if (_exportedErrors.length >= 5 || !_exportedErrors.add(fingerprint)) return;

  MethodChannelService.instance
      .exportCrashLog(error: errorText, stack: stackText)
      .ignore();
}

final Set<String> _exportedErrors = {};
