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
import 'package:mindful/ui/common/rounded_container.dart';
import 'package:mindful/ui/common/styled_text.dart';
import 'package:skeletonizer/skeletonizer.dart';

/// Premium bento-style stat card used on the redesigned dashboard.
///
/// Bigger than the old glance tiles, with a tinted glass gradient, an icon
/// chip and an optional trend pill. Works both as a tappable card and as a
/// passive tile.
class BentoStatCard extends StatelessWidget {
  const BentoStatCard({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    this.accent,
    this.trend,
    this.onTap,
    this.trailing,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color? accent;
  final int? trend;
  final VoidCallback? onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = accent ?? scheme.primary;

    return RoundedContainer(
      circularRadius: 24,
      padding: const EdgeInsets.all(16),
      alignment: Alignment.topLeft,
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          color.withValues(alpha: 0.22),
          scheme.surfaceContainer.withValues(alpha: 0.72),
        ],
      ),
      borderColor: color.withValues(alpha: 0.24),
      onPressed: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(color: color.withValues(alpha: 0.22)),
                ),
                child: Icon(icon, size: 18, color: color),
              ),
              const Spacer(),
              if (trend != null)
                _TrendPill(trend: trend!)
              else
                trailing ?? const SizedBox.shrink(),
            ],
          ),
          const Spacer(),
          Skeleton.leaf(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: StyledText(
                value.isEmpty ? " " : value,
                fontSize: 25,
                maxLines: 1,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.7,
              ),
            ),
          ),
          const SizedBox(height: 5),
          StyledText(
            label,
            fontSize: 12,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            fontWeight: FontWeight.w500,
            color: scheme.onSurfaceVariant,
          ),
        ],
      ),
    );
  }
}

class _TrendPill extends StatelessWidget {
  const _TrendPill({required this.trend});

  final int trend;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isUp = trend >= 0;
    final color = isUp ? scheme.error : scheme.primary;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isUp
                ? FluentIcons.caret_up_20_filled
                : FluentIcons.caret_down_20_filled,
            size: 14,
            color: color,
          ),
          StyledText(
            "${trend.abs()}%",
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ],
      ),
    );
  }
}
