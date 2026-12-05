/*
 *
 *  * Copyright (c) 2024 Mindful (https://github.com/akaMrNagar/Mindful)
 *  * Author : Pawan Nagar (https://github.com/akaMrNagar)
 *  *
 *  * This source code is licensed under the GPL-2.0 license license found in the
 *  * LICENSE file in the root directory of this source tree.
 *
 */

import 'dart:convert';
import 'dart:developer';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindful/core/services/method_channel_service.dart';
import 'package:mindful/models/location_zone.dart';

/// The current location-lock state: saved places + location permissions.
class LocationLockState {
  const LocationLockState({
    this.zones = const [],
    this.permissions = const LocationPermissionStatus(),
    this.isLoading = true,
  });

  final List<LocationZone> zones;
  final LocationPermissionStatus permissions;
  final bool isLoading;

  List<LocationZone> get activeZones =>
      zones.where((e) => e.isActive).toList(growable: false);

  LocationLockState copyWith({
    List<LocationZone>? zones,
    LocationPermissionStatus? permissions,
    bool? isLoading,
  }) =>
      LocationLockState(
        zones: zones ?? this.zones,
        permissions: permissions ?? this.permissions,
        isLoading: isLoading ?? this.isLoading,
      );
}

/// Manages the saved places and keeps the native geofences in sync.
final locationLockProvider =
    StateNotifierProvider<LocationLockNotifier, LocationLockState>(
  (ref) => LocationLockNotifier(),
);

class LocationLockNotifier extends StateNotifier<LocationLockState> {
  LocationLockNotifier() : super(const LocationLockState()) {
    refresh();
  }

  /// Loads the saved places and the permission status from the native side.
  Future<void> refresh() async {
    try {
      final results = await Future.wait([
        MethodChannelService.instance.getLocationZones(),
        MethodChannelService.instance.getLocationPermissionStatus(),
      ]);

      final rawZones = jsonDecode(results[0] as String);
      final zones = rawZones is List
          ? rawZones
              .whereType<Map>()
              .map(LocationZone.fromMap)
              .toList(growable: false)
          : <LocationZone>[];

      state = state.copyWith(
        zones: zones,
        permissions: results[1] as LocationPermissionStatus,
        isLoading: false,
      );
    } catch (e) {
      log("LocationLockNotifier.refresh failed: $e");
      state = state.copyWith(isLoading: false);
    }
  }

  /// Re-checks permissions, e.g. when the app comes back to the foreground.
  Future<void> refreshPermissions() async {
    try {
      final previous = state.permissions;
      final permissions =
          await MethodChannelService.instance.getLocationPermissionStatus();
      state = state.copyWith(permissions: permissions);

      // First time the location is fully usable: register the saved geofences.
      if (permissions.isReady && !previous.isReady && state.zones.isNotEmpty) {
        await _persist();
      }
    } catch (e) {
      log("LocationLockNotifier.refreshPermissions failed: $e");
    }
  }

  /// Triggers the next missing location permission dialog.
  Future<void> requestPermission() async {
    await MethodChannelService.instance.requestLocationPermission();
    await Future.delayed(const Duration(milliseconds: 350));
    await refreshPermissions();
  }

  Future<void> openAppSettings() =>
      MethodChannelService.instance.openAppLocationSettings();

  /// Returns the current coordinates or `null` when unavailable.
  Future<LocationCoordinate?> currentLocation() =>
      MethodChannelService.instance.getCurrentLocation();

  /// Creates or updates a saved place.
  Future<void> upsert(LocationZone zone) async {
    final next = [...state.zones];
    final index = next.indexWhere((e) => e.id == zone.id);
    if (index >= 0) {
      next[index] = zone;
    } else {
      next.add(zone);
    }

    state = state.copyWith(zones: next);
    await _persist();
  }

  Future<void> remove(String id) async {
    state = state.copyWith(
      zones: state.zones.where((e) => e.id != id).toList(growable: false),
    );
    await _persist();
  }

  Future<void> toggle(String id, bool enabled) async {
    state = state.copyWith(
      zones: state.zones
          .map((e) => e.id == id ? e.copyWith(enabled: enabled) : e)
          .toList(growable: false),
    );
    await _persist();
  }

  Future<void> _persist() async {
    try {
      await MethodChannelService.instance.updateLocationZones(state.zones);
    } catch (e) {
      log("LocationLockNotifier._persist failed: $e");
    }
  }
}
