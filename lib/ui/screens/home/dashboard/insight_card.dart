/*
 *
 *  * Copyright (c) 2024 Mindful (https://github.com/akaMrNagar/Mindful)
 *  * Author : Pawan Nagar (https://github.com/akaMrNagar)
 *  *
 *  * This source code is licensed under the GPL-2.0 license license found in the
 *  * LICENSE file in the root directory of this source tree.
 *
 */

import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindful/config/app_themes.dart';
import 'package:mindful/core/extensions/ext_date_time.dart';
import 'package:mindful/core/extensions/ext_duration.dart';
import 'package:mindful/core/extensions/ext_int.dart';
import 'package:mindful/core/extensions/ext_num.dart';
import 'package:mindful/core/utils/date_time_utils.dart';
import 'package:mindful/models/usage_model.dart';
import 'package:mindful/providers/apps/apps_info_provider.dart';
import 'package:mindful/providers/focus/monthly_focus_provider.dart';
import 'package:mindful/providers/usage/todays_apps_usage_provider.dart';
import 'package:mindful/providers/usage/weekly_device_usage_provider.dart';
import 'package:mindful/ui/common/rounded_container.dart';
import 'package:mindful/ui/common/styled_text.dart';

/// A unique, fully on-device "smart insight" card.
///
/// It looks at today's screen time versus the weekly average, today's focus
/// time and the most-used app, then writes a short, human coaching line. No
/// network, no AI service — just local data with a friendly voice.
class InsightCard extends ConsumerWidget {
  const InsightCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;

    final week = ref.watch(weeklyDeviceUsageProvider(dateToday.weekRange));
    final today = week[dateToday] ?? const UsageModel();
    final yesterday = week[dateToday.subtract(const Duration(days: 1))];

    final focusToday = ref.watch(
      monthlyFocusProvider(dateToday.weekRange).select(
        (v) => v.monthlyFocus[dateToday] ?? 0,
      ),
    );

    final topApp = _topApp(ref);

    final insight = _buildInsight(
      context,
      today: today,
      yesterday: yesterday,
      focusToday: focusToday,
      topApp: topApp,
    );

    return RoundedContainer(
      circularRadius: 26,
      padding: const EdgeInsets.all(18),
      alignment: Alignment.topLeft,
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          AppTheme.iris.withValues(alpha: 0.24),
          scheme.surfaceContainer.withValues(alpha: 0.78),
        ],
      ),
      borderColor: AppTheme.iris.withValues(alpha: 0.28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(13),
                  gradient: AppTheme.primaryGradient,
                  boxShadow: AppTheme.glow(AppTheme.iris, opacity: 0.4),
                ),
                child: const Icon(
                  FluentIcons.sparkle_20_filled,
                  size: 18,
                  color: Colors.white,
                ),
              ),
              10.hBox,
              StyledText(
                "SMART INSIGHT",
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.2,
                color: scheme.onSurfaceVariant,
              ),
              const Spacer(),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: scheme.onSurface.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: StyledText(
                  "on-device",
                  fontSize: 9.5,
                  fontWeight: FontWeight.w600,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          14.vBox,
          StyledText(
            insight.title,
            fontSize: 16.5,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.3,
          ),
          6.vBox,
          StyledText(
            insight.body,
            fontSize: 12.5,
            maxLines: 3,
            color: scheme.onSurfaceVariant,
          ),
        ],
      ),
    );
  }

  /// Returns the most used app's name today, if any.
  String? _topApp(WidgetRef ref) {
    final usage = ref.watch(todaysAppsUsageProvider).value;
    if (usage == null || usage.isEmpty) return null;

    final appsInfo = ref.watch(appsInfoProvider).value;

    String? topPackage;
    var topSeconds = 0;
    usage.forEach((package, model) {
      if (model.screenTime > topSeconds) {
        topSeconds = model.screenTime;
        topPackage = package;
      }
    });

    if (topPackage == null) return null;
    return appsInfo?[topPackage]?.name;
  }

  _Insight _buildInsight(
    BuildContext context, {
    required UsageModel today,
    required UsageModel? yesterday,
    required int focusToday,
    required String? topApp,
  }) {
    final screen = today.screenTime;

    // Nothing recorded yet today.
    if (screen == 0) {
      return const _Insight(
        title: "A fresh day is waiting 🌱",
        body:
            "No screen time logged yet. Start with one focused task before you unlock your phone.",
      );
    }

    final previous = yesterday?.screenTime ?? 0;
    final diff = screen.toDiffPercentage(previous);
    final screenText = Duration(seconds: screen).toTimeShort(context);

    // Focus already won the day.
    if (focusToday > 0 && focusToday >= screen) {
      return _Insight(
        title: "Focus is leading today 🎯",
        body:
            "You've focused for ${Duration(seconds: focusToday).toTimeShort(context)} — more than your screen time. That's a strong balance.",
      );
    }

    if (previous > 0 && diff >= 20) {
      return _Insight(
        title: "You're ${diff.abs()}% above yesterday",
        body:
            "Screen time is $screenText so far${topApp == null ? "" : ", with $topApp taking the biggest share"}. A Mindful Minute could reset the rest of your day.",
      );
    }

    if (previous > 0 && diff <= -20) {
      return _Insight(
        title: "Down ${diff.abs()}% from yesterday 🔥",
        body:
            "You're at $screenText today — a real improvement. Keep the momentum and protect your focus window.",
      );
    }

    return _Insight(
      title: "You're right on your rhythm",
      body:
          "$screenText of screen time so far${topApp == null ? "" : ", led by $topApp"}. Steady days like this are how better habits are built.",
    );
  }
}

class _Insight {
  const _Insight({required this.title, required this.body});

  final String title;
  final String body;
}
