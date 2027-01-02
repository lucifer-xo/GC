/// Read and update GC's in-app notifications and per-account preferences.
library;

import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

class GCInboxNotification {
  final String id;
  final String eventType;
  final DateTime createdAt;
  final DateTime? readAt;
  final String username;
  final String fullName;
  final String? avatarUrl;
  final String? preview;
  final String? referenceId;
  final bool isReel;
  final bool isGeneral;

  const GCInboxNotification({
    required this.id,
    required this.eventType,
    required this.createdAt,
    required this.readAt,
    required this.username,
    required this.fullName,
    required this.avatarUrl,
    required this.preview,
    required this.referenceId,
    required this.isReel,
    required this.isGeneral,
  });

  bool get isRead => readAt != null;

  factory GCInboxNotification.fromContent(Map<String, dynamic> row) {
    final actor = Map<String, dynamic>.from(row['profiles'] as Map);
    final post = Map<String, dynamic>.from(row['gc_content_posts'] as Map);
    return GCInboxNotification(
      id: row['id'] as String,
      eventType: row['event_type'] as String,
      createdAt: DateTime.parse(row['created_at'] as String),
      readAt: row['read_at'] == null ? null : DateTime.parse(row['read_at'] as String),
      username: actor['username'] as String? ?? '',
      fullName: actor['full_name'] as String? ?? 'GC user',
      avatarUrl: actor['avatar_url'] as String?,
      preview: row['comment_preview'] as String?,
      referenceId: row['post_id'] as String?,
      isReel: post['content_type'] == 'reel',
      isGeneral: false,
    );
  }

  factory GCInboxNotification.fromGeneral(Map<String, dynamic> row) {
    final actorValue = row['profiles'];
    final actor = actorValue is Map
        ? Map<String, dynamic>.from(actorValue)
        : <String, dynamic>{};
    return GCInboxNotification(
      id: row['id'] as String,
      eventType: row['event_type'] as String,
      createdAt: DateTime.parse(row['created_at'] as String),
      readAt: row['read_at'] == null ? null : DateTime.parse(row['read_at'] as String),
      username: actor['username'] as String? ?? '',
      fullName: actor['full_name'] as String? ?? 'GC user',
      avatarUrl: actor['avatar_url'] as String?,
      preview: row['preview'] as String?,
      referenceId: row['reference_id'] as String?,
      isReel: false,
      isGeneral: true,
    );
  }
}

class GCContentNotificationPreferences {
  final bool likesEnabled;
  final bool commentsEnabled;
  final bool friendRequestsEnabled;
  final bool friendAcceptsEnabled;
  final bool messagesEnabled;
  final bool storyRepliesEnabled;
  final bool mentionsEnabled;

  const GCContentNotificationPreferences({
    this.likesEnabled = true,
    this.commentsEnabled = true,
    this.friendRequestsEnabled = true,
    this.friendAcceptsEnabled = true,
    this.messagesEnabled = true,
    this.storyRepliesEnabled = true,
    this.mentionsEnabled = true,
  });

  factory GCContentNotificationPreferences.fromMap(Map<String, dynamic> row) =>
      GCContentNotificationPreferences(
        likesEnabled: row['content_likes_enabled'] as bool? ?? true,
        commentsEnabled: row['content_comments_enabled'] as bool? ?? true,
        friendRequestsEnabled: row['friend_requests_enabled'] as bool? ?? true,
        friendAcceptsEnabled: row['friend_accepts_enabled'] as bool? ?? true,
        messagesEnabled: row['messages_enabled'] as bool? ?? true,
        storyRepliesEnabled: row['story_replies_enabled'] as bool? ?? true,
        mentionsEnabled: row['mentions_enabled'] as bool? ?? true,
      );

  Map<String, Object> toMap(String userId) => {
        'user_id': userId,
        'content_likes_enabled': likesEnabled,
        'content_comments_enabled': commentsEnabled,
        'friend_requests_enabled': friendRequestsEnabled,
        'friend_accepts_enabled': friendAcceptsEnabled,
        'messages_enabled': messagesEnabled,
        'story_replies_enabled': storyRepliesEnabled,
        'mentions_enabled': mentionsEnabled,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      };

  GCContentNotificationPreferences copyWith({
    bool? likesEnabled,
    bool? commentsEnabled,
    bool? friendRequestsEnabled,
    bool? friendAcceptsEnabled,
    bool? messagesEnabled,
    bool? storyRepliesEnabled,
    bool? mentionsEnabled,
  }) =>
      GCContentNotificationPreferences(
        likesEnabled: likesEnabled ?? this.likesEnabled,
        commentsEnabled: commentsEnabled ?? this.commentsEnabled,
        friendRequestsEnabled: friendRequestsEnabled ?? this.friendRequestsEnabled,
        friendAcceptsEnabled: friendAcceptsEnabled ?? this.friendAcceptsEnabled,
        messagesEnabled: messagesEnabled ?? this.messagesEnabled,
        storyRepliesEnabled: storyRepliesEnabled ?? this.storyRepliesEnabled,
        mentionsEnabled: mentionsEnabled ?? this.mentionsEnabled,
      );
}

