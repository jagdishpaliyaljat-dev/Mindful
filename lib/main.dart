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

  /// Record startup milestones natively so a hang can be located from the
  /// `mindful-startup-trace.txt` file in Downloads.
  _trace("dart main start");

  /// Surface the complete build error (including the stack) instead of the
  /// default one-line red screen. This makes it possible to diagnose a failed
  /// build from a screenshot, in debug and release builds alike.
  ErrorWidget.builder = (details) => MindfulErrorScreen(details);

  try {
    /// Initialize method channel and drift Database
    await MethodChannelService.instance.init();
    _trace("method channel initialized");

    await DriftDbService.instance.init();
    _trace("drift database initialized");

    /// Export stored crash logs before the UI is built. Logs survive app
    /// updates, so this recovers the stack trace of a crash from a previous
    /// build even when that build could not render its own UI.
    ///
    /// Timed out on purpose: this diagnostic step must never block startup.
    try {
      await CrashLogService.instance
          .exportAllLogsToDownloads()
          .timeout(const Duration(seconds: 3));
    } catch (_) {}

    _trace("stored crash logs export finished");
  } catch (error, stack) {
    /// Startup failed before the Flutter error handlers exist.
    _trace("dart main failed: $error\n$stack");
    rethrow;
  }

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

  _trace("calling runApp");

  /// run main app
  runApp(
    const ProviderScope(
      child: MindfulApp(),
    ),
  );

  WidgetsBinding.instance.addPostFrameCallback((_) {
    _trace("first frame rendered");
  });
}

/// Fire-and-forget startup trace. Never awaited, so a broken platform channel
/// cannot delay or block startup.
void _trace(String stage) {
  unawaited(MethodChannelService.instance.traceStartup(stage));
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
