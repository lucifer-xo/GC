/// Device-level preferences for playback and offline media behaviour.
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

@immutable
class GCAppPreferences {
  final bool autoplayReels;
  final bool saveReelsForOffline;

  const GCAppPreferences({
    this.autoplayReels = true,
    this.saveReelsForOffline = true,
  });

  factory GCAppPreferences.fromJson(Map<String, dynamic> json) {
    return GCAppPreferences(
      autoplayReels: json['autoplay_reels'] is bool
          ? json['autoplay_reels'] as bool
          : true,
      saveReelsForOffline: json['save_reels_for_offline'] is bool
          ? json['save_reels_for_offline'] as bool
          : true,
    );
  }

  Map<String, Object> toJson() => {
        'autoplay_reels': autoplayReels,
        'save_reels_for_offline': saveReelsForOffline,
      };

  GCAppPreferences copyWith({
    bool? autoplayReels,
    bool? saveReelsForOffline,
  }) {
    return GCAppPreferences(
      autoplayReels: autoplayReels ?? this.autoplayReels,
      saveReelsForOffline: saveReelsForOffline ?? this.saveReelsForOffline,
    );
  }
}

/// Preferences are stored on this device. These controls don't change account
/// privacy or server-side content visibility.
class GCAppPreferencesStore {
  GCAppPreferencesStore._();

  static final ValueNotifier<GCAppPreferences> value =
      ValueNotifier<GCAppPreferences>(const GCAppPreferences());

  static Future<void>? _loading;

  static Future<void> load() => _loading ??= _readFromDisk();

  static Future<void> _readFromDisk() async {
    try {
      final directory = await getApplicationSupportDirectory();
      final file = File(
        '${directory.path}${Platform.pathSeparator}gc_app_preferences.json',
      );
      if (!await file.exists()) return;
      final decoded = jsonDecode(await file.readAsString());
      if (decoded is Map) {
        value.value = GCAppPreferences.fromJson(
          Map<String, dynamic>.from(decoded),
        );
      }
    } catch (_) {
      // Defaults keep playback functional if local settings cannot be read.
    }
  }

  static Future<void> update({
    bool? autoplayReels,
    bool? saveReelsForOffline,
  }) async {
    await load();
    final previous = value.value;
    final next = previous.copyWith(
      autoplayReels: autoplayReels,
      saveReelsForOffline: saveReelsForOffline,
    );
    if (next.autoplayReels == previous.autoplayReels &&
        next.saveReelsForOffline == previous.saveReelsForOffline) {
      return;
    }

    value.value = next;
    try {
      final directory = await getApplicationSupportDirectory();
      await directory.create(recursive: true);
      final file = File(
        '${directory.path}${Platform.pathSeparator}gc_app_preferences.json',
      );
      final temporary = File('${file.path}.tmp');
      await temporary.writeAsString(jsonEncode(next.toJson()), flush: true);
      if (await file.exists()) await file.delete();
      await temporary.rename(file.path);
    } catch (_) {
      value.value = previous;
      rethrow;
    }
  }
}
