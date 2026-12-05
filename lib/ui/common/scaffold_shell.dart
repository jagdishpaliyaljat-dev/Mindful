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
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:mindful/config/app_constants.dart';
import 'package:mindful/config/app_themes.dart';
import 'package:mindful/config/navigation/app_routes.dart';
import 'package:mindful/core/extensions/ext_build_context.dart';
import 'package:mindful/core/extensions/ext_num.dart';
import 'package:mindful/ui/common/app_background.dart';
import 'package:mindful/ui/common/styled_text.dart';
import 'package:mindful/ui/controllers/tab_controller_provider.dart';
import 'package:skeletonizer/skeletonizer.dart';

@immutable
class NavbarItem {
  final IconData icon;
  final IconData filledIcon;
  final String? titleText;
  final Widget Function(double collapsingPercentage)? titleBuilder;
  final Widget? fab;
  final Widget sliverBody;
  final Widget? appBarBg;
  final List<Widget>? actions;

  const NavbarItem({
    required this.icon,
    required this.filledIcon,
    required this.sliverBody,
    this.titleText,
    this.titleBuilder,
    this.fab,
    this.appBarBg,
    this.actions,
  }) : assert(titleText != null || titleBuilder != null,
            "Title and TitleBuilder both can't be null, Specify at least one of them");
}

/// Global Scaffold navigation bar and tab bar used throughout the app for consistent ui/ux
class ScaffoldShell extends StatefulWidget {
  const ScaffoldShell({
    super.key,
    this.initialTab,
    this.canGoBack = true,
    this.appBarExpandedHeight = 200,
    this.bodyPadding = const EdgeInsets.symmetric(horizontal: 12),
    required this.items,
  });

  final int? initialTab;
  final bool canGoBack;
  final double appBarExpandedHeight;
  final EdgeInsets bodyPadding;
  final List<NavbarItem> items;

  @override
  State<ScaffoldShell> createState() => _ScaffoldShellState();
}

