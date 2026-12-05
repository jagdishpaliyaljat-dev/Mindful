/*
 *
 *  * Copyright (c) 2024 Mindful (https://github.com/akaMrNagar/Mindful)
 *  * Author : Pawan Nagar (https://github.com/akaMrNagar)
 *  *
 *  * This source code is licensed under the GPL-2.0 license license found in the
 *  * LICENSE file in the root directory of this source tree.
 *
 */

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// A deliberately dependency-free error widget.
///
/// Flutter's default [ErrorWidget] only shows the short assertion text, which
/// hides the actual widget and stack trace that caused the failure. Build
/// errors are also only visible as a plain red screen in debug builds. This
/// widget renders the complete [FlutterErrorDetails] instead, so a failing
/// build in any mode can be diagnosed from a single screenshot.
///
/// It intentionally avoids [Theme], [MediaQuery], [Scaffold] and any other
/// inherited widget lookup. [ErrorWidget.builder] can be invoked while the
/// widget tree is already broken, and looking up inherited widgets there can
/// trigger secondary framework errors.
class MindfulErrorScreen extends StatelessWidget {
  const MindfulErrorScreen(this.details, {super.key});

  final FlutterErrorDetails details;

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: ColoredBox(
        color: const Color(0xFF7F1D1D),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 32, 20, 32),
          child: Text(
            _message,
            style: const TextStyle(
              color: Color(0xFFFFF3C4),
              fontSize: 12,
              height: 1.4,
              fontFamily: 'monospace',
            ),
          ),
        ),
      ),
    );
  }

  String get _message {
    final buffer = StringBuffer()
      ..writeln('Mindful build error')
      ..writeln('===================')
      ..writeln(details.exceptionAsString());

    final stack = details.stack;
    if (stack != null) {
      buffer
        ..writeln()
        ..writeln(stack.toString());
    }

    final library = details.library;
    if (library != null) {
      buffer
        ..writeln()
        ..writeln('Library: $library');
    }

    final context = details.context;
    if (context != null) {
      buffer
        ..writeln()
        ..writeln(context.toString());
    }

    if (kReleaseMode) {
      buffer
        ..writeln()
        ..writeln(
          'Release build: stack traces may be partially optimized away.',
        );
    }

    return buffer.toString();
  }
}
