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
import 'package:mindful/core/extensions/ext_num.dart';
import 'package:mindful/core/extensions/ext_widget.dart';
import 'package:mindful/core/services/method_channel_service.dart';
import 'package:mindful/core/utils/widget_utils.dart';
import 'package:mindful/providers/restrictions/location_lock_provider.dart';
import 'package:mindful/ui/common/content_section_header.dart';
import 'package:mindful/ui/common/default_fab_button.dart';
import 'package:mindful/ui/common/rounded_container.dart';
import 'package:mindful/ui/common/scaffold_shell.dart';
import 'package:mindful/ui/common/sliver_tabs_bottom_padding.dart';
import 'package:mindful/ui/common/styled_text.dart';
import 'package:mindful/ui/screens/location_lock/create_update_zone_screen.dart';
import 'package:mindful/ui/screens/location_lock/location_zone_card.dart';
import 'package:sliver_tools/sliver_tools.dart';

/// Location based lock system: pause distracting apps automatically at saved
/// places.
class LocationLockScreen extends ConsumerStatefulWidget {
  const LocationLockScreen({super.key});

  @override
  ConsumerState<LocationLockScreen> createState() => _LocationLockScreenState();
}

class _LocationLockScreenState extends ConsumerState<LocationLockScreen>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    MethodChannelService.instance.trace("LocationLockScreen.initState");
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.read(locationLockProvider.notifier).refreshPermissions();
    }
  }

  void _openNewZone() {
    MethodChannelService.instance.trace("LocationLockScreen.openNewZone");
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const CreateUpdateZoneScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lockState = ref.watch(locationLockProvider);

    return ScaffoldShell(
      items: [
        NavbarItem(
          icon: FluentIcons.location_20_regular,
          filledIcon: FluentIcons.location_20_filled,
          titleText: "Location lock",
          fab: DefaultFabButton(
            label: "New place",
            icon: FluentIcons.location_add_20_filled,
            onPressed: _openNewZone,
          ),
          sliverBody: CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              _LocationHeroCard(state: lockState).sliver,
              if (!lockState.permissions.isReady) ...[
                10.vSliverBox,
                _PermissionCard(state: lockState).sliver,
              ],
              ContentSectionHeader(title: "Saved places").sliver,
              if (lockState.isLoading)
                const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 40),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                )
              else if (lockState.zones.isEmpty)
                _EmptyPlacesCard(onAddPlace: _openNewZone).sliver
              else
                SliverAnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  child: SliverList.builder(
                    itemCount: lockState.zones.length,
                    itemBuilder: (context, index) => LocationZoneCard(
                      zone: lockState.zones[index],
                      position: getItemPositionInList(
                        index,
                        lockState.zones.length,
                      ),
                    ),
                  ),
                ),
              const SliverTabsBottomPadding(),
            ],
          ),
        ),
      ],
    );
  }
}

class _LocationHeroCard extends StatelessWidget {
  const _LocationHeroCard({required this.state});

  final LocationLockState state;

  @override
  Widget build(BuildContext context) {
    final white = Colors.white;
    final totalApps =
        state.zones.fold<int>(0, (sum, zone) => sum + zone.apps.length);

    return RoundedContainer(
      circularRadius: 30,
      padding: const EdgeInsets.all(22),
      alignment: Alignment.topLeft,
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF0E2A46), Color(0xFF14153F), Color(0xFF141120)],
      ),
      borderColor: AppTheme.cyan.withValues(alpha: 0.30),
      boxShadow: AppTheme.glow(AppTheme.iris, opacity: 0.28),
      child: Stack(
        children: [
          Positioned(
            right: -18,
            top: -22,
            child: Icon(
              FluentIcons.location_20_filled,
              size: 116,
              color: white.withValues(alpha: 0.045),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [AppTheme.cyan, AppTheme.iris],
                      ),
                      boxShadow: AppTheme.glow(AppTheme.cyan, opacity: 0.34),
                    ),
                    child: const Icon(
                      FluentIcons.location_live_20_filled,
                      color: Colors.white,
                      size: 24,
                    ),
                  ),
                  12.hBox,
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        StyledText(
                          "Places that keep you focused",
                          color: white,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          maxLines: 2,
                        ),
                        4.vBox,
                        StyledText(
                          "Pause apps automatically when you arrive at or leave a spot.",
                          color: white.withValues(alpha: 0.60),
                          fontSize: 11.5,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              20.vBox,
              Row(
                children: [
                  _HeroStat(
                    value: "${state.zones.length}",
                    label: state.zones.length == 1 ? "place" : "places",
                  ),
                  10.hBox,
                  _HeroStat(
                    value: "${state.activeZones.length}",
                    label: "active",
                    accent: AppTheme.lime,
                  ),
                  10.hBox,
                  _HeroStat(
                    value: "$totalApps",
                    label: "apps locked",
                    accent: AppTheme.pink,
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HeroStat extends StatelessWidget {
  const _HeroStat({
    required this.value,
    required this.label,
    this.accent = AppTheme.cyan,
  });

  final String value;
  final String label;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 12),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.07),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            StyledText(
              value,
              color: accent,
              fontSize: 19,
              fontWeight: FontWeight.w800,
            ),
            2.vBox,
            StyledText(
              label,
              color: Colors.white.withValues(alpha: 0.58),
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
            ),
          ],
        ),
      ),
    );
  }
}

