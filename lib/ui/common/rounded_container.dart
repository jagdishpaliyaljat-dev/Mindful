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

class RoundedContainer extends StatelessWidget {
  /// A decorated container with the provided properties
  ///
  /// If [onPressed] is not null then it build a inkwell widget, otherwise build a normal container with the decorations
  const RoundedContainer({
    super.key,
    this.height,
    this.width,
    this.color,
    this.gradient,
    this.borderRadius,
    this.borderColor,
    this.borderWidth = 1,
    this.boxShadow,
    this.child,
    this.onPressed,
    this.circularRadius = AppTheme.radiusLg,
    this.margin = EdgeInsets.zero,
    this.padding = EdgeInsets.zero,
    this.alignment = Alignment.center,
    this.clipBehavior = Clip.antiAlias,
  });

  final double? height;
  final double? width;
  final Color? color;
  final Gradient? gradient;
  final Color? borderColor;
  final double borderWidth;
  final List<BoxShadow>? boxShadow;
  final double circularRadius;
  final BorderRadius? borderRadius;
  final EdgeInsets margin;
  final EdgeInsets padding;
  final Widget? child;
  final VoidCallback? onPressed;
  final AlignmentGeometry alignment;
  final Clip clipBehavior;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = scheme.brightness == Brightness.dark;
    final radius = borderRadius ?? BorderRadius.circular(circularRadius);

    final resolvedColor = gradient != null
        ? null
        : color ??
            (isDark
                ? scheme.surfaceContainer.withValues(alpha: 0.78)
                : scheme.surfaceContainer);

    final resolvedBorder = Border.all(
      color: borderColor ??
          (isDark
              ? Colors.white.withValues(alpha: 0.08)
              : scheme.outlineVariant.withValues(alpha: 0.8)),
      width: borderWidth,
    );

    final resolvedShadow = boxShadow ??
        (isDark
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.35),
                  blurRadius: 28,
                  spreadRadius: -12,
                  offset: const Offset(0, 14),
                ),
              ]
            : [
                BoxShadow(
                  color: scheme.shadow.withValues(alpha: 0.06),
                  blurRadius: 24,
                  spreadRadius: -8,
                  offset: const Offset(0, 10),
                ),
              ]);

    final decoration = BoxDecoration(
      color: resolvedColor,
      gradient: gradient,
      borderRadius: radius,
      border: resolvedBorder,
      boxShadow: resolvedShadow,
    );

    if (onPressed == null) {
      return Container(
        width: width,
        height: height,
        margin: margin,
        padding: padding,
        alignment: alignment,
        decoration: decoration,
        clipBehavior: clipBehavior,
        child: child,
      );
    }

    return Container(
      width: width,
      height: height,
      margin: margin,
      decoration: decoration,
      clipBehavior: clipBehavior,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onPressed,
          splashFactory: InkSparkle.splashFactory,
          splashColor: scheme.primary.withValues(alpha: 0.14),
          highlightColor: scheme.primary.withValues(alpha: 0.06),
          borderRadius: radius,
          child: Padding(
            padding: padding,
            child: Align(
              alignment: alignment,
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}
