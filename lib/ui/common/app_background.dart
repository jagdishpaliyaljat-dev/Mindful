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

/// Full-screen aurora backdrop used behind the app shell.
///
/// Three soft radial orbs (violet, cyan, pink) float over the base surface.
/// Everything is painted with cheap radial gradients instead of blur filters so
/// it stays smooth on mid-range phones.
class AppBackground extends StatelessWidget {
  const AppBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = scheme.brightness == Brightness.dark;
    final strength = isDark ? 1.0 : 0.55;

    return Stack(
      fit: StackFit.expand,
      children: [
        ColoredBox(color: scheme.surface),

        /// Top-left violet bloom
        Positioned(
          top: -180,
          left: -140,
          child: _Orb(
            size: 420,
            color: AppTheme.violet.withValues(alpha: 0.34 * strength),
          ),
        ),

        /// Right cyan bloom
        Positioned(
          top: 120,
          right: -180,
          child: _Orb(
            size: 380,
            color: AppTheme.cyan.withValues(alpha: 0.20 * strength),
          ),
        ),

        /// Bottom pink bloom
        Positioned(
          bottom: -220,
          left: -60,
          child: _Orb(
            size: 460,
            color: AppTheme.pink.withValues(alpha: 0.18 * strength),
          ),
        ),

        /// Fine vignette to keep text crisp at the edges.
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                radius: 1.15,
                colors: [
                  Colors.transparent,
                  scheme.surface.withValues(alpha: isDark ? 0.55 : 0.25),
                ],
                stops: const [0.55, 1],
              ),
            ),
          ),
        ),

        child,
      ],
    );
  }
}

class _Orb extends StatelessWidget {
  const _Orb({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [color, color.withValues(alpha: 0)],
            stops: const [0.0, 1.0],
          ),
        ),
      ),
    );
  }
}
