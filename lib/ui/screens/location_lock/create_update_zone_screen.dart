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
import 'package:latlong2/latlong.dart';
import 'package:mindful/config/app_themes.dart';
import 'package:mindful/core/extensions/ext_build_context.dart';
import 'package:mindful/core/extensions/ext_num.dart';
import 'package:mindful/core/extensions/ext_widget.dart';
import 'package:mindful/core/services/method_channel_service.dart';
import 'package:mindful/models/location_zone.dart';
import 'package:mindful/providers/restrictions/location_lock_provider.dart';
import 'package:mindful/ui/common/content_section_header.dart';
import 'package:mindful/ui/common/default_fab_button.dart';
import 'package:mindful/ui/common/default_segmented_button.dart';
import 'package:mindful/ui/common/rounded_container.dart';
import 'package:mindful/ui/common/scaffold_shell.dart';
import 'package:mindful/ui/common/sliver_distracting_apps_list.dart';
import 'package:mindful/ui/common/sliver_tabs_bottom_padding.dart';
import 'package:mindful/ui/common/styled_text.dart';
import 'package:mindful/ui/screens/location_lock/location_map_picker.dart';

/// Create / edit a saved place for the location based lock system.
class CreateUpdateZoneScreen extends ConsumerStatefulWidget {
  const CreateUpdateZoneScreen({super.key, this.zone});

  final LocationZone? zone;

  @override
  ConsumerState<CreateUpdateZoneScreen> createState() =>
      _CreateUpdateZoneScreenState();
}