class _PermissionCard extends ConsumerWidget {
  const _PermissionCard({required this.state});

  final LocationLockState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final needsFine = !state.permissions.fine;
    final accent = needsFine ? AppTheme.coral : AppTheme.pink;
    final scheme = Theme.of(context).colorScheme;

    return RoundedContainer(
      circularRadius: 24,
      padding: const EdgeInsets.all(14),
      gradient: LinearGradient(
        colors: [
          accent.withValues(alpha: 0.16),
          scheme.surfaceContainer.withValues(alpha: 0.85),
        ],
      ),
      borderColor: accent.withValues(alpha: 0.30),
      alignment: Alignment.centerLeft,
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: accent.withValues(alpha: 0.16),
            ),
            child: Icon(
              needsFine
                  ? FluentIcons.location_20_filled
                  : FluentIcons.shield_lock_20_filled,
              size: 18,
              color: accent,
            ),
          ),
          12.hBox,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                StyledText(
                  needsFine
                      ? "Location permission needed"
                      : "Allow background location",
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
                3.vBox,
                StyledText(
                  needsFine
                      ? "Mindful needs your location to detect when you reach a saved place."
                      : "Set location access to \"Allow all the time\" so locks work when the app is closed.",
                  fontSize: 11,
                  isSubtitle: true,
                ),
              ],
            ),
          ),
          6.hBox,
          TextButton(
            onPressed: () {
              final notifier = ref.read(locationLockProvider.notifier);
              if (needsFine) {
                notifier.requestPermission();
              } else {
                notifier.openAppSettings();
              }
            },
            style: TextButton.styleFrom(foregroundColor: accent),
            child: Text(
              needsFine ? "Allow" : "Settings",
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyPlacesCard extends StatelessWidget {
  const _EmptyPlacesCard({required this.onAddPlace});

  final VoidCallback onAddPlace;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return RoundedContainer(
      circularRadius: 26,
      padding: const EdgeInsets.all(22),
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          AppTheme.violet.withValues(alpha: 0.16),
          scheme.surfaceContainer.withValues(alpha: 0.82),
        ],
      ),
      borderColor: AppTheme.violet.withValues(alpha: 0.24),
      alignment: Alignment.center,
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: AppTheme.primaryGradient,
              boxShadow: AppTheme.glow(AppTheme.violet, opacity: 0.32),
            ),
            child: const Icon(
              FluentIcons.location_add_20_filled,
              color: Colors.white,
              size: 26,
            ),
          ),
          14.vBox,
          StyledText(
            "No saved places yet",
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
          6.vBox,
          StyledText(
            "Add your college, gym or home and Mindful will pause the apps that distract you there.",
            fontSize: 11.5,
            isSubtitle: true,
            textAlign: TextAlign.center,
          ),
          16.vBox,
          FilledButton.icon(
            onPressed: onAddPlace,
            icon: const Icon(FluentIcons.add_20_filled, size: 18),
            label: const Text("Add your first place"),
            style: FilledButton.styleFrom(
              backgroundColor: AppTheme.violet.withValues(alpha: 0.22),
              foregroundColor: scheme.onSurface,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
