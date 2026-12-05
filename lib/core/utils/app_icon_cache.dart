/*
 *
 *  * Copyright (c) 2024 Mindful (https://github.com/akaMrNagar/Mindful)
 *  * Author : Pawan Nagar (https://github.com/akaMrNagar)
 *  *
 *  * This source code is licensed under the GPL-2.0 license license found in the
 *  * LICENSE file in the root directory of this source tree.
 *
 */

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:mindful/models/app_info.dart';

/// Caches one decode-ready [ImageProvider] per installed app.
///
/// [Image.memory] builds a fresh [MemoryImage] on every rebuild. A
/// [MemoryImage]'s cache key is the identity of its byte buffer, so a refreshed
/// [AppInfo] (or a decoded image that was evicted from Flutter's image cache)
/// forces the icon to be decoded again. Reusing the provider per package keeps
/// the key stable and lets the decoded bitmap stay in the image cache while the
/// user scrolls through long app lists.
class AppIconCache {
  AppIconCache._();

  /// Launcher icons are displayed at most ~32 logical pixels wide. Decoding
  /// them at 128 px covers 4x displays while keeping each decoded bitmap small
  /// (128 * 128 * 4 bytes = 64 KB), so hundreds of icons fit in the cache.
  static const int _decodeSize = 128;

  static final Map<String, _CachedIcon> _cache = {};

  /// Returns the cached provider for [appInfo], creating it when the app is
  /// seen for the first time or when its icon bytes have changed.
  static ImageProvider providerFor(AppInfo appInfo) {
    final cached = _cache[appInfo.packageName];

    // Same byte buffer: the provider (and its decoded bitmap) can be reused.
    if (cached != null && identical(cached.bytes, appInfo.icon)) {
      return cached.provider;
    }

    final provider = ResizeImage.resizeIfNeeded(
      _decodeSize,
      _decodeSize,
      MemoryImage(appInfo.icon),
    );
    _cache[appInfo.packageName] = _CachedIcon(appInfo.icon, provider);
    return provider;
  }

  /// Drops all cached providers. Called after the installed apps are refreshed
  /// so providers for uninstalled apps are not kept around forever.
  static void clear() => _cache.clear();
}

@immutable
class _CachedIcon {
  const _CachedIcon(this.bytes, this.provider);

  final Uint8List bytes;
  final ImageProvider provider;
}
