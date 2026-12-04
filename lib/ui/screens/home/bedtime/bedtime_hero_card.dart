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
import 'package:mindful/core/extensions/ext_duration.dart';
import 'package:mindful/core/extensions/ext_num.dart';
import 'package:mindful/providers/restrictions/bedtime_provider.dart';
import 'package:mindful/ui/common/rounded_container.dart';
import 'package:mindful/ui/common/styled_text.dart';

/// Premium "night" hero card shown at the top of the bedtime tab.
class BedtimeHeroCard extends ConsumerWidget {
  const BedtimeHeroCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isOn =
        ref.watch(bedtimeScheduleProvider.select((v) => v.isScheduleOn));
    final start =
        ref.watch(bedtimeScheduleProvider.select((v) => v.scheduleStartTime));
    final end =
        ref.watch(bedtimeScheduleProvider.select((v) => v.scheduleEndTime));
    final durationMins = ref.watch(
      bedtimeScheduleProvider.select((v) => v.scheduleDurationInMins),
    );

    final white = Colors.white;

    return RoundedContainer(
      circularRadius: 30,
      padding: const EdgeInsets.all(22),
      alignment: Alignment.topLeft,
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF2A1E5C), Color(0xFF131A3A), Color(0xFF0A0F22)],
      ),
      borderColor: AppTheme.violet.withValues(alpha: 0.34),
      boxShadow: AppTheme.glow(AppTheme.iris, opacity: 0.3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      AppTheme.cyan.withValues(alpha: 0.9),
                      AppTheme.violet.withValues(alpha: 0.9),
                    ],
                  ),
                  boxShadow: AppTheme.glow(AppTheme.cyan, opacity: 0.4),
                ),
                child: const Icon(
                  FluentIcons.sleep_20_filled,
                  size: 22,
                  color: Colors.white,
                ),
              ),
              12.hBox,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    StyledText(
                      "Bedtime",
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.3,
                      color: white,
                    ),
                    2.vBox,
                    StyledText(
                      isOn ? "Winding down tonight" : "Schedule is off",
                      fontSize: 12,
                      color: white.withValues(alpha: 0.7),
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: (isOn ? AppTheme.lime : white)
                      .withValues(alpha: isOn ? 0.16 : 0.1),
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(
                    color: (isOn ? AppTheme.lime : white)
                        .withValues(alpha: 0.28),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isOn ? AppTheme.lime : white.withValues(alpha: 0.6),
                      ),
                    ),
                    6.hBox,
                    StyledText(
                      isOn ? "ON" : "OFF",
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.8,
                      color: isOn ? AppTheme.lime : white.withValues(alpha: 0.8),
                    ),
                  ],
                ),
              ),
            ],
          ),
          22.vBox,
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              _TimeBlock(
                label: "Sleep",
                value: start.format(context),
                alignEnd: false,
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Column(
                    children: [
                      Icon(
                        FluentIcons.arrow_right_20_filled,
                        size: 18,
                        color: white.withValues(alpha: 0.5),
                      ),
                      const SizedBox(height: 4),
                      Container(
                        height: 1,
                        color: white.withValues(alpha: 0.16),
                      ),
                    ],
                  ),
                ),
              ),
              _TimeBlock(
                label: "Wake",
                value: end.format(context),
                alignEnd: true,
              ),
            ],
          ),
          18.vBox,
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            decoration: BoxDecoration(
              color: white.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: white.withValues(alpha: 0.1)),
            ),
            child: Row(
              children: [
                Icon(
                  FluentIcons.timer_20_filled,
                  size: 16,
                  color: white.withValues(alpha: 0.8),
                ),
                8.hBox,
                StyledText(
                  Duration(minutes: durationMins).toTimeFull(context),
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: white,
                ),
                const Spacer(),
                StyledText(
                  "phone-free sleep",
                  fontSize: 11.5,
                  color: white.withValues(alpha: 0.6),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TimeBlock extends StatelessWidget {
  const _TimeBlock({
    required this.label,
    required this.value,
    required this.alignEnd,
  });

  final String label;
  final String value;
  final bool alignEnd;

  @override
  Widget build(BuildContext context) {
    final parts = value.split(' ');
    return Column(
      crossAxisAlignment:
          alignEnd ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        StyledText(
          label,
          fontSize: 11,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.6,
          color: Colors.white.withValues(alpha: 0.6),
        ),
        4.vBox,
        Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            StyledText(
              parts.firstOrNull ?? value,
              fontSize: 34,
              height: 1,
              fontWeight: FontWeight.w700,
              letterSpacing: -1.2,
              color: Colors.white,
            ),
            if (parts.length > 1) ...[
              3.hBox,
              StyledText(
                parts.elementAt(1),
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Colors.white.withValues(alpha: 0.7),
              ),
            ],
          ],
        ),
      ],
    );
  }
}
