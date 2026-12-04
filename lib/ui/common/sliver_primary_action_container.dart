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
import 'package:mindful/core/extensions/ext_num.dart';
import 'package:mindful/core/extensions/ext_widget.dart';
import 'package:mindful/config/app_constants.dart';
import 'package:mindful/ui/common/rounded_container.dart';
import 'package:mindful/ui/common/styled_text.dart';
import 'package:sliver_tools/sliver_tools.dart';

class SliverPrimaryActionContainer extends StatelessWidget {
  /// [RoundedContainer] with primary accent and a CTA button
  const SliverPrimaryActionContainer({
    super.key,
    required this.isVisible,
    required this.title,
    required this.information,
    required this.icon,
    this.margin = EdgeInsets.zero,
    this.positiveBtn,
    this.negativeBtn,
    this.radius,
  });

  final bool isVisible;
  final String title;
  final String information;
  final EdgeInsets margin;
  final IconData icon;
  final Widget? positiveBtn;
  final Widget? negativeBtn;
  final BorderRadius? radius;

  @override
  Widget build(BuildContext context) {
    return SliverAnimatedPaintExtent(
      duration: AppConstants.defaultAnimDuration,
      curve: Curves.easeOutBack,
      child: SliverVisibility(
        visible: isVisible,
        sliver: RoundedContainer(
          borderRadius: radius ?? BorderRadius.circular(AppTheme.radiusLg),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Theme.of(context).colorScheme.primary.withValues(alpha: 0.24),
              Theme.of(context).colorScheme.secondary.withValues(alpha: 0.14),
            ],
          ),
          borderColor: Theme.of(context)
              .colorScheme
              .primary
              .withValues(alpha: 0.28),
          boxShadow: AppTheme.glow(
            Theme.of(context).colorScheme.primary,
            opacity: 0.22,
          ),
          padding: const EdgeInsets.all(18),
          margin: margin,
          child: SingleChildScrollView(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: Theme.of(context)
                        .colorScheme
                        .primary
                        .withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    icon,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),

                12.vBox,

                /// title
                StyledText(
                  title,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),

                2.vBox,

                ///  info
                StyledText(
                  information,
                  fontSize: 12,
                ),

                12.vBox,

                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    negativeBtn ?? 0.vBox,
                    const Spacer(),
                    positiveBtn ?? 0.vBox,
                  ],
                ),
              ],
            ),
          ),
        ).sliver,
      ),
    );
  }
}
