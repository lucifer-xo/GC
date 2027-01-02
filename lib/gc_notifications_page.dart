import 'dart:async';

import 'package:flutter/material.dart';

import 'gc_backend.dart';
import 'gc_content_notifications_backend.dart';
import 'gc_loading.dart';

class _GCNotificationSkeleton extends StatelessWidget {
  const _GCNotificationSkeleton();

  @override
  Widget build(BuildContext context) => ListView.builder(
    padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
    itemCount: 7,
    itemBuilder: (_, _) => Container(
      height: 76,
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF171625),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(children: [
        const CircleAvatar(radius: 22, backgroundColor: Color(0xFF302342)),
        const SizedBox(width: 12),
        Expanded(child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(height: 10, width: 190, decoration: BoxDecoration(
              color: Colors.white10, borderRadius: BorderRadius.circular(8),
            )),
            const SizedBox(height: 9),
            Container(height: 8, width: 110, decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: .06),
              borderRadius: BorderRadius.circular(8),
            )),
          ],
        )),
      ]),
    ),
  );
}

class GCNotificationsPage extends StatefulWidget {
  const GCNotificationsPage({super.key});

  @override
  State<GCNotificationsPage> createState() => _GCNotificationsPageState();
}

class _GCNotificationsPageState extends State<GCNotificationsPage> {
  List<GCInboxNotification> _notifications = const [];
  bool _loading = true;
  bool _markingAll = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    if (mounted) setState(() { _loading = true; _error = null; });
    try {
      final rows = await GCContentNotificationsBackend.fetchInbox();
      if (mounted) setState(() => _notifications = rows);
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _markAllRead() async {
    if (_markingAll || _notifications.every((item) => item.isRead)) return;
    setState(() => _markingAll = true);
    try {
      await GCContentNotificationsBackend.markAllRead();
      await _load();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not update notifications: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _markingAll = false);
    }
  }

