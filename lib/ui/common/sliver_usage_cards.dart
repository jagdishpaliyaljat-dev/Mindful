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
import 'package:flutter_animate/flutter_animate.dart';
import 'package:mindful/config/app_constants.dart';
import 'package:mindful/config/app_themes.dart';
import 'package:mindful/core/enums/usage_type.dart';
import 'package:mindful/core/extensions/ext_build_context.dart';
import 'package:mindful/core/extensions/ext_duration.dart';
import 'package:mindful/core/extensions/ext_int.dart';
import 'package:mindful/core/extensions/ext_num.dart';
import 'package:mindful/core/extensions/ext_widget.dart';
import 'package:mindful/models/usage_model.dart';
import 'package:mindful/ui/common/default_segmented_button.dart';
import 'package:mindful/ui/common/rounded_container.dart';
import 'package:mindful/ui/common/styled_text.dart';
import 'package:skeletonizer/skeletonizer.dart';

class SliverUsageCards extends StatelessWidget {
  /// Sliver list containing segmented buttons to toggle between usage types
  /// and a premium gradient card for the selected usage.
  const SliverUsageCards({
    super.key,
    required this.usage,
    required this.usageType,
    required this.onUsageTypeChanged,
  });

  final UsageModel usage;
  final UsageType usageType;
  final ValueChanged<UsageType> onUsageTypeChanged;

  @override
  Widget build(BuildContext context) {
    return SliverList.list(
      children: [
        /// Usage type selector
        DefaultSegmentedButton<UsageType>(
          selected: usageType,
          onChanged: (value) => onUsageTypeChanged(value),
          segments: [
            SegmentItem(
              icon: FluentIcons.phone_screen_time_20_regular,
              filledIcon: FluentIcons.phone_screen_time_20_filled,
              label: context.locale.screen_segment_label,
              value: UsageType.screenUsage,
            ),
            SegmentItem(
              icon: FluentIcons.earth_20_regular,
              filledIcon: FluentIcons.earth_20_filled,
              label: context.locale.data_segment_label,
              value: UsageType.networkUsage,
            ),
          ],
        ).leftCentered,

        4.vBox,

        /// Usage info cards
        usageType == UsageType.screenUsage

            /// Screen usage hero
            ? _UsageHero(
                icon: FluentIcons.phone_screen_time_20_filled,
                title: context.locale.screen_time_label,
                value: usage.screenTime.seconds.toTimeFull(context),
                accent: AppTheme.violet,
              )

            /// Mobile and Wifi usage cards
            : Row(
                children: [
                  Expanded(
                    child: _UsageHero(
                      compact: true,
                      icon: FluentIcons.cellular_data_1_20_filled,
                      title: context.locale.mobile_label,
                      value: usage.mobileData.toData(),
                      accent: AppTheme.pink,
                    ),
                  ),
                  10.hBox,
                  Expanded(
                    child: _UsageHero(
                      compact: true,
                      icon: FluentIcons.wifi_1_20_filled,
                      title: context.locale.wifi_label,
                      value: usage.wifiData.toData(),
                      accent: AppTheme.cyan,
                    ),
                  ),
                ],
              ),
      ],
    );
  }
}

/// Large gradient "hero" stat card used on the statistics tab.
class _UsageHero extends StatelessWidget {
  const _UsageHero({
    required this.icon,
    required this.title,
    required this.value,
    required this.accent,
    this.compact = false,
  });

  final IconData icon;
  final String title;
  final String value;
  final Color accent;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return RoundedContainer(
      circularRadius: 26,
      padding: EdgeInsets.all(compact ? 16 : 20),
      alignment: Alignment.topLeft,
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          accent.withValues(alpha: 0.30),
          scheme.surfaceContainer.withValues(alpha: 0.78),
        ],
      ),
      borderColor: accent.withValues(alpha: 0.30),
      boxShadow: AppTheme.glow(accent, opacity: 0.16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                width: compact ? 34 : 40,
                height: compact ? 34 : 40,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: accent.withValues(alpha: 0.28)),
                ),
                child: Icon(icon, size: compact ? 17 : 20, color: accent),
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
                  "TODAY",
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.9,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          SizedBox(height: compact ? 14 : 18),
          StyledText(
            title,
            fontSize: 12.5,
            fontWeight: FontWeight.w500,
            color: scheme.onSurfaceVariant,
          ),
          4.vBox,
          Skeleton.leaf(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: StyledText(
                value,
                fontSize: compact ? 24 : 38,
                fontWeight: FontWeight.w700,
                letterSpacing: compact ? -0.8 : -1.6,
                maxLines: 1,
              ),
            ),
          ),
        ],
      ),
    ).animate().scale(
          begin: const Offset(0.95, 0.95),
          end: const Offset(1, 1),
          curve: Curves.easeOutBack,
          duration: AppConstants.defaultAnimDuration * 1.5,
        );
  }
}
