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

import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:mindful/config/app_themes.dart';
import 'package:mindful/core/extensions/ext_num.dart';
import 'package:mindful/ui/common/breathing_widget.dart';
import 'package:mindful/ui/common/styled_text.dart';

/// A unique, fully offline wellness feature: a guided 60-second breathing
/// exercise opened from the dashboard.
class MindfulMinuteSheet extends StatefulWidget {
  const MindfulMinuteSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.62),
      builder: (_) => const MindfulMinuteSheet(),
    );
  }

  @override
  State<MindfulMinuteSheet> createState() => _MindfulMinuteSheetState();
}

class _MindfulMinuteSheetState extends State<MindfulMinuteSheet> {
  static const int _totalSeconds = 60;
  int _remaining = _totalSeconds;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(1.seconds, (timer) {
      if (_remaining <= 1) {
        timer.cancel();
        if (mounted) setState(() => _remaining = 0);
        return;
      }
      if (mounted) setState(() => _remaining--);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String get _phase {
    final elapsed = _totalSeconds - _remaining;
    final cycle = elapsed % 14;
    if (cycle < 4) return "Breathe in…";
    if (cycle < 8) return "Hold…";
    return "Breathe out…";
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDone = _remaining == 0;
    final dimension =
        (MediaQuery.of(context).size.width * 0.56).clamp(180.0, 240.0);

    return Padding(
      padding: EdgeInsets.only(top: MediaQuery.of(context).padding.top + 48),
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: scheme.surfaceContainerLow,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
          border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
        ),
        padding: EdgeInsets.fromLTRB(
          24,
          12,
          24,
          24 + MediaQuery.of(context).padding.bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 44,
              height: 5,
              decoration: BoxDecoration(
                color: scheme.outlineVariant,
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            18.vBox,
            StyledText(
              "Mindful Minute",
              fontSize: 24,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.6,
            ),
            6.vBox,
            StyledText(
              "Inhale 4 · hold 4 · exhale 6",
              fontSize: 12.5,
              color: scheme.onSurfaceVariant,
            ),
            26.vBox,
            BreathingWidget(
              dimension: dimension,
              layers: 5,
              circularRadius: dimension,
              duration: const Duration(milliseconds: 4200),
              child: Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: AppTheme.primaryGradient,
                  boxShadow: AppTheme.glow(AppTheme.violet, opacity: 0.5),
                ),
                child: const Icon(
                  FluentIcons.sparkle_20_filled,
                  size: 40,
                  color: Colors.white,
                ),
              ),
            ),
            26.vBox,
            StyledText(
              isDone
                  ? "Nicely done ✨"
                  : "00:${_remaining.toString().padLeft(2, '0')}",
              fontSize: isDone ? 26 : 34,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.8,
            ),
            6.vBox,
            StyledText(
              isDone ? "Carry that calm with you." : _phase,
              fontSize: 13.5,
              fontWeight: FontWeight.w500,
              color: scheme.primary,
            ),
            24.vBox,
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(FluentIcons.checkmark_20_filled),
                label: Text(isDone ? "Done" : "I feel better"),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