class _ScaffoldShellState extends State<ScaffoldShell>
    with SingleTickerProviderStateMixin {
  final _isBottomNavVisible = ValueNotifier<bool>(true);
  final _appBarScrollOffSet = ValueNotifier<double>(0);
  late final TabController _tabController;

  late final bool _haveMultiTabs = widget.items.length > 1;
  int _selectedTabIndex = 0;
  double _wholeScreenScrollOffSet = 0;

  @override
  void initState() {
    super.initState();

    /// Resolve initial tab index
    _selectedTabIndex = (widget.initialTab ?? 0) % widget.items.length;

    /// Handle tab controller
    _tabController = TabController(
      length: widget.items.length,
      initialIndex: _selectedTabIndex,
      vsync: this,
    );

    _tabController.addListener(() {
      if (mounted) {
        setState(() {
          _selectedTabIndex = _tabController.index;
          _isBottomNavVisible.value = true;
        });
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton:
          widget.items[_selectedTabIndex].fab ?? const SizedBox.shrink(),
      floatingActionButtonAnimator: FloatingActionButtonAnimator.scaling,
      extendBody: true,
      extendBodyBehindAppBar: true,
      bottomNavigationBar: _haveMultiTabs ? _bottomNavBar() : null,
      body: AppBackground(
        /// The controller lives above [TabBarView] so it survives page
        /// switches and keep-alive moves. When the provider is placed inside
        /// each tab, deactivating a page can leave stale dependents on the
        /// provider and trip Flutter's `_dependents.isEmpty` assertion.
        child: TabControllerProvider(
          controller: _tabController,
          child: TabBarView(
            controller: _tabController,
            physics: const BouncingScrollPhysics(),
            children: List.generate(
              widget.items.length,
              (i) => NotificationListener<ScrollNotification>(
                onNotification: (notification) {
                  if (notification is ScrollUpdateNotification) {
                    /// Add app bar offset if current scroll offset is from body
                    final currentOffset = notification.metrics.pixels +
                        (notification.depth == 1
                            ? _appBarScrollOffSet.value
                            : 0);

                    /// Show/Hide bottom bar
                    if (currentOffset >= widget.appBarExpandedHeight &&
                        (currentOffset >= _wholeScreenScrollOffSet + 1)) {
                      _isBottomNavVisible.value = false;
                    } else if (currentOffset <= _wholeScreenScrollOffSet - 1) {
                      _isBottomNavVisible.value = true;
                    }

                    /// Cache offset for whole screen
                    _wholeScreenScrollOffSet = currentOffset == 0
                        ? _wholeScreenScrollOffSet
                        : currentOffset;

                    /// Cache offset for just the app bar only
                    if (notification.depth == 0) {
                      _appBarScrollOffSet.value = currentOffset == 0
                          ? _appBarScrollOffSet.value
                          : currentOffset;
                    }
                  }
                  return false;
                },
                child: NestedScrollView(
                  physics: const BouncingScrollPhysics(),
                  headerSliverBuilder: (_, innerBoxIsScrolled) =>
                      [_sliverAppBar(i, innerBoxIsScrolled)],
                  body: Padding(
                    padding: widget.bodyPadding,
                    child: widget.items[i].sliverBody,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _sliverAppBar(
    int tabIndex,
    bool innerBoxIsScrolled,
  ) {
    final navItem = widget.items[tabIndex];
    final isRtl = Directionality.of(context) == TextDirection.rtl;

    return AnimatedBuilder(
      animation: _appBarScrollOffSet,
      builder: (context, constraints) {
        // Calculate the scroll percentage
        final percentage = (_appBarScrollOffSet.value /
                (widget.appBarExpandedHeight - kToolbarHeight))
            .clamp(0.0, 1.0);

        // Interpolate the color for the AppBar
        final appBarColor = Color.lerp(
          Theme.of(context).colorScheme.surface.withValues(alpha: 0),
          Theme.of(context).colorScheme.surface.withValues(alpha: 0.92),
          percentage,
        );

        // Interpolate left padding for the AppBar's title
        final leftPadding = widget.canGoBack ? 44 * percentage : 0.0;

        return SliverAppBar(
          expandedHeight: widget.appBarExpandedHeight,
          collapsedHeight: kToolbarHeight,
          pinned: !_haveMultiTabs,
          stretch: true,
          primary: true,
          backgroundColor: _haveMultiTabs
              ? (innerBoxIsScrolled
                  ? Theme.of(context)
                      .colorScheme
                      .surface
                      .withValues(alpha: 0.92)
                  : Colors.transparent)
              : appBarColor,
          surfaceTintColor: Colors.transparent,
          automaticallyImplyLeading: false,
          actions: [
            ...navItem.actions ?? [],
            widget.bodyPadding.right.hBox,
          ],
          leading: widget.canGoBack
              ? IconButton(
                  icon: Icon(
                    FluentIcons.chevron_left_24_filled,
                    color: Theme.of(context).colorScheme.onSecondaryContainer,
                  ),
                  onPressed: () => context.popOrPushReplace(AppRoutes.homePath),
                )
              : null,
          flexibleSpace: FlexibleSpaceBar(
            expandedTitleScale: 1.75,
            background: innerBoxIsScrolled ? null : navItem.appBarBg,
            collapseMode: CollapseMode.parallax,
            titlePadding: EdgeInsets.only(
              bottom: 13,
              left: isRtl ? 0 : widget.bodyPadding.left + leftPadding,
              right: isRtl ? widget.bodyPadding.right + leftPadding : 0,
            ),
            title: navItem.titleBuilder?.call(1 - percentage) ??
                AppBarTitle(titleText: navItem.titleText!),
          ),
        );
      },
    );
  }

  void _selectTab(int index) {
    if (index == _selectedTabIndex) return;
    HapticFeedback.selectionClick();
    _tabController.animateTo(
      index,
      duration: AppConstants.defaultAnimDuration,
      curve: AppConstants.defaultCurve,
    );
  }

  Widget _bottomNavBar() {
    final scheme = Theme.of(context).colorScheme;
    final bottomInset = MediaQuery.of(context).padding.bottom;

    return ValueListenableBuilder<bool>(
      valueListenable: _isBottomNavVisible,
      builder: (context, isVisible, child) => AnimatedContainer(
        height: isVisible ? (82 + bottomInset) : 0,
        duration: 300.ms,
        curve: isVisible ? Curves.easeOut : Curves.easeOut.flipped,
        alignment: Alignment.bottomCenter,
        child: SingleChildScrollView(child: child),
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(16, 0, 16, 12 + bottomInset),
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                scheme.surfaceContainerHigh.withValues(alpha: 0.96),
                scheme.surfaceContainer.withValues(alpha: 0.92),
              ],
            ),
            borderRadius: BorderRadius.circular(26),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.10),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.32),
                blurRadius: 30,
                spreadRadius: -12,
                offset: const Offset(0, 16),
              ),
              BoxShadow(
                color: scheme.primary.withValues(alpha: 0.20),
                blurRadius: 36,
                spreadRadius: -10,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(26),
            child: Stack(
              children: [
                /// Subtle top sheen for a glassy premium edge
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: 1,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Colors.white.withValues(alpha: 0),
                          Colors.white.withValues(alpha: 0.22),
                          Colors.white.withValues(alpha: 0),
                        ],
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                  child: Row(
                    children: List.generate(widget.items.length, (index) {
                      final item = widget.items[index];
                      final title = item.titleText!;
                      final trimmedTitle = title.length >= 14
                          ? "${title.substring(0, 9)}..."
                          : title;

                      return _DockItem(
                        icon: item.icon,
                        filledIcon: item.filledIcon,
                        label: trimmedTitle,
                        selected: index == _selectedTabIndex,
                        onTap: () => _selectTab(index),
                      );
                    }),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DockItem extends StatelessWidget {
  const _DockItem({
    required this.icon,
    required this.filledIcon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final IconData filledIcon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        label: label,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: SizedBox(
            height: 54,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 280),
                  curve: Curves.easeOutCubic,
                  width: selected ? 48 : 36,
                  height: 32,
                  decoration: BoxDecoration(
                    gradient: selected ? AppTheme.primaryGradient : null,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: selected
                        ? AppTheme.glow(AppTheme.violet, opacity: 0.5)
                        : null,
                  ),
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 240),
                    switchInCurve: Curves.easeOutBack,
                    switchOutCurve: Curves.easeIn,
                    transitionBuilder: (child, animation) => ScaleTransition(
                      scale: animation,
                      child: FadeTransition(opacity: animation, child: child),
                    ),
                    child: Icon(
                      selected ? filledIcon : icon,
                      key: ValueKey<bool>(selected),
                      size: selected ? 20 : 21,
                      color: selected
                          ? Colors.white
                          : scheme.onSurfaceVariant.withValues(alpha: 0.9),
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                StyledText(
                  label,
                  fontSize: 9.5,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  letterSpacing: 0.1,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected ? scheme.onSurface : scheme.onSurfaceVariant,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class AppBarTitle extends StatelessWidget {
  const AppBarTitle({
    super.key,
    required this.titleText,
  });

  final String titleText;

  @override
  Widget build(BuildContext context) {
    return Skeleton.leaf(
      child: StyledText(
        titleText.isEmpty ? "Title" : titleText,
        fontSize: 26,
        maxLines: 2,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.6,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}
