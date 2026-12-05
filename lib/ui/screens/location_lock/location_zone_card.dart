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
import 'package:mindful/core/enums/item_position.dart';
import 'package:mindful/core/extensions/ext_build_context.dart';
import 'package:mindful/core/extensions/ext_num.dart';
import 'package:mindful/models/app_info.dart';
import 'package:mindful/models/location_zone.dart';
import 'package:mindful/providers/apps/apps_info_provider.dart';
import 'package:mindful/providers/restrictions/location_lock_provider.dart';
import 'package:mindful/ui/common/application_icon.dart';
import 'package:mindful/ui/common/default_slide_to_remove.dart';
import 'package:mindful/ui/common/rounded_container.dart';
import 'package:mindful/ui/common/styled_text.dart';
import 'package:mindful/ui/dialogs/confirmation_dialog.dart';
import 'package:mindful/ui/screens/location_lock/create_update_zone_screen.dart';
import 'package:mindful/ui/transitions/default_hero.dart';

/// A single saved place in the location lock screen.
class LocationZoneCard extends ConsumerWidget {
  const LocationZoneCard({
    super.key,
    required this.zone,
    this.position = ItemPosition.none,
  });

  final LocationZone zone;
  final ItemPosition position;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final apps = ref.watch(
      appsInfoProvider.select(
        (v) => v.valueOrNull == null
            ? <AppInfo>[]
            : zone.apps
                .map((package) => v.valueOrNull?[package])
                .whereType<AppInfo>()
                .toList(growable: false),
      ),
    );

    final accent = zone.lockOnEnter ? AppTheme.cyan : AppTheme.pink;
    final enabled = zone.enabled;

    return DefaultHero(
      tag: "locationZone.${zone.id}",
      child: DefaultSlideToRemove(
        enabled: true,
        key: Key("locationZone.${zone.id}"),
        position: position,
        onDismiss: () => _delete(context, ref),
        child: RoundedContainer(
          circularRadius: 0,
          padding: const EdgeInsets.all(16),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              accent.withValues(alpha: enabled ? 0.20 : 0.08),
              scheme.surfaceContainer.withValues(alpha: 0.88),
            ],
          ),
          borderColor: accent.withValues(alpha: enabled ? 0.40 : 0.14),
          onPressed:
              enabled ? () => _openEditor(context) : () => _openEditor(context),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          accent.withValues(alpha: enabled ? 0.95 : 0.45),
                          AppTheme.iris.withValues(alpha: enabled ? 0.9 : 0.4),
                        ],
                      ),
                      boxShadow:
                          enabled ? AppTheme.glow(accent, opacity: 0.30) : null,
                    ),
                    child: const Icon(
                      FluentIcons.location_20_filled,
                      color: Colors.white,
                      size: 22,
                    ),
                  ),
                  12.hBox,
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        StyledText(
                          zone.name,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        3.vBox,
                        StyledText(
                          zone.modeLabel,
                          fontSize: 11.5,
                          isSubtitle: true,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  Switch(
                    value: enabled,
                    activeTrackColor: accent.withValues(alpha: 0.55),
                    onChanged: (value) => ref
                        .read(locationLockProvider.notifier)
                        .toggle(zone.id, value),
                  ),
                ],
              ),
              14.vBox,
              Row(
                children: [
                  _InfoChip(
                    icon: FluentIcons.people_20_filled,
                    label: zone.apps.length == 1
                        ? "1 app"
                        : "${zone.apps.length} apps",
                    color: accent,
                  ),
                  8.hBox,
                  _InfoChip(
                    icon: FluentIcons.target_20_regular,
                    label: "${zone.radiusMeters} m",
                    color: accent,
                  ),
                  const Spacer(),
                  if (apps.isNotEmpty) _AppPreview(apps: apps),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openEditor(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CreateUpdateZoneScreen(zone: zone),
      ),
    );
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final shouldRemove = await showConfirmationDialog(
      context: context,
      heroTag: "locationZone.${zone.id}",
      title: "Remove this place?",
      info:
          "The lock for \"${zone.name}\" will stop and its geofence will be deleted.",
      icon: FluentIcons.location_off_20_filled,
      positiveLabel: context.locale.dialog_button_remove,
    );

    if (shouldRemove) {
      await ref.read(locationLockProvider.notifier).remove(zone.id);
    }
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.18)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          5.hBox,
          StyledText(
            label,
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ],
      ),
    );
  }
}

class _AppPreview extends StatelessWidget {
  const _AppPreview({required this.apps});

  final List<AppInfo> apps;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final visible = apps.take(4).toList(growable: false);

    return SizedBox(
      height: 24,
      width: visible.length * 17 + 7.0,
      child: Stack(
        children: [
          for (var i = visible.length - 1; i >= 0; i--)
            Positioned(
              left: i * 17,
              child: Container(
                padding: const EdgeInsets.all(1.5),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: scheme.surfaceContainer,
                ),
                child: ApplicationIcon(appInfo: visible[i], size: 9),
              ),
            ),
        ],
      ),
    );
  }
}
