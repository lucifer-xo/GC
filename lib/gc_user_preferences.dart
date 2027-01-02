/// Account-level privacy preferences and lightweight online-presence updates.
library;

import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

@immutable
class GCUserPreferences {
  final bool friendRequestsEnabled;
  final bool messagesEnabled;
  final String storyRepliesFrom;
  final bool readReceiptsEnabled;
  final bool showOnlineStatus;
  final String contentVisibility;

  const GCUserPreferences({
    this.friendRequestsEnabled = true,
    this.messagesEnabled = true,
    this.storyRepliesFrom = 'friends',
    this.readReceiptsEnabled = true,
    this.showOnlineStatus = true,
    this.contentVisibility = 'everyone',
  });

  factory GCUserPreferences.fromMap(Map<String, dynamic> row) =>
      GCUserPreferences(
        friendRequestsEnabled: row['friend_requests_enabled'] as bool? ?? true,
        messagesEnabled: row['messages_enabled'] as bool? ?? true,
        storyRepliesFrom: row['story_replies_from'] as String? ?? 'friends',
        readReceiptsEnabled: row['read_receipts_enabled'] as bool? ?? true,
        showOnlineStatus: row['show_online_status'] as bool? ?? true,
        contentVisibility: row['content_visibility'] as String? ?? 'everyone',
      );

  Map<String, Object> toMap(String userId) => {
        'user_id': userId,
        'friend_requests_enabled': friendRequestsEnabled,
        'messages_enabled': messagesEnabled,
        'story_replies_from': storyRepliesFrom,
        'read_receipts_enabled': readReceiptsEnabled,
        'show_online_status': showOnlineStatus,
        'content_visibility': contentVisibility,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      };

  GCUserPreferences copyWith({
    bool? friendRequestsEnabled,
    bool? messagesEnabled,
    String? storyRepliesFrom,
    bool? readReceiptsEnabled,
    bool? showOnlineStatus,
    String? contentVisibility,
  }) =>
      GCUserPreferences(
        friendRequestsEnabled: friendRequestsEnabled ?? this.friendRequestsEnabled,
        messagesEnabled: messagesEnabled ?? this.messagesEnabled,
        storyRepliesFrom: storyRepliesFrom ?? this.storyRepliesFrom,
        readReceiptsEnabled: readReceiptsEnabled ?? this.readReceiptsEnabled,
        showOnlineStatus: showOnlineStatus ?? this.showOnlineStatus,
        contentVisibility: contentVisibility ?? this.contentVisibility,
      );
}

class GCUserPreferencesBackend {
  GCUserPreferencesBackend._();

  static SupabaseClient get _client => Supabase.instance.client;
  static final _presence = _GCPresenceService();

  static String? get _userId => _client.auth.currentUser?.id;

  static Future<GCUserPreferences> fetch() async {
    final userId = _userId;
    if (userId == null) throw const AuthException('Please sign in to change privacy settings.');
    final row = await _client
        .from('gc_user_preferences')
        .select(
          'friend_requests_enabled,messages_enabled,story_replies_from,'
          'read_receipts_enabled,show_online_status,content_visibility',
        )
        .eq('user_id', userId)
        .maybeSingle();
    if (row != null) {
      return GCUserPreferences.fromMap(Map<String, dynamic>.from(row));
    }
    final inserted = await _client
        .from('gc_user_preferences')
        .insert({'user_id': userId})
        .select(
          'friend_requests_enabled,messages_enabled,story_replies_from,'
          'read_receipts_enabled,show_online_status,content_visibility',
        )
        .single();
    return GCUserPreferences.fromMap(Map<String, dynamic>.from(inserted));
  }

  static Future<void> save(GCUserPreferences preferences) async {
    final userId = _userId;
    if (userId == null) throw const AuthException('Please sign in to change privacy settings.');
    const validStoryValues = {'everyone', 'friends', 'nobody'};
    const validContentValues = {'everyone', 'friends'};
    if (!validStoryValues.contains(preferences.storyRepliesFrom) ||
        !validContentValues.contains(preferences.contentVisibility)) {
      throw ArgumentError('Choose a valid privacy option.');
    }
    await _client
        .from('gc_user_preferences')
        .upsert(preferences.toMap(userId), onConflict: 'user_id');
  }

  static Future<DateTime?> friendLastSeen(String targetUserId) async {
    final value = await _client.rpc(
      'gc_get_friend_presence',
      params: {'target_user': targetUserId},
    );
    if (value is! String) return null;
    return DateTime.tryParse(value)?.toLocal();
  }

  /// Starts a small heartbeat while GC is visible. When hidden, the timer is
  /// paused so last-seen doesn't keep advancing in the background.
  static void startPresence() => _presence.start();

  /// Stops presence updates and releases the lifecycle/auth observers.
  static void stopPresence() => _presence.stop();
}

class _GCPresenceService with WidgetsBindingObserver {
  Timer? _timer;
  StreamSubscription<AuthState>? _authSubscription;
  bool _started = false;

  void stop() {
    if (!_started) return;
    _timer?.cancel();
    _timer = null;
    WidgetsBinding.instance.removeObserver(this);
    final subscription = _authSubscription;
    _authSubscription = null;
    if (subscription != null) unawaited(subscription.cancel());
    _started = false;
  }

  void start() {
    if (_started) return;
    _started = true;
    WidgetsBinding.instance.addObserver(this);
    _authSubscription = Supabase.instance.client.auth.onAuthStateChange.listen(
      (event) {
        if (event.session == null) {
          _timer?.cancel();
          _timer = null;
        } else if (WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed) {
          _beginHeartbeat();
        }
      },
      onError: (Object error) {},
    );
    if (WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed) {
      _beginHeartbeat();
    }
  }

  void _beginHeartbeat() {
    _timer?.cancel();
    unawaited(_sendHeartbeat());
    _timer = Timer.periodic(const Duration(minutes: 1), (_) {
      unawaited(_sendHeartbeat());
    });
  }

  Future<void> _sendHeartbeat() async {
    if (Supabase.instance.client.auth.currentUser == null) return;
    try {
      await Supabase.instance.client.rpc('gc_update_my_presence');
    } catch (_) {
      // Presence is best-effort and must never interrupt messaging or navigation.
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _beginHeartbeat();
    } else {
      _timer?.cancel();
      _timer = null;
    }
  }
}
