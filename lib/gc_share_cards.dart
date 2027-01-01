import 'dart:io';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'gc_backend.dart';
import 'gc_content_backend.dart';
import 'gc_profile.dart';
import 'gc_share_router.dart';
import 'gc_share_sheet.dart';

class GCSharedItemMessageCard extends StatefulWidget {
  final GCShareCardData card;
  final ValueChanged<GCProfile> onOpenProfile;

  const GCSharedItemMessageCard({
    super.key,
    required this.card,
    required this.onOpenProfile,
  });

  @override
  State<GCSharedItemMessageCard> createState() => _GCSharedItemMessageCardState();
}

class _GCSharedItemMessageCardState extends State<GCSharedItemMessageCard> {
  GCContentItem? _content;
  GCProfile? _profile;
  String? _imageUrl;
  File? _reelThumbnail;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant GCSharedItemMessageCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.card.kind != widget.card.kind || oldWidget.card.id != widget.card.id) {
      _content = null;
      _profile = null;
      _imageUrl = null;
      _reelThumbnail = null;
      _loading = true;
      _load();
    }
  }

  Future<void> _load() async {
    try {
      if (widget.card.kind == 'profile') {
        final profile = await GCBackend.fetchPublicProfile(widget.card.id);
        if (mounted) setState(() => _profile = profile);
      } else {
        final item = await GCContentBackend.fetchContentById(widget.card.id);
        String? imageUrl;
        File? reelThumbnail;
        if (item?.mediaPath != null && item!.mediaPath!.isNotEmpty) {
          if (item.isReel) {
            reelThumbnail = await GCContentBackend.cachedReelThumbnailFile(item.mediaPath!);
          } else {
            imageUrl = await GCContentBackend.createMediaUrl(item.mediaPath!, reel: false);
          }
        }
        if (mounted) {
          setState(() {
            _content = item;
            _imageUrl = imageUrl;
            _reelThumbnail = reelThumbnail;
          });
        }
      }
    } catch (_) {
      // The card remains usable as a link if the preview cannot be loaded.
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _open() async {
    await GCShareLinkRouter.open(
      context,
      Uri.parse(widget.card.link),
      onOpenProfile: widget.onOpenProfile,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isProfile = widget.card.kind == 'profile';
    final item = _content;
    final profile = _profile;
    final heading = isProfile
        ? (profile?.fullName ?? widget.card.title)
        : '@${item?.username ?? widget.card.title}';
    final subtitle = isProfile
        ? (profile?.handle ?? widget.card.subtitle)
        : (item?.caption ?? widget.card.subtitle);

    return Material(
      color: const Color(0xFF171722),
      borderRadius: BorderRadius.circular(15),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: _open,
        child: SizedBox(
          width: 250,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (isProfile)
                Container(
                  height: 112,
                  width: double.infinity,
                  color: const Color(0xFF29243A),
                  alignment: Alignment.center,
                  child: CircleAvatar(
                    radius: 34,
                    backgroundColor: const Color(0xFF45345F),
                    backgroundImage: profile?.avatarUrl == null
                        ? null
                        : NetworkImage(profile!.avatarUrl!),
                    child: profile?.avatarUrl == null
                        ? const Icon(Icons.person_rounded, size: 34, color: Colors.white70)
                        : null,
                  ),
                )
              else if (_reelThumbnail != null)
                Image.file(_reelThumbnail!, height: 132, width: double.infinity, fit: BoxFit.cover)
              else if (_imageUrl != null)
                Image.network(
                  _imageUrl!,
                  height: 132,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => _mediaFallback(item?.isReel == true),
                )
              else
                _mediaFallback(item?.isReel == true),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Icon(
                        isProfile ? Icons.person_outline_rounded : (widget.card.kind == 'reel' ? Icons.play_circle_outline_rounded : Icons.grid_on_rounded),
                        size: 16,
                        color: const Color(0xFFD8B4FE),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          heading,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
                        ),
                      ),
                      const Icon(Icons.open_in_new_rounded, size: 14, color: Colors.white54),
                    ]),
                    if (subtitle.trim().isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Colors.white60, fontSize: 12, height: 1.3),
                      ),
                    ],
                    if (_loading)
                      const Padding(
                        padding: EdgeInsets.only(top: 5),
                        child: Text('Loading preview…', style: TextStyle(color: Colors.white38, fontSize: 10)),
                      ),
                    if (!_loading && !isProfile && item == null)
                      const Padding(
                        padding: EdgeInsets.only(top: 5),
                        child: Text('Open in GC', style: TextStyle(color: Color(0xFFD8B4FE), fontSize: 11)),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _mediaFallback(bool reel) => Container(
    height: 112,
    width: double.infinity,
    color: const Color(0xFF29243A),
    alignment: Alignment.center,
    child: Icon(reel ? Icons.play_circle_fill_rounded : Icons.image_outlined,
      size: 42, color: const Color(0xFFD8B4FE)),
  );
}

class GCExternalLinkMessageCard extends StatelessWidget {
  final Uri uri;
  final String message;

  const GCExternalLinkMessageCard({
    super.key,
    required this.uri,
    required this.message,
  });

  Future<void> _open(BuildContext context) async {
    try {
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!opened && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No app could open this link.')),
        );
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open this link.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final host = uri.host.replaceFirst(RegExp(r'^www\.'), '');
    return Material(
      color: const Color(0xFF171722),
      borderRadius: BorderRadius.circular(13),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _open(context),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.language_rounded, color: Color(0xFFD8B4FE), size: 25),
              const SizedBox(width: 10),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(host, maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 3),
                    Text(message.trim().isEmpty ? uri.toString() : message,
                      maxLines: 2, overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white60, fontSize: 11)),
                    const SizedBox(height: 5),
                    const Text('Tap to open link', style: TextStyle(color: Color(0xFFD8B4FE), fontSize: 10)),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(Icons.open_in_new_rounded, size: 15, color: Colors.white54),
            ],
          ),
        ),
      ),
    );
  }
}
