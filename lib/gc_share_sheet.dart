import 'dart:async';
import 'dart:io';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import 'gc_backend.dart';
import 'gc_profile.dart';
import 'gc_push_notifications.dart';
import 'gc_social_backend.dart';
import 'gc_social_models.dart';
import 'gc_loading.dart';

class GCShareCardData {
  final String kind;
  final String id;
  final String title;
  final String subtitle;
  final String link;
  final String? previewImageUrl;
  final String? previewImageFilePath;

  const GCShareCardData({
    required this.kind,
    required this.id,
    required this.title,
    required this.subtitle,
    required this.link,
    this.previewImageUrl,
    this.previewImageFilePath,
  });

  String encodeBody(String fallbackText) {
    final payload = base64Url.encode(utf8.encode(jsonEncode({
      'kind': kind,
      'id': id,
      'title': title,
      'subtitle': subtitle,
      'link': link,
    }))).replaceAll('=', '');
    return '[[GC_SHARE_CARD_V1:$payload]]\n$fallbackText';
  }

  static ({GCShareCardData card, String text})? decodeBody(String? body) {
    if (body == null) return null;
    final match = RegExp(r'^\[\[GC_SHARE_CARD_V1:([A-Za-z0-9_-]+)\]\]\n?').firstMatch(body);
    if (match == null) return null;
    try {
      final raw = base64Url.decode(base64Url.normalize(match.group(1)!));
      final map = jsonDecode(utf8.decode(raw)) as Map<String, dynamic>;
      final kind = map['kind'] as String;
      if (!{'profile', 'post', 'reel'}.contains(kind)) return null;
      return (
        card: GCShareCardData(
          kind: kind,
          id: map['id'] as String,
          title: map['title'] as String? ?? 'Shared on GC',
          subtitle: map['subtitle'] as String? ?? '',
          link: map['link'] as String,
        ),
        text: body.substring(match.end).trim(),
      );
    } catch (_) {
      return null;
    }
  }
}

class GCShareLinks {
  GCShareLinks._();

  static Uri profile(String username) => Uri(
    scheme: 'gc',
    host: 'share',
    pathSegments: ['profile', username],
  );

  static Uri post(String id) => Uri(
    scheme: 'gc',
    host: 'share',
    pathSegments: ['post', id],
  );

  static Uri reel(String id) => Uri(
    scheme: 'gc',
    host: 'share',
    pathSegments: ['reel', id],
  );
}

Widget _sharePreviewFallback(String? kind) => Container(
  color: const Color(0xFF0D0C16),
  alignment: Alignment.center,
  child: Icon(
    switch (kind) {
      'profile' => Icons.person_rounded,
      'post' => Icons.grid_on_rounded,
      'reel' => Icons.play_circle_fill_rounded,
      _ => Icons.link_rounded,
    },
    color: const Color(0xFFD8B4FE),
    size: 25,
  ),
);

Future<void> shareGCText({
  required String title,
  required String text,
}) async {
  await SharePlus.instance.share(ShareParams(text: text, title: title));
}

