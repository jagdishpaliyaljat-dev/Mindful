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
import 'package:mindful/config/app_themes.dart';
import 'package:mindful/core/extensions/ext_num.dart';
import 'package:mindful/ui/common/rounded_container.dart';
import 'package:mindful/ui/common/styled_text.dart';
import 'package:mindful/ui/screens/home/dashboard/mindful_minute_sheet.dart';

/// Dashboard invitation card for the "Mindful Minute" breathing feature.
class MindfulMinuteCard extends StatelessWidget {
  const MindfulMinuteCard({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return RoundedContainer(
      circularRadius: 26,
      padding: const EdgeInsets.all(18),
      alignment: Alignment.centerLeft,
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          AppTheme.pink.withValues(alpha: 0.22),
          AppTheme.violet.withValues(alpha: 0.16),
        ],
      ),
      borderColor: AppTheme.pink.withValues(alpha: 0.28),
      onPressed: () => MindfulMinuteSheet.show(context),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: AppTheme.hotGradient,
              boxShadow: AppTheme.glow(AppTheme.pink, opacity: 0.4),
            ),
            child: const Icon(
              FluentIcons.sparkle_20_filled,
              size: 22,
              color: Colors.white,
            ),
          ),
          14.hBox,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                StyledText(
                  "Mindful minute",
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.2,
                ),
                3.vBox,
                StyledText(
                  "Reset your focus with a 60-second breath",
                  fontSize: 12,
                  maxLines: 2,
                  color: scheme.onSurfaceVariant,
                ),
              ],
            ),
          ),
          8.hBox,
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: scheme.onSurface.withValues(alpha: 0.08),
              shape: BoxShape.circle,
            ),
            child: Icon(
              FluentIcons.play_20_filled,
              size: 16,
              color: scheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}