class GCContentNotificationsBackend {
  GCContentNotificationsBackend._();

  static SupabaseClient get _client => Supabase.instance.client;
  static String? get _userId => _client.auth.currentUser?.id;

  static const _contentSelect =
      'id,post_id,event_type,comment_preview,created_at,read_at,'
      'profiles!gc_content_notifications_actor_id_fkey(username,full_name,avatar_url),'
      'gc_content_posts!gc_content_notifications_post_id_fkey(content_type)';

  static const _generalSelect =
      'id,event_type,reference_id,preview,created_at,read_at,'
      'profiles!gc_notifications_actor_id_fkey(username,full_name,avatar_url)';

  static Future<GCContentNotificationPreferences> fetchPreferences() async {
    final userId = _userId;
    if (userId == null) return const GCContentNotificationPreferences();
    final row = await _client
        .from('gc_notification_preferences')
        .select(
          'content_likes_enabled,content_comments_enabled,friend_requests_enabled,'
          'friend_accepts_enabled,messages_enabled,story_replies_enabled,mentions_enabled',
        )
        .eq('user_id', userId)
        .maybeSingle();
    return row == null
        ? const GCContentNotificationPreferences()
        : GCContentNotificationPreferences.fromMap(Map<String, dynamic>.from(row));
  }

  static Future<void> savePreferences(GCContentNotificationPreferences preferences) async {
    final userId = _userId;
    if (userId == null) throw const AuthException('Please sign in to change notification settings.');
    await _client
        .from('gc_notification_preferences')
        .upsert(preferences.toMap(userId), onConflict: 'user_id');
  }

  static Future<List<GCInboxNotification>> fetchInbox({int limit = 80}) async {
    if (_userId == null) return const [];
    final contentRows = await _client
        .from('gc_content_notifications')
        .select(_contentSelect)
        .order('created_at', ascending: false)
        .limit(limit);
    final generalRows = await _client
        .from('gc_notifications')
        .select(_generalSelect)
        .order('created_at', ascending: false)
        .limit(limit);

    final entries = <GCInboxNotification>[
      ...contentRows.map((row) =>
          GCInboxNotification.fromContent(Map<String, dynamic>.from(row))),
      ...generalRows.map((row) =>
          GCInboxNotification.fromGeneral(Map<String, dynamic>.from(row))),
    ]..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    return entries.take(limit).toList(growable: false);
  }

  /// Backwards-compatible content-only read used by older screens.
  static Future<List<GCInboxNotification>> fetchLatest({int limit = 50}) async {
    if (_userId == null) return const [];
    final rows = await _client
        .from('gc_content_notifications')
        .select(_contentSelect)
        .order('created_at', ascending: false)
        .limit(limit);
    return rows
        .map((row) => GCInboxNotification.fromContent(Map<String, dynamic>.from(row)))
        .toList(growable: false);
  }

  /// Merges both notification tables into a single realtime stream for badges.
  static Stream<List<Map<String, dynamic>>> watchForCurrentUser() {
    if (_userId == null) return const Stream.empty();

    late final StreamController<List<Map<String, dynamic>>> controller;
    StreamSubscription<List<Map<String, dynamic>>>? contentSubscription;
    StreamSubscription<List<Map<String, dynamic>>>? generalSubscription;
    List<Map<String, dynamic>> contentRows = [];
    List<Map<String, dynamic>> generalRows = [];

    controller = StreamController<List<Map<String, dynamic>>>(
      onListen: () {
        contentSubscription = _client
            .from('gc_content_notifications')
            .stream(primaryKey: ['id'])
            .eq('recipient_id', _userId!)
            .listen((rows) {
              contentRows = rows.map((row) => Map<String, dynamic>.from(row)).toList();
              controller.add([...contentRows, ...generalRows]);
            }, onError: controller.addError);

        generalSubscription = _client
            .from('gc_notifications')
            .stream(primaryKey: ['id'])
            .eq('recipient_id', _userId!)
            .listen((rows) {
              generalRows = rows.map((row) => Map<String, dynamic>.from(row)).toList();
              controller.add([...contentRows, ...generalRows]);
            }, onError: controller.addError);
      },
      onCancel: () async {
        await contentSubscription?.cancel();
        await generalSubscription?.cancel();
      },
    );
    return controller.stream;
  }

  static Future<void> markRead(String notificationId, {required bool general}) async {
    final userId = _userId;
    if (userId == null) return;
    await _client
        .from(general ? 'gc_notifications' : 'gc_content_notifications')
        .update({'read_at': DateTime.now().toUtc().toIso8601String()})
        .eq('id', notificationId)
        .eq('recipient_id', userId)
        .isFilter('read_at', null);
  }

  static Future<void> markAllRead() async {
    final userId = _userId;
    if (userId == null) return;
    final stamp = DateTime.now().toUtc().toIso8601String();
    await Future.wait([
      _client
          .from('gc_content_notifications')
          .update({'read_at': stamp})
          .eq('recipient_id', userId)
          .isFilter('read_at', null),
      _client
          .from('gc_notifications')
          .update({'read_at': stamp})
          .eq('recipient_id', userId)
          .isFilter('read_at', null),
    ]);
  }
}