Future<void> showGCShareSheet(
  BuildContext context, {
  required String title,
  required String text,
  required String link,
  GCShareCardData? shareCard,
}) async {
  final action = await showModalBottomSheet<String>(
    context: context,
    useSafeArea: true,
    isScrollControlled: false,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: .68),
    builder: (sheetContext) {
      final typeLabel = switch (shareCard?.kind) {
        'profile' => 'GC PROFILE',
        'post' => 'GC POST',
        'reel' => 'GC REEL',
        _ => 'LINK',
      };
      final subtitle = shareCard?.subtitle.trim() ?? '';
      return Container(
        decoration: const BoxDecoration(
          color: Color(0xFF11111D),
          borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
          border: Border(top: BorderSide(color: Color(0x33D8B4FE))),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.white30,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: const Color(0xFF8B5CF6).withValues(alpha: .18),
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: const Icon(
                        Icons.ios_share_rounded,
                        color: Color(0xFFD8B4FE),
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(title, style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -.3,
                          )),
                          const SizedBox(height: 2),
                          const Text(
                            'Share this with anyone',
                            style: TextStyle(color: Colors.white54, fontSize: 11),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Close',
                      onPressed: () => Navigator.pop(sheetContext),
                      icon: const Icon(Icons.close_rounded, color: Colors.white54),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFF28203F), Color(0xFF171625)],
                    ),
                    borderRadius: BorderRadius.circular(19),
                    border: Border.all(color: Colors.white.withValues(alpha: .08)),
                  ),
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(13),
                        child: SizedBox(
                          width: 68,
                          height: 68,
                          child: shareCard?.previewImageFilePath != null
                              ? Image.file(
                                  File(shareCard!.previewImageFilePath!),
                                  fit: BoxFit.cover,
                                  cacheWidth: 204,
                                  filterQuality: FilterQuality.low,
                                  errorBuilder: (_, _, _) => _sharePreviewFallback(shareCard?.kind),
                                )
                              : shareCard?.previewImageUrl != null
                                  ? Image.network(
                                      shareCard!.previewImageUrl!,
                                      fit: BoxFit.cover,
                                      cacheWidth: 204,
                                      filterQuality: FilterQuality.low,
                                      errorBuilder: (_, _, _) => _sharePreviewFallback(shareCard?.kind),
                                    )
                                  : _sharePreviewFallback(shareCard?.kind),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              typeLabel,
                              style: const TextStyle(
                                color: Color(0xFFD8B4FE),
                                fontSize: 9,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 1.2,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              shareCard?.title ?? title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                fontSize: 14,
                              ),
                            ),
                            if (subtitle.isNotEmpty) ...[
                              const SizedBox(height: 3),
                              Text(
                                subtitle,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white60,
                                  fontSize: 11,
                                  height: 1.3,
                                ),
                              ),
                            ],
                            const SizedBox(height: 5),
                            Text(
                              link,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white38,
                                fontSize: 9,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: FilledButton.icon(
                    onPressed: () => Navigator.pop(sheetContext, 'external'),
                    icon: const Icon(Icons.share_rounded, size: 19),
                    label: const Text(
                      'Share anywhere',
                      style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF8B5CF6),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => Navigator.pop(sheetContext, 'forward'),
                        icon: const Icon(Icons.send_rounded, size: 16),
                        label: const Text('Send in GC'),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(46),
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: Colors.white24),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(15),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => Navigator.pop(sheetContext, 'copy'),
                        icon: const Icon(Icons.link_rounded, size: 16),
                        label: const Text('Copy link'),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(46),
                          foregroundColor: const Color(0xFFD8B4FE),
                          side: const BorderSide(color: Color(0x66D8B4FE)),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(15),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    },
  );

  if (!context.mounted || action == null) return;
  try {
    if (action == 'external') {
      await SharePlus.instance.share(ShareParams(text: text, title: title));
    } else if (action == 'forward') {
      await showGCForwardPicker(context, shareText: text, shareCard: shareCard);
    } else if (action == 'copy') {
      await Clipboard.setData(ClipboardData(text: link));
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('GC link copied.')),
        );
      }
    }
  } catch (error) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not share this item: $error')),
      );
    }
  }
}

Future<void> showGCForwardPicker(
  BuildContext context, {
  String? shareText,
  GCMessage? message,
  GCShareCardData? shareCard,
}) async {
  if (shareText == null && message == null) return;
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: const Color(0xFF11111D),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _GCForwardPicker(
      shareText: shareText,
      message: message,
      shareCard: shareCard,
    ),
  );
}

class _GCForwardPicker extends StatefulWidget {
  final String? shareText;
  final GCMessage? message;
  final GCShareCardData? shareCard;
  const _GCForwardPicker({this.shareText, this.message, this.shareCard});