  Future<void> _openNotification(GCInboxNotification item) async {
    if (item.isRead) return;
    try {
      await GCContentNotificationsBackend.markRead(
        item.id,
        general: item.isGeneral,
      );
      if (mounted) {
        setState(() {
          _notifications = _notifications.map((notification) {
            if (notification.id != item.id ||
                notification.isGeneral != item.isGeneral) {
              return notification;
            }
            return GCInboxNotification(
              id: notification.id,
              eventType: notification.eventType,
              createdAt: notification.createdAt,
              readAt: DateTime.now(),
              username: notification.username,
              fullName: notification.fullName,
              avatarUrl: notification.avatarUrl,
              preview: notification.preview,
              referenceId: notification.referenceId,
              isReel: notification.isReel,
              isGeneral: notification.isGeneral,
            );
          }).toList(growable: false);
        });
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not update notification: $error')),
        );
      }
    }
  }

  String _headline(GCInboxNotification item) {
    final actor = item.username.isEmpty ? item.fullName : '@${item.username}';
    switch (item.eventType) {
      case 'like':
        return '$actor liked your ${item.isReel ? 'reel' : 'post'}';
      case 'comment':
        return '$actor commented on your ${item.isReel ? 'reel' : 'post'}';
      case 'friend_request':
        return '$actor sent you a friend request';
      case 'friend_accepted':
        return '$actor accepted your friend request';
      case 'message':
        return '$actor sent you a message';
      case 'story_reply':
        return '$actor replied to your story';
      case 'mention':
        return '$actor mentioned you';
      default:
        return '$actor interacted with you';
    }
  }

  IconData _eventIcon(String type) => switch (type) {
    'like' => Icons.favorite_rounded,
    'comment' => Icons.mode_comment_rounded,
    'friend_request' || 'friend_accepted' => Icons.person_add_alt_1_rounded,
    'message' => Icons.chat_bubble_rounded,
    'story_reply' => Icons.auto_awesome_rounded,
    'mention' => Icons.alternate_email_rounded,
    _ => Icons.notifications_rounded,
  };

  Color _eventColor(String type) => switch (type) {
    'like' => const Color(0xFFFF7298),
    'friend_request' || 'friend_accepted' => const Color(0xFF9B8CFF),
    _ => const Color(0xFFD8B4FE),
  };

  @override
  Widget build(BuildContext context) {
    final signedIn = GCBackend.currentUser != null;
    return Scaffold(
      backgroundColor: const Color(0xFF090912),
      appBar: AppBar(
        backgroundColor: const Color(0xFF160D22),
        title: const Text('Notifications', style: TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          IconButton(
            tooltip: 'Mark all as read',
            onPressed: !signedIn ||
                    _notifications.every((item) => item.isRead) ||
                    _markingAll
                ? null
                : _markAllRead,
            icon: _markingAll
                ? const SizedBox(width: 19, height: 19, child: GCLoadingMark(size: 22))
                : const Icon(Icons.done_all_rounded),
          ),
        ],
      ),
      body: !signedIn
          ? const Center(child: Text(
              'Sign in to view your notifications.',
              style: TextStyle(color: Colors.white60),
            ))
          : _loading
              ? const _GCNotificationSkeleton()
              : _error != null
                  ? Center(child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        const Icon(Icons.cloud_off_rounded, size: 38, color: Colors.white54),
                        const SizedBox(height: 12),
                        const Text('Could not load notifications', style: TextStyle(fontWeight: FontWeight.w800)),
                        const SizedBox(height: 6),
                        Text(_error!, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white54)),
                        const SizedBox(height: 14),
                        OutlinedButton(onPressed: _load, child: const Text('Try again')),
                      ]),
                    ))
                  : _notifications.isEmpty
                      ? const Center(child: Padding(
                          padding: EdgeInsets.all(28),
                          child: Column(mainAxisSize: MainAxisSize.min, children: [
                            Icon(Icons.notifications_none_rounded, size: 54, color: Color(0xFFD8B4FE)),
                            SizedBox(height: 14),
                            Text('You’re all caught up', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                            SizedBox(height: 6),
                            Text(
                              'Likes, comments, friend activity and messages will show up here.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: Colors.white54),
                            ),
                          ]),
                        ))
                      : RefreshIndicator.noSpinner(
                          onRefresh: _load,
                          child: ListView.separated(
                            padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
                            itemCount: _notifications.length,
                            separatorBuilder: (_, _) => const SizedBox(height: 8),
                            itemBuilder: (context, index) {
                              final item = _notifications[index];
                              final icon = _eventIcon(item.eventType);
                              return Material(
                                color: item.isRead
                                    ? const Color(0xFF151421)
                                    : const Color(0xFF211A35),
                                borderRadius: BorderRadius.circular(16),
                                child: ListTile(
                                  onTap: () => _openNotification(item),
                                  leading: CircleAvatar(
                                    backgroundColor: const Color(0xFF302342),
                                    backgroundImage: item.avatarUrl == null
                                        ? null
                                        : NetworkImage(item.avatarUrl!),
                                    child: item.avatarUrl == null
                                        ? const Icon(Icons.person_outline)
                                        : null,
                                  ),
                                  title: Text(
                                    _headline(item),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13,
                                    ),
                                  ),
                                  subtitle: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      if ((item.preview ?? '').isNotEmpty)
                                        Text(
                                          item.preview!,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      const SizedBox(height: 3),
                                      Text(
                                        _timeLabel(item.createdAt),
                                        style: const TextStyle(color: Colors.white54, fontSize: 11),
                                      ),
                                    ],
                                  ),
                                  trailing: Icon(icon, color: _eventColor(item.eventType)),
                                ),
                              );
                            },
                          ),
                        ),
    );
  }

  String _timeLabel(DateTime time) {
    final difference = DateTime.now().difference(time.toLocal());
    if (difference.inMinutes < 1) return 'Just now';
    if (difference.inMinutes < 60) return '${difference.inMinutes}m ago';
    if (difference.inHours < 24) return '${difference.inHours}h ago';
    if (difference.inDays < 7) return '${difference.inDays}d ago';
    final local = time.toLocal();
    return '${local.day}/${local.month}/${local.year}';
  }
}
