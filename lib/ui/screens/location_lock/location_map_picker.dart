/*
 *
 *  * Copyright (c) 2024 Mindful (https://github.com/akaMrNagar/Mindful)
 *  * Author : Pawan Nagar (https://github.com/akaMrNagar)
 *  *
 *  * This source code is licensed under the GPL-2.0 license license found in the
 *  * LICENSE file in the root directory of this source tree.
 *
 */

import 'dart:math' as math;

import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'package:mindful/config/app_themes.dart';
import 'package:mindful/core/extensions/ext_num.dart';
import 'package:mindful/core/services/method_channel_service.dart';

/// Interactive map used to pick the location of a saved place.
///
/// Deliberately built on top of plain `Image.network` tiles instead of a map
/// package: the picker is a small widget inside a scrolling page, and a full
/// map library is both heavier and less predictable there.
///
/// The pin is fixed in the middle of the viewport: panning or tapping the map
/// moves the selection, and [onChanged] is called with the new coordinates.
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

  static const _tileSize = 256.0;
  static const _minZoom = 3;
  static const _maxZoom = 18;

  late LatLng _center;
  late int _zoom;

  @override
  void initState() {
    super.initState();
    _center = _widgetCenter();
    _zoom = widget.latitude != null && widget.longitude != null ? 15 : 5;
    MethodChannelService.instance.trace("MapPicker.initState zoom=$_zoom");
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
  }

  // ---------------------------------------------------------------- helpers

  double _worldSize() => _tileSize * math.pow(2, _zoom);

  double _lngToX(double lng) => (lng + 180) / 360 * _worldSize();

  double _latToY(double lat) {
    final sinLat = math.sin(lat * math.pi / 180).clamp(-0.9999, 0.9999);
    return (0.5 - math.log((1 + sinLat) / (1 - sinLat)) / (4 * math.pi)) *
        _worldSize();
  }

  double _xToLng(double x) => x / _worldSize() * 360 - 180;

  double _yToLat(double y) {
    final n = math.pi - 2 * math.pi * y / _worldSize();
    return 180 / math.pi * math.atan(0.5 * (math.exp(n) - math.exp(-n)));
  }

  /// Metres covered by one screen pixel at the current centre and zoom.
  double _metersPerPixel() =>
      156543.03392 *
      math.cos(_center.latitude * math.pi / 180) /
      math.pow(2, _zoom);

  void _panBy(double dx, double dy) {
    // Dragging right moves the map content right, so the centre moves left.
    final x = (_lngToX(_center.longitude) - dx) % _worldSize();
    final y = (_latToY(_center.latitude) - dy).clamp(
      0.0,
      _worldSize() - 1,
    );

    setState(() {
      _center = LatLng(
        _yToLat(y),
        _xToLng(x < 0 ? x + _worldSize() : x),
      );
    });
  }

  void _selectPoint(Size size, Offset position) {
    final x = _lngToX(_center.longitude) - size.width / 2 + position.dx;
    final y = _latToY(_center.latitude) - size.height / 2 + position.dy;

    setState(() {
      _center = LatLng(
        _yToLat(y.clamp(0.0, _worldSize() - 1)),
        _xToLng(x % _worldSize()),
      );
    });

    widget.onChanged(_center);
  }

  void _zoomBy(int delta) {
    final next = (_zoom + delta).clamp(_minZoom, _maxZoom);
    if (next == _zoom) return;
    setState(() => _zoom = next);
  }

  // ------------------------------------------------------------------ build

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: SizedBox(
        height: 230,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final size = Size(constraints.maxWidth, constraints.maxHeight);

            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onPanUpdate: (details) =>
                  _panBy(details.delta.dx, details.delta.dy),
              onPanEnd: (_) => widget.onChanged(_center),
              onTapUp: (details) => _selectPoint(size, details.localPosition),
              child: Stack(
                children: [
                  Positioned.fill(
                      child: _MapTiles(
                    center: _center,
                    zoom: _zoom,
                    size: size,
                    worldSize: _worldSize(),
                    lngToX: _lngToX,
                    latToY: _latToY,
                  )),

                  /// Geofence preview.
                  Positioned.fill(
                    child: IgnorePointer(
                        child: _RadiusCircle(
                      metersPerPixel: _metersPerPixel(),
                      radiusMeters: widget.radiusMeters,
                      size: size,
                    )),
                  ),

                  /// Fixed centre pin: the point under it is the place.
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
                    child: IgnorePointer(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.55),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          "${_center.latitude.toStringAsFixed(5)}, "
                          "${_center.longitude.toStringAsFixed(5)}",
                          style: const TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),

                  /// OpenStreetMap attribution (required by the tile policy).
                  Positioned(
                    right: 6,
                    bottom: 4,
                    child: IgnorePointer(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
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
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

/// The OpenStreetMap raster tiles covering the viewport.
class _MapTiles extends StatelessWidget {
  const _MapTiles({
    required this.center,
    required this.zoom,
    required this.size,
    required this.worldSize,
    required this.lngToX,
    required this.latToY,
  });

  final LatLng center;
  final int zoom;
  final Size size;
  final double worldSize;
  final double Function(double lng) lngToX;
  final double Function(double lat) latToY;

  @override
  Widget build(BuildContext context) {
    final tileCount = 1 << zoom;
    final left = lngToX(center.longitude) - size.width / 2;
    final top = latToY(center.latitude) - size.height / 2;

    final firstX = (left / 256).floor();
    final lastX = ((left + size.width) / 256).ceil();
    final firstY = (top / 256).floor().clamp(0, tileCount - 1);
    final lastY = ((top + size.height) / 256).ceil().clamp(0, tileCount - 1);

    final tiles = <Widget>[];

    for (var x = firstX; x <= lastX; x++) {
      var wrappedX = x % tileCount;
      if (wrappedX < 0) wrappedX += tileCount;

      for (var y = firstY; y <= lastY; y++) {
        final url = "https://tile.openstreetmap.org/$zoom/$wrappedX/$y.png";

        tiles.add(
          Positioned(
            left: x * 256 - left,
            top: y * 256 - top,
            width: 256,
            height: 256,
            child: Image.network(
              url,
              fit: BoxFit.cover,
              gaplessPlayback: true,
              filterQuality: FilterQuality.low,
              loadingBuilder: (context, child, progress) => progress == null
                  ? child
                  : const ColoredBox(
                      color: Color(0xFF10123A),
                    ),
              errorBuilder: (context, error, stackTrace) => const ColoredBox(
                color: Color(0xFF161A2E),
                child: Icon(
                  FluentIcons.cloud_off_20_regular,
                  size: 18,
                  color: Color(0x33FFFFFF),
                ),
              ),
            ),
          ),
        );
      }
    }

    return Stack(children: tiles);
  }
}

/// Geofence radius drawn around the pin.
class _RadiusCircle extends StatelessWidget {
  const _RadiusCircle({
    required this.metersPerPixel,
    required this.radiusMeters,
    required this.size,
  });

  final double metersPerPixel;
  final int radiusMeters;
  final Size size;

  @override
  Widget build(BuildContext context) {
    final pixels = (radiusMeters / metersPerPixel).clamp(18.0, 240.0);

    return Center(
      child: Container(
        width: pixels * 2,
        height: pixels * 2,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: AppTheme.cyan.withValues(alpha: 0.16),
          border: Border.all(
            color: AppTheme.cyan.withValues(alpha: 0.8),
            width: 2,
          ),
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