  @override
  State<_GCForwardPicker> createState() => _GCForwardPickerState();
}

class _GCForwardPickerState extends State<_GCForwardPicker> {
  late final Future<List<GCConversation>> _conversations;
  String? _sendingTo;

  @override
  void initState() {
    super.initState();
    _conversations = GCSocialBackend.fetchConversations();
  }

  Future<void> _forward(GCConversation conversation) async {
    if (_sendingTo != null) return;
    setState(() => _sendingTo = conversation.id);
    try {
      final sent = widget.message != null
          ? await GCSocialBackend.forwardMessage(
              messageId: widget.message!.id,
              targetConversationId: conversation.id,
            )
          : await GCSocialBackend.sendTextMessage(
              conversationId: conversation.id,
              text: widget.shareCard?.encodeBody('') ?? widget.shareText!,
            );
      unawaited(GCPushNotifications.notifyNewMessage(sent.id));
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Forwarded in GC.')),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => _sendingTo = null);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not forward this item: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUserId = GCBackend.currentUser?.id;
    return SafeArea(
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * .68,
        child: Column(
          children: [
            const SizedBox(height: 13),
            Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.white30,
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(18, 17, 18, 12),
              child: Row(children: [
                Icon(Icons.forward_rounded, color: Color(0xFFD8B4FE)),
                SizedBox(width: 10),
                Text('Forward to', style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                )),
              ]),
            ),
            const Divider(height: 1, color: Colors.white12),
            Expanded(
              child: currentUserId == null
                  ? const Center(child: Text('Sign in to forward messages.'))
                  : FutureBuilder<List<GCConversation>>(
                      future: _conversations,
                      builder: (context, snapshot) {
                        if (snapshot.hasError) {
                          return const Center(child: Text(
                            'Could not load conversations.',
                            style: TextStyle(color: Colors.white54),
                          ));
                        }
                        if (!snapshot.hasData) {
                          return const Center(child: Text(
                            'Loading conversations…',
                            style: TextStyle(color: Colors.white54),
                          ));
                        }
                        final conversations = snapshot.data!;
                        if (conversations.isEmpty) {
                          return const Center(
                            child: Padding(
                              padding: EdgeInsets.all(24),
                              child: Text(
                                'No conversations yet. Start a chat first, then you can forward items here.',
                                textAlign: TextAlign.center,
                                style: TextStyle(color: Colors.white54, height: 1.5),
                              ),
                            ),
                          );
                        }
                        return ListView.separated(
                          itemCount: conversations.length,
                          separatorBuilder: (_, _) => const Divider(height: 1, color: Colors.white10),
                          itemBuilder: (context, index) {
                            final conversation = conversations[index];
                            final otherId = conversation.otherUserId(currentUserId);
                            return FutureBuilder<GCProfile?>(
                              future: GCBackend.fetchProfile(otherId),
                              builder: (context, profileSnapshot) {
                                final profile = profileSnapshot.data;
                                final sending = _sendingTo == conversation.id;
                                return ListTile(
                                  leading: CircleAvatar(
                                    backgroundColor: const Color(0xFF29223B),
                                    backgroundImage: profile?.avatarUrl == null
                                        ? null
                                        : NetworkImage(profile!.avatarUrl!),
                                    child: profile?.avatarUrl == null
                                        ? const Icon(Icons.person_outline, color: Color(0xFFD8B4FE))
                                        : null,
                                  ),
                                  title: Text(profile?.fullName ?? 'GC account'),
                                  subtitle: Text(profile?.handle ?? ' '),
                                  trailing: sending
                                      ? const SizedBox(
                                          width: 20,
                                          height: 20,
                                          child: GCLoadingMark(size: 20),
                                        )
                                      : const Icon(Icons.arrow_forward_ios_rounded, size: 15, color: Colors.white38),
                                  onTap: profile == null || _sendingTo != null
                                      ? null
                                      : () => _forward(conversation),
                                );
                              },
                            );
                          },
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