class _CreateUpdateZoneScreenState
    extends ConsumerState<CreateUpdateZoneScreen> {
  late final TextEditingController _nameController;
  late final List<String> _apps;
  double? _latitude;
  double? _longitude;
  int _radiusMeters = 300;
  bool _lockOnEnter = true;
  bool _isLocating = false;

  bool get _isEditing => widget.zone != null;
  bool get _hasLocation => _latitude != null && _longitude != null;

  @override
  void initState() {
    super.initState();
    final zone = widget.zone;

    _nameController = TextEditingController(text: zone?.name ?? "");
    _apps = [...?zone?.apps];
    _latitude = zone?.latitude;
    _longitude = zone?.longitude;
    _radiusMeters = zone?.radiusMeters ?? 300;
    _lockOnEnter = zone?.lockOnEnter ?? true;

    MethodChannelService.instance.trace("CreateZone.initState");
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _useCurrentLocation() async {
    setState(() => _isLocating = true);

    final coordinate =
        await ref.read(locationLockProvider.notifier).currentLocation();

    if (!mounted) return;

    setState(() {
      _isLocating = false;
      if (coordinate != null) {
        _latitude = coordinate.latitude;
        _longitude = coordinate.longitude;
      }
    });

    if (coordinate == null) {
      context.showSnackAlert(
        "Couldn't get your location. Grant location permission and make sure GPS is on.",
      );
    }
  }

  Future<void> _openInMaps() async {
    if (!_hasLocation) return;

    final label = Uri.encodeComponent(_nameController.text.trim());
    await MethodChannelService.instance.launchUrl(
      "geo:$_latitude,$_longitude?q=$_latitude,$_longitude($label)",
    );
  }

  Future<void> _save() async {
    final name = _nameController.text.trim();

    if (name.isEmpty) {
      context.showSnackAlert("Give this place a name");
      return;
    }

    if (!_hasLocation) {
      context.showSnackAlert("Set this place's location first");
      return;
    }

    if (_apps.isEmpty) {
      context.showSnackAlert("Pick at least one app to lock");
      return;
    }

    final zone = LocationZone(
      id: widget.zone?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
      name: name,
      latitude: _latitude!,
      longitude: _longitude!,
      radiusMeters: _radiusMeters,
      apps: [..._apps],
      enabled: widget.zone?.enabled ?? true,
      lockOnEnter: _lockOnEnter,
    );

    await ref.read(locationLockProvider.notifier).upsert(zone);

    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final permissions = ref.watch(
      locationLockProvider.select((v) => v.permissions),
    );

    return ScaffoldShell(
      items: [
        NavbarItem(
          icon: FluentIcons.location_20_regular,
          filledIcon: FluentIcons.location_20_filled,
          titleText: _isEditing ? "Edit place" : "New place",
          fab: DefaultFabButton(
            icon: _isEditing
                ? FluentIcons.arrow_upload_20_filled
                : FluentIcons.checkmark_circle_20_filled,
            label: _isEditing ? "Update place" : "Save place",
            onPressed: _save,
          ),
          sliverBody: CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              _LocationPickerCard(
                latitude: _latitude,
                longitude: _longitude,
                radiusMeters: _radiusMeters,
                isLocating: _isLocating,
                finePermission: permissions.fine,
                backgroundPermission: permissions.background,
                onLocationPicked: (LatLng point) => setState(() {
                  _latitude = point.latitude;
                  _longitude = point.longitude;
                }),
                onUseCurrentLocation: _isLocating ? null : _useCurrentLocation,
                onOpenMaps: _hasLocation ? _openInMaps : null,
                onRequestPermission: () =>
                    ref.read(locationLockProvider.notifier).requestPermission(),
                onOpenSettings: () =>
                    ref.read(locationLockProvider.notifier).openAppSettings(),
              ).sliver,

              ContentSectionHeader(title: "Place details").sliver,

              /// Place name
              RoundedContainer(
                circularRadius: AppTheme.radiusMd,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: TextField(
                  controller: _nameController,
                  maxLength: 32,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: "Place name",
                    hintText: "e.g. College library, Gym, Home",
                    counterText: "",
                    border: InputBorder.none,
                  ),
                ),
              ),

              10.vSliverBox,

              /// Radius
              RoundedContainer(
                circularRadius: AppTheme.radiusMd,
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          FluentIcons.target_20_regular,
                          size: 18,
                          color: AppTheme.cyan,
                        ),
                        8.hBox,
                        Expanded(
                          child: StyledText(
                            "How big is this place?",
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        StyledText(
                          "$_radiusMeters m",
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.cyan,
                        ),
                      ],
                    ),
                    Slider(
                      value: _radiusMeters.toDouble(),
                      min: 100,
                      max: 2000,
                      divisions: 19,
                      activeColor: AppTheme.cyan,
                      label: "$_radiusMeters m",
                      onChanged: (value) =>
                          setState(() => _radiusMeters = value.round()),
                    ),
                    StyledText(
                      "Apps lock within $_radiusMeters metres of this place.",
                      fontSize: 11.5,
                      isSubtitle: true,
                    ),
                  ],
                ),
              ),

              10.vSliverBox,

              /// When to lock
              RoundedContainer(
                circularRadius: AppTheme.radiusMd,
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          FluentIcons.shield_lock_20_filled,
                          size: 18,
                          color: AppTheme.violet,
                        ),
                        8.hBox,
                        StyledText(
                          "When should the apps lock?",
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ],
                    ),
                    12.vBox,
                    SizedBox(
                      width: double.infinity,
                      child: DefaultSegmentedButton<bool>(
                        selected: _lockOnEnter,
                        onChanged: (value) =>
                            setState(() => _lockOnEnter = value),
                        segments: [
                          SegmentItem(
                            value: true,
                            label: "At this place",
                            icon: FluentIcons.location_20_regular,
                          ),
                          SegmentItem(
                            value: false,
                            label: "Away from here",
                            icon: FluentIcons.arrow_sync_20_filled,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              ContentSectionHeader(title: "Apps to lock").sliver,
              StyledText(
                "These apps will be paused automatically based on the place above.",
                fontSize: 11.5,
                isSubtitle: true,
              ).sliver,
              6.vSliverBox,

              SliverDistractingAppsList(
                distractingApps: _apps,
                hiddenApps: const [],
                isInsideModalSheet: false,
                onSelectionChanged: (package, isSelected) {
                  setState(() {
                    if (isSelected) {
                      if (!_apps.contains(package)) _apps.add(package);
                    } else {
                      _apps.remove(package);
                    }
                  });
                },
              ),

              const SliverTabsBottomPadding(),
            ],
          ),
        ),
      ],
    );
  }
}

class _LocationPickerCard extends StatelessWidget {
  const _LocationPickerCard({
    required this.latitude,
    required this.longitude,
    required this.radiusMeters,
    required this.isLocating,
    required this.finePermission,
    required this.backgroundPermission,
    required this.onLocationPicked,
    required this.onUseCurrentLocation,
    required this.onOpenMaps,
    required this.onRequestPermission,
    required this.onOpenSettings,
  });

