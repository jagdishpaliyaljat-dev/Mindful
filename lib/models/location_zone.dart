/// A saved place used by the location based lock system.
///
/// While the device is inside [radiusMeters] around ([latitude], [longitude])
/// every app in [apps] is paused by the native tracker (or, when [lockOnEnter]
/// is `false`, while the device is outside the place).
class LocationZone {
  const LocationZone({
    required this.id,
    required this.name,
    required this.latitude,
    required this.longitude,
    required this.radiusMeters,
    required this.apps,
    this.enabled = true,
    this.lockOnEnter = true,
  });

  final String id;
  final String name;
  final double latitude;
  final double longitude;
  final int radiusMeters;
  final List<String> apps;
  final bool enabled;
  final bool lockOnEnter;

  bool get isActive => enabled && apps.isNotEmpty;

  String get modeLabel =>
      lockOnEnter ? "Lock while you're here" : "Lock when you leave";

  factory LocationZone.fromMap(Map<dynamic, dynamic> map) {
    final rawApps = map["apps"];

    return LocationZone(
      id: map["id"]?.toString() ?? "",
      name: map["name"]?.toString() ?? "Saved place",
      latitude: (map["latitude"] as num?)?.toDouble() ?? 0,
      longitude: (map["longitude"] as num?)?.toDouble() ?? 0,
      radiusMeters: (map["radiusMeters"] as num?)?.round() ?? 300,
      apps: rawApps is List
          ? rawApps.map((e) => e.toString()).toList(growable: false)
          : const [],
      enabled: map["enabled"] as bool? ?? true,
      lockOnEnter: map["lockOnEnter"] as bool? ?? true,
    );
  }

  Map<String, dynamic> toMap() => {
        "id": id,
        "name": name,
        "latitude": latitude,
        "longitude": longitude,
        "radiusMeters": radiusMeters.toDouble(),
        "apps": apps,
        "enabled": enabled,
        "lockOnEnter": lockOnEnter,
      };

  LocationZone copyWith({
    String? id,
    String? name,
    double? latitude,
    double? longitude,
    int? radiusMeters,
    List<String>? apps,
    bool? enabled,
    bool? lockOnEnter,
  }) =>
      LocationZone(
        id: id ?? this.id,
        name: name ?? this.name,
        latitude: latitude ?? this.latitude,
        longitude: longitude ?? this.longitude,
        radiusMeters: radiusMeters ?? this.radiusMeters,
        apps: apps ?? this.apps,
        enabled: enabled ?? this.enabled,
        lockOnEnter: lockOnEnter ?? this.lockOnEnter,
      );
}

/// Result of a "where am I?" request from the zone editor.
class LocationCoordinate {
  const LocationCoordinate(this.latitude, this.longitude);

  final double latitude;
  final double longitude;

  factory LocationCoordinate.fromMap(Map<dynamic, dynamic> map) =>
      LocationCoordinate(
        (map["latitude"] as num).toDouble(),
        (map["longitude"] as num).toDouble(),
      );
}

/// Location permission state reported by the native side.
class LocationPermissionStatus {
  const LocationPermissionStatus({
    this.fine = false,
    this.background = false,
  });

  final bool fine;
  final bool background;

  bool get isReady => fine && background;
}
