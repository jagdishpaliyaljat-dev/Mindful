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
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:mindful/config/app_themes.dart';
import 'package:mindful/core/extensions/ext_num.dart';

/// Interactive map used to pick the location of a saved place.
///
/// The pin is fixed in the middle of the viewport: panning the map moves the
/// selection, and [onChanged] is called with the new coordinates once the
/// gesture ends.
class LocationMapPicker extends StatefulWidget {
  const LocationMapPicker({
    super.key,
    required this.latitude,
    required this.longitude,
    required this.radiusMeters,
    required this.onChanged,
  });

  final double? latitude;
  final double? longitude;
  final int radiusMeters;
  final ValueChanged<LatLng> onChanged;

  @override
  State<LocationMapPicker> createState() => _LocationMapPickerState();
}

class _LocationMapPickerState extends State<LocationMapPicker> {
  /// Used until a place (or the current location) is known.
  static const _fallbackCenter = LatLng(20.5937, 78.9629);

  final MapController _mapController = MapController();
  late LatLng _center;

  /// Whether the camera moved because of a user action. Used so that
  /// programmatic moves (like the initial layout) never silently set a place.
  bool _userMoved = false;

  /// Set when a tile request fails, so the failure is visible on screen.
  bool _tileError = false;

  @override
  void initState() {
    super.initState();
    _center = _widgetCenter();
  }

  LatLng _widgetCenter() {
    final lat = widget.latitude;
    final lng = widget.longitude;
    return lat != null && lng != null ? LatLng(lat, lng) : _fallbackCenter;
  }

  @override
  void didUpdateWidget(covariant LocationMapPicker oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.latitude == null || widget.longitude == null) return;

    final next = _widgetCenter();
    if (next.latitude == _center.latitude &&
        next.longitude == _center.longitude) {
      return;
    }

    _center = next;

    /// Keep the map in sync when the coordinates change from outside the map
    /// (e.g. the "use my current location" button). The camera does not exist
    /// until the map has been laid out at least once.
    try {
      _mapController.move(next, _mapController.camera.zoom);
    } catch (_) {}
  }

  void _handlePositionChanged(MapCamera camera, bool hasGesture) {
    if (hasGesture) _userMoved = true;

    /// Only store the camera centre here. flutter_map can call this during
    /// layout, and calling setState at that point would throw and blank the
    /// whole screen. The widget is rebuilt when the gesture ends instead.
    _center = camera.center;
  }

  void _handleMapEvent(MapEvent event) {
    if (!_userMoved) return;

    if (event is MapEventMoveEnd || event is MapEventFlingAnimationEnd) {
      _userMoved = false;
      setState(() {});
      widget.onChanged(_center);
    }
  }

  void _handleTap(TapPosition _, LatLng point) {
    _userMoved = true;
    try {
      _mapController.move(point, _mapController.camera.zoom);
    } catch (_) {}
  }

  void _zoomBy(double delta) {
    try {
      final camera = _mapController.camera;
      _mapController.move(
        camera.center,
        (camera.zoom + delta).clamp(3.0, 19.0),
      );
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final hasLocation = widget.latitude != null && widget.longitude != null;

    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: SizedBox(
        height: 230,
        child: Stack(
          children: [
            Positioned.fill(
              child: FlutterMap(
                mapController: _mapController,
                options: MapOptions(
                  initialCenter: _center,
                  initialZoom: hasLocation ? 15 : 5,
                  minZoom: 3,
                  maxZoom: 19,
                  onPositionChanged: _handlePositionChanged,
                  onMapEvent: _handleMapEvent,
                  onTap: _handleTap,
                  interactionOptions: const InteractionOptions(
                    flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                  ),
                ),
                children: [
                  TileLayer(
                    urlTemplate:
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.mindful.android',
                    errorTileCallback: (tile, error, stackTrace) {
                      if (!mounted || _tileError) return;
                      _tileError = true;
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (mounted) setState(() {});
                      });
                    },
                  ),
                  CircleLayer(
                    circles: [
                      CircleMarker(
                        point: _center,
                        radius: widget.radiusMeters.toDouble(),
                        useRadiusInMeter: true,
                        color: AppTheme.cyan.withValues(alpha: 0.16),
                        borderColor: AppTheme.cyan.withValues(alpha: 0.8),
                        borderStrokeWidth: 2,
                      ),
                    ],
                  ),
                ],
              ),
            ),

            /// Fixed centre pin: the point under it is the selected location.
            IgnorePointer(
              child: Center(
                child: Transform.translate(
                  offset: const Offset(0, -19),
                  child: Icon(
                    FluentIcons.location_20_filled,
                    size: 38,
                    color: AppTheme.pink,
                    shadows: const [
                      Shadow(color: Colors.black54, blurRadius: 8),
                    ],
                  ),
                ),
              ),
            ),

            /// Live coordinates of the selected point.
            Positioned(
              left: 10,
              top: 10,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  "${_center.latitude.toStringAsFixed(5)}, ${_center.longitude.toStringAsFixed(5)}",
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
            ),

            /// OpenStreetMap attribution (required by the tile usage policy).
            Positioned(
              right: 6,
              bottom: 4,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  "© OpenStreetMap",
                  style: TextStyle(fontSize: 9, color: Colors.white70),
                ),
              ),
            ),

            /// Zoom controls.
            Positioned(
              right: 8,
              bottom: 28,
              child: Column(
                children: [
                  _ZoomButton(
                    icon: FluentIcons.add_circle_20_filled,
                    onTap: () => _zoomBy(1),
                  ),
                  6.vBox,
                  _ZoomButton(
                    icon: FluentIcons.subtract_circle_20_filled,
                    onTap: () => _zoomBy(-1),
                  ),
                ],
              ),
            ),

            /// Visible tile failure instead of a silently blank map.
            if (_tileError)
              Positioned(
                left: 10,
                right: 10,
                bottom: 26,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppTheme.coral.withValues(alpha: 0.92),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Text(
                    "Couldn't load map tiles. Check your internet connection.",
                    style: TextStyle(fontSize: 10.5, color: Colors.white),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ZoomButton extends StatelessWidget {
  const _ZoomButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black.withValues(alpha: 0.55),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Icon(icon, size: 18, color: Colors.white),
        ),
      ),
    );
  }
}
