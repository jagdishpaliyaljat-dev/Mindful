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
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindful/config/app_themes.dart';
import 'package:mindful/core/extensions/ext_build_context.dart';
import 'package:mindful/core/extensions/ext_date_time.dart';
import 'package:mindful/core/extensions/ext_duration.dart';
import 'package:mindful/core/extensions/ext_int.dart';
import 'package:mindful/core/extensions/ext_num.dart';
import 'package:mindful/core/utils/date_time_utils.dart';
import 'package:mindful/models/usage_model.dart';
import 'package:mindful/providers/focus/lifetime_focus_provider.dart';
import 'package:mindful/providers/focus/monthly_focus_provider.dart';
import 'package:mindful/providers/usage/weekly_device_usage_provider.dart';
import 'package:mindful/ui/common/bento_stat_card.dart';
import 'package:mindful/ui/common/rounded_container.dart';
import 'package:mindful/ui/common/styled_text.dart';

/// Redesigned "bento" glance area.
///
/// Leads with a wide weekly focus rhythm card (a new sparkline view) followed
/// by larger, tinted stat cards.
class GlanceCardsGrid extends ConsumerWidget {
  const GlanceCardsGrid({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = ref.watch(
      weeklyDeviceUsageProvider(dateToday.weekRange).select(
        (v) => v[dateToday] ?? const UsageModel(),
      ),
    );

    final weekFocus = ref.watch(
      monthlyFocusProvider(dateToday.weekRange).select((v) => v.monthlyFocus),
    );
    final monthFocus = ref.watch(
      monthlyFocusProvider(dateToday.monthRange).select((v) => v.monthlyFocus),
    );
    final lifetime = ref.watch(lifetimeFocusProvider.select((v) => v.value)) ??
        Duration.zero;

    final weekFocusTotal = weekFocus.values.fold<int>(0, (a, b) => a + b);
    final monthFocusTotal = monthFocus.values.fold<int>(0, (a, b) => a + b);

    return Column(
      children: [
        _WeeklyFocusBento(focusByDay: weekFocus),
        10.vBox,
        GridView.count(
          shrinkWrap: true,
          crossAxisCount: 2,
          childAspectRatio: 1.12,
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          padding: EdgeInsets.zero,
          physics: const NeverScrollableScrollPhysics(),
          children: [
            BentoStatCard(
              icon: FluentIcons.data_usage_20_filled,
              label: context.locale.total_data_label,
              value: today.totalData.toData(),
              accent: AppTheme.violet,
            ),
            BentoStatCard(
              icon: FluentIcons.wifi_1_20_filled,
              label: context.locale.wifi_data_label,
              value: today.wifiData.toData(),
              accent: AppTheme.cyan,
            ),
            BentoStatCard(
              icon: FluentIcons.cellular_data_1_20_filled,
              label: context.locale.mobile_data_label,
              value: today.mobileData.toData(),
              accent: AppTheme.pink,
            ),
            BentoStatCard(
              icon: FluentIcons.target_20_filled,
              label: context.locale.focus_weekly_label,
              value: Duration(seconds: weekFocusTotal).toTimeShort(context),
              accent: AppTheme.lime,
            ),
            BentoStatCard(
              icon: FluentIcons.calendar_20_filled,
              label: context.locale.focus_monthly_label,
              value: Duration(seconds: monthFocusTotal).toTimeShort(context),
              accent: AppTheme.coral,
            ),
            BentoStatCard(
              icon: FluentIcons.trophy_20_filled,
              label: context.locale.focus_lifetime_label,
              value: lifetime.toTimeShort(context),
              accent: AppTheme.violet,
            ),
          ],
        ),
      ],
    );
  }
}

class _WeeklyFocusBento extends StatelessWidget {
  const _WeeklyFocusBento({required this.focusByDay});