  final double? latitude;
  final double? longitude;
  final int radiusMeters;
  final bool isLocating;
  final bool finePermission;
  final bool backgroundPermission;
  final ValueChanged<LatLng> onLocationPicked;
  final VoidCallback? onUseCurrentLocation;
  final VoidCallback? onOpenMaps;
  final VoidCallback onRequestPermission;
  final VoidCallback onOpenSettings;

  bool get _hasLocation => latitude != null && longitude != null;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final white = Colors.white;

    return RoundedContainer(
      circularRadius: 28,
      padding: const EdgeInsets.all(18),
      alignment: Alignment.topLeft,
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF0B2B33), Color(0xFF10123A), Color(0xFF141120)],
      ),
      borderColor: AppTheme.cyan.withValues(alpha: 0.32),
      boxShadow: AppTheme.glow(AppTheme.cyan, opacity: 0.24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      AppTheme.cyan.withValues(alpha: 0.95),
                      AppTheme.violet.withValues(alpha: 0.9),
                    ],
                  ),
                  boxShadow: AppTheme.glow(AppTheme.cyan, opacity: 0.35),
                ),
                child: const Icon(
                  FluentIcons.location_20_filled,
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
                      "This place",
                      color: white,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                    4.vBox,
                    StyledText(
                      _hasLocation
                          ? "${latitude!.toStringAsFixed(5)}, ${longitude!.toStringAsFixed(5)}"
                          : "Location not set yet",
                      color: white.withValues(alpha: 0.62),
                      fontSize: 11.5,
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: (_hasLocation ? AppTheme.lime : AppTheme.pink)
                      .withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: StyledText(
                  _hasLocation ? "Ready" : "Required",
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: _hasLocation ? AppTheme.lime : AppTheme.pink,
                ),
              ),
            ],
          ),
          14.vBox,

          /// Pick the place directly on the map, or use the current location.
          LocationMapPicker(
            latitude: latitude,
            longitude: longitude,
            radiusMeters: radiusMeters,
            onChanged: onLocationPicked,
          ),
          8.vBox,
          StyledText(
            "Drag or tap the map to move the pin to this place.  ·  v5",
            color: white.withValues(alpha: 0.55),
            fontSize: 10.5,
          ),
          12.vBox,
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: onUseCurrentLocation,
              icon: isLocating
                  ? SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: scheme.onPrimary,
                      ),
                    )
                  : const Icon(FluentIcons.my_location_20_filled, size: 18),
              label: Text(
                isLocating
                    ? "Finding you..."
                    : _hasLocation
                        ? "Update to my current location"
                        : "Use my current location",
              ),
              style: FilledButton.styleFrom(
                backgroundColor: white.withValues(alpha: 0.14),
                foregroundColor: white,
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
          ),
          if (onOpenMaps != null)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: onOpenMaps,
                icon: const Icon(FluentIcons.map_20_regular, size: 16),
                label: const Text("Open in Maps"),
                style: TextButton.styleFrom(
                  foregroundColor: white.withValues(alpha: 0.8),
                  textStyle: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          if (!finePermission) ...[
            10.vBox,
            _PermissionHint(
              text:
                  "Allow precise location so Mindful can tell when you arrive or leave.",
              actionLabel: "Allow location",
              onAction: onRequestPermission,
              color: AppTheme.coral,
            ),
          ] else if (!backgroundPermission) ...[
            10.vBox,
            _PermissionHint(
              text:
                  "Choose \"Allow all the time\" so locks keep working while the app is closed.",
              actionLabel: "Open settings",
              onAction: onOpenSettings,
              color: AppTheme.pink,
            ),
          ],
        ],
      ),
    );
  }
}

class _PermissionHint extends StatelessWidget {
  const _PermissionHint({
    required this.text,
    required this.actionLabel,
    required this.onAction,
    required this.color,
  });

  final String text;
  final String actionLabel;
  final VoidCallback onAction;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.22)),
      ),
      child: Row(
        children: [
          Icon(FluentIcons.alert_20_filled, size: 16, color: color),
          8.hBox,
          Expanded(
            child: StyledText(
              text,
              fontSize: 11,
              color: Colors.white.withValues(alpha: 0.75),
            ),
          ),
          6.hBox,
          TextButton(
            onPressed: onAction,
            style: TextButton.styleFrom(
              foregroundColor: color,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              minimumSize: const Size(0, 32),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(
              actionLabel,
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
