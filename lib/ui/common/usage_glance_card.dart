/*
 *
 *  * Copyright (c) 2024 Mindful (https://github.com/akaMrNagar/Mindful)
 *  * Author : Pawan Nagar (https://github.com/akaMrNagar)
 *  *
 *  * This source code is licensed under the GPL-2.0 license license found in the
 *  * LICENSE file in the root directory of this source tree.
 *
 */

import 'package:flutter/material.dart';
import 'package:mindful/config/app_themes.dart';
import 'package:mindful/core/enums/item_position.dart';
import 'package:mindful/core/extensions/ext_num.dart';
import 'package:mindful/core/utils/widget_utils.dart';
import 'package:mindful/ui/common/rounded_container.dart';
import 'package:mindful/ui/common/styled_text.dart';
import 'package:skeletonizer/skeletonizer.dart';

class UsageGlanceCard extends StatelessWidget {
  const UsageGlanceCard({
    super.key,
    required this.title,
    required this.info,
    this.icon,
    this.onTap,
    this.badge,
    this.isPrimary = false,
    this.position = ItemPosition.mid,
  });

  final IconData? icon;
  final bool isPrimary;
  final String title;
  final String info;
  final VoidCallback? onTap;
  final ItemPosition position;
  final Widget? badge;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final mini = icon == null;

    final gradient = isPrimary
        ? (position == ItemPosition.topRight
            ? AppTheme.hotGradient
            : AppTheme.primaryGradient)
        : null;

    final glowColor = position == ItemPosition.topRight
        ? AppTheme.pink
        : AppTheme.violet;

    return RoundedContainer(
      circularRadius: 28,
      borderRadius: getBorderRadiusFromPosition(position),
      padding: const EdgeInsets.all(18),
      gradient: gradient,
      borderColor: isPrimary
          ? Colors.white.withValues(alpha: 0.16)
          : Colors.white.withValues(alpha: 0.08),
      boxShadow: isPrimary ? AppTheme.glow(glowColor, opacity: 0.30) : null,
      onPressed: onTap,
      child: Stack(
        children: [
          /// Usage
          Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!mini)
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: isPrimary
                        ? Colors.white.withValues(alpha: 0.18)
                        : scheme.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(
                      color: isPrimary
                          ? Colors.white.withValues(alpha: 0.20)
                          : scheme.primary.withValues(alpha: 0.16),
                    ),
                  ),
                  child: Icon(
                    icon,
                    size: 20,
                    color: isPrimary ? Colors.white : scheme.primary,
                  ),
                ),
              mini ? 0.vBox : 14.vBox,
              StyledText(
                title,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.2,
                color: isPrimary
                    ? Colors.white.withValues(alpha: 0.78)
                    : scheme.onSurfaceVariant,
              ),
              Skeleton.leaf(
                child: FittedBox(
                  child: StyledText(
                    info.isEmpty ? " " : info,
                    fontSize: 26,
                    maxLines: 1,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.8,
                    overflow: TextOverflow.ellipsis,
                    color: isPrimary ? Colors.white : scheme.onSurface,
                  ),
                ),
              ),
            ],
          ),

          /// Badge
          Align(
            alignment: Alignment.topRight,
            child: badge == null
                ? 0.hBox
                : Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: isPrimary
                          ? Colors.white.withValues(alpha: 0.92)
                          : scheme.surfaceContainerHigh,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: isPrimary
                            ? Colors.white
                            : scheme.outlineVariant,
                      ),
                    ),
                    child: badge,
                  ),
          ),
        ],
      ),
    );
  }
}
