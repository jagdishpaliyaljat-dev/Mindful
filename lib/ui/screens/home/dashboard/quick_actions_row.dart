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
import 'package:mindful/config/navigation/app_routes.dart';
import 'package:mindful/core/enums/default_home_tab.dart';
import 'package:mindful/core/extensions/ext_num.dart';
import 'package:mindful/ui/common/rounded_container.dart';
import 'package:mindful/ui/common/styled_text.dart';
import 'package:mindful/ui/controllers/tab_controller_provider.dart';
import 'package:mindful/ui/screens/home/dashboard/mindful_minute_sheet.dart';

/// A row of one-tap shortcuts on the dashboard.
///
/// This is a new navigation surface that lets people jump straight into the
/// most-used flows without scrolling.
class QuickActionsRow extends StatelessWidget {
  const QuickActionsRow({super.key});

  @override
  Widget build(BuildContext context) {
    final tabs = TabControllerProvider.maybeOf(context);

    return Row(
      children: [
        Expanded(
          child: _QuickAction(
            icon: FluentIcons.target_arrow_20_filled,
            label: "Focus",
            accent: AppTheme.violet,
            onTap: () =>
                Navigator.of(context).pushNamed(AppRoutes.focusModePath),
          ),
        ),
        8.hBox,
        Expanded(
          child: _QuickAction(
            icon: FluentIcons.location_20_filled,
            label: "Places",
            accent: AppTheme.iris,
            onTap: () =>
                Navigator.of(context).pushNamed(AppRoutes.locationLockPath),
          ),
        ),
        8.hBox,
        Expanded(
          child: _QuickAction(
            icon: FluentIcons.sleep_20_filled,
            label: "Sleep",
            accent: AppTheme.lime,
            onTap: () => tabs?.animateToTab(DefaultHomeTab.bedtime.index),
          ),
        ),
        8.hBox,
        Expanded(
          child: _QuickAction(
            icon: FluentIcons.sparkle_20_filled,
            label: "Breathe",
            accent: AppTheme.pink,
            onTap: () => MindfulMinuteSheet.show(context),
          ),
        ),
      ],
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.icon,
    required this.label,
    required this.accent,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return RoundedContainer(
      circularRadius: 20,
      padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 6),
      alignment: Alignment.center,
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          accent.withValues(alpha: 0.22),
          scheme.surfaceContainer.withValues(alpha: 0.72),
        ],
      ),
      borderColor: accent.withValues(alpha: 0.24),
      onPressed: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 22, color: accent),
          8.vBox,
          StyledText(
            label,
            fontSize: 11,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            fontWeight: FontWeight.w600,
          ),
        ],
      ),
    );
  }
}