  final Map<DateTime, int> focusByDay;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final days = List.generate(
      7,
      (i) => dateToday.startOfWeek.add(Duration(days: i)),
    );
    final values = days.map((d) => focusByDay[d] ?? 0).toList();
    final maxValue = values.fold<int>(0, (a, b) => math.max(a, b));
    final total = values.fold<int>(0, (a, b) => a + b);
    const letters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

    return RoundedContainer(
      circularRadius: 26,
      padding: const EdgeInsets.all(18),
      alignment: Alignment.topLeft,
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          AppTheme.lime.withValues(alpha: 0.16),
          scheme.surfaceContainer.withValues(alpha: 0.72),
        ],
      ),
      borderColor: AppTheme.lime.withValues(alpha: 0.24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppTheme.lime.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(13),
                  border:
                      Border.all(color: AppTheme.lime.withValues(alpha: 0.24)),
                ),
                child: const Icon(
                  FluentIcons.timer_20_filled,
                  size: 18,
                  color: AppTheme.lime,
                ),
              ),
              10.hBox,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    StyledText(
                      "This week",
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                    2.vBox,
                    StyledText(
                      "Focus rhythm",
                      fontSize: 11,
                      color: scheme.onSurfaceVariant,
                    ),
                  ],
                ),
              ),
              StyledText(
                Duration(seconds: total).toTimeShort(context),
                fontSize: 16,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.3,
              ),
            ],
          ),
          18.vBox,
          SizedBox(
            height: 72,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: List.generate(7, (i) {
                final isToday = days[i] == dateToday;
                final ratio = maxValue == 0
                    ? 0.08
                    : (values[i] / maxValue).clamp(0.08, 1.0);

                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Container(
                          height: 52.0 * ratio,
                          decoration: BoxDecoration(
                            gradient: isToday
                                ? AppTheme.primaryGradient
                                : LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                      AppTheme.lime.withValues(alpha: 0.85),
                                      AppTheme.lime.withValues(alpha: 0.30),
                                    ],
                                  ),
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                        6.vBox,
                        StyledText(
                          letters[days[i].weekday - 1],
                          fontSize: 9,
                          fontWeight:
                              isToday ? FontWeight.w700 : FontWeight.w500,
                          color: isToday
                              ? scheme.onSurface
                              : scheme.onSurfaceVariant,
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ),
          ),
          14.vBox,
          Row(
            children: [
              _StreakPill(streak: _streakFor(focusByDay)),
              const Spacer(),
              if (maxValue > 0)
                StyledText(
                  "Best · ${letters[days[values.indexOf(maxValue)].weekday - 1]} ${Duration(seconds: maxValue).toTimeShort(context)}",
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                  color: scheme.onSurfaceVariant,
                ),
            ],
          ),
        ],
      ),
    );
  }

  /// Consecutive days with any focus time, ending today (or yesterday if
  /// today has no focus yet).
  int _streakFor(Map<DateTime, int> focusByDay) {
    var cursor = dateToday;
    if ((focusByDay[cursor] ?? 0) == 0) {
      cursor = cursor.subtract(const Duration(days: 1));
    }

    var streak = 0;
    while ((focusByDay[cursor] ?? 0) > 0 && streak < 365) {
      streak++;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return streak;
  }
}

class _StreakPill extends StatelessWidget {
  const _StreakPill({required this.streak});

  final int streak;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final active = streak > 0;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: (active ? AppTheme.coral : scheme.onSurface)
            .withValues(alpha: active ? 0.14 : 0.05),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: (active ? AppTheme.coral : scheme.onSurface)
              .withValues(alpha: active ? 0.24 : 0.08),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            FluentIcons.fire_20_filled,
            size: 13,
            color: active ? AppTheme.coral : scheme.onSurfaceVariant,
          ),
          5.hBox,
          StyledText(
            active ? "$streak day streak" : "Start a streak",
            fontSize: 10.5,
            fontWeight: FontWeight.w700,
            color: active ? AppTheme.coral : scheme.onSurfaceVariant,
          ),
        ],
      ),
    );
  }
}
