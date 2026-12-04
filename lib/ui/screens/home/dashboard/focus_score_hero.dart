/*
 *
 *  * Copyright (c) 2024 Mindful (https://github.com/akaMrNagar/Mindful)
 *  * Author : Pawan Nagar (https://github.com/akaMrNagar)
 *  *
 *  * This source code is licensed under the GPL-2.0 license license found in the
 *  * LICENSE file in the root directory of this source tree.
 *
 */

import 'dart:math' as math;

import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindful/config/app_themes.dart';
import 'package:mindful/core/extensions/ext_date_time.dart';
import 'package:mindful/core/extensions/ext_duration.dart';
import 'package:mindful/core/extensions/ext_int.dart';
import 'package:mindful/core/extensions/ext_num.dart';
import 'package:mindful/core/utils/date_time_utils.dart';
import 'package:mindful/models/usage_model.dart';
import 'package:mindful/providers/focus/monthly_focus_provider.dart';
import 'package:mindful/providers/usage/weekly_device_usage_provider.dart';
import 'package:mindful/ui/common/rounded_container.dart';
import 'package:mindful/ui/common/styled_text.dart';

/// Hero card for the redesigned dashboard.
///
/// Combines today's screen time, focus time and a derived "focus score" into a
/// single premium gradient card with an animated progress ring.
class FocusScoreHero extends ConsumerWidget {
  const FocusScoreHero({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final week = ref.watch(weeklyDeviceUsageProvider(dateToday.weekRange));
    final today = week[dateToday] ?? const UsageModel();
    final yesterday = week[dateToday.subtract(1.days)]?.screenTime ?? 0;

    final focus = ref.watch(
      monthlyFocusProvider(dateToday.weekRange).select(
        (v) => v.monthlyFocus[dateToday] ?? 0,
      ),
    );

    final screen = today.screenTime;
    final total = screen + focus;
    final score = total == 0
        ? 0
        : ((focus / total) * 100).round().clamp(0, 100);
    final diff = screen.toDiffPercentage(yesterday);

    final white = Colors.white;

    return RoundedContainer(
      circularRadius: 30,
      gradient: AppTheme.primaryGradient,
      borderColor: white.withValues(alpha: 0.18),
      boxShadow: AppTheme.glow(AppTheme.violet, opacity: 0.38),
      padding: const EdgeInsets.all(22),
      alignment: Alignment.topLeft,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _GlassPill(
                icon: FluentIcons.weather_sunny_20_filled,
                text: "TODAY",
              ),
              const Spacer(),
              _DeltaPill(diff: diff),
            ],
          ),
          20.vBox,
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    StyledText(
                      "Screen time",
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: white.withValues(alpha: 0.82),
                    ),
                    6.vBox,
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: StyledText(
                        Duration(seconds: screen).toTimeShort(context),
                        fontSize: 42,
                        maxLines: 1,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -1.8,
                        color: white,
                      ),
                    ),
                    8.vBox,
                    StyledText(
                      score >= 60
                          ? "Great balance today ✨"
                          : score >= 30
                              ? "Room to focus more"
                              : "Let's reclaim your time",
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: white.withValues(alpha: 0.72),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              _ScoreRing(score: score),
            ],
          ),
          20.vBox,
          Row(
            children: [
              Expanded(
                child: _MiniStat(
                  icon: FluentIcons.target_20_filled,
                  label: "Focus",
                  value: Duration(seconds: focus).toTimeShort(context),
                ),
              ),
              10.hBox,
              Expanded(
                child: _MiniStat(
                  icon: FluentIcons.data_usage_20_filled,
                  label: "Data",
                  value: today.totalData.toData(),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _GlassPill extends StatelessWidget {
  const _GlassPill({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: Colors.white),
          const SizedBox(width: 5),
          StyledText(
            text,
            fontSize: 10.5,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.8,
            color: Colors.white,
          ),
        ],
      ),
    );
  }
}

class _DeltaPill extends StatelessWidget {
  const _DeltaPill({required this.diff});

  final int diff;

  @override
  Widget build(BuildContext context) {
    final isUp = diff >= 0;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isUp
                ? FluentIcons.caret_up_20_filled
                : FluentIcons.caret_down_20_filled,
            size: 13,
            color: Colors.white,
          ),
          StyledText(
            "${diff.abs()}% vs yesterday",
            fontSize: 10.5,
            fontWeight: FontWeight.w600,
            color: Colors.white.withValues(alpha: 0.92),
          ),
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 16, color: Colors.white.withValues(alpha: 0.9)),
          8.hBox,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                StyledText(
                  label,
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: Colors.white.withValues(alpha: 0.72),
                ),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: StyledText(
                    value,
                    fontSize: 15,
                    maxLines: 1,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ScoreRing extends StatelessWidget {
  const _ScoreRing({required this.score});

  final int score;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 108,
      height: 108,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: score / 100),
        duration: 950.ms,
        curve: Curves.easeOutCubic,
        builder: (context, value, _) => Stack(
          alignment: Alignment.center,
          children: [
            Positioned.fill(
              child: CustomPaint(painter: _RingPainter(progress: value)),
            ),
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                StyledText(
                  "${(value * 100).round()}",
                  fontSize: 30,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -1,
                  color: Colors.white,
                ),
                StyledText(
                  "score",
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.6,
                  color: Colors.white.withValues(alpha: 0.78),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final center = rect.center;
    final radius = size.width / 2 - 6;

    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10
      ..color = Colors.white.withValues(alpha: 0.18);
    canvas.drawCircle(center, radius, track);

    if (progress <= 0) return;

    final arcPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10
      ..strokeCap = StrokeCap.round
      ..shader = const SweepGradient(
        colors: [Colors.white, AppTheme.lime, Colors.white],
        stops: [0.0, 0.55, 1.0],
      ).createShader(rect);

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * progress,
      false,
      arcPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _RingPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
