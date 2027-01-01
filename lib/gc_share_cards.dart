import 'dart:io';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'gc_backend.dart';
import 'gc_content_backend.dart';
import 'gc_profile.dart';
import 'gc_share_router.dart';
import 'gc_share_sheet.dart';
import 'gc_name_fonts.dart';
import 'gc_loading.dart';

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
                        child: isProfile && profile != null
                            ? GCProfileNameText(
                                profile: profile,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
                              )
                            : Text(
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

class _GCExternalLinkMetadata {
  final String? title;
  final String? description;
  final Uri? image;

  const _GCExternalLinkMetadata({
    this.title,
    this.description,
    this.image,
  });
}

class GCExternalLinkMessageCard extends StatefulWidget {
  final Uri uri;
  final String message;

  const GCExternalLinkMessageCard({
    super.key,
    required this.uri,
    required this.message,
  });

  @override
  State<GCExternalLinkMessageCard> createState() => _GCExternalLinkMessageCardState();
}

class _GCExternalLinkMessageCardState extends State<GCExternalLinkMessageCard> {
  static final Map<String, Future<_GCExternalLinkMetadata?>> _previewCache = {};
  late Future<_GCExternalLinkMetadata?> _preview;

  @override
  void initState() {
    super.initState();
    _preview = _getPreview(widget.uri);
  }

  @override
  void didUpdateWidget(covariant GCExternalLinkMessageCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.uri != widget.uri) {
      _preview = _getPreview(widget.uri);
    }
  }

  static Future<_GCExternalLinkMetadata?> _getPreview(Uri uri) {
    final key = uri.toString();
    final existing = _previewCache[key];
    if (existing != null) return existing;
    final next = _fetchPreview(uri);
    _previewCache[key] = next;
    if (_previewCache.length > 80) {
      _previewCache.remove(_previewCache.keys.first);
    }
    return next;
  }

  static Future<_GCExternalLinkMetadata?> _fetchPreview(Uri uri) async {
    if ((uri.scheme != 'https' && uri.scheme != 'http') ||
        uri.host.isEmpty ||
        uri.host == 'localhost' ||
        uri.host.endsWith('.local') ||
        uri.host == '127.0.0.1' ||
        uri.host == '0.0.0.0') {
      return null;
    }

    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 7)
      ..idleTimeout = const Duration(seconds: 7);
    try {
      final request = await client.getUrl(uri).timeout(const Duration(seconds: 7));
      request.headers.set(
        HttpHeaders.userAgentHeader,
        'Mozilla/5.0 (compatible; GCLinkPreview/1.0)',
      );
      request.headers.set(HttpHeaders.acceptHeader, 'text/html,application/xhtml+xml');
      final response = await request.close().timeout(const Duration(seconds: 7));
      if (response.statusCode < 200 ||
          response.statusCode >= 400 ||
          response.contentLength > 1536 * 1024) {
        return null;
      }

      final bytes = BytesBuilder(copy: false);
      var total = 0;
      await for (final chunk in response.timeout(const Duration(seconds: 7))) {
        total += chunk.length;
        if (total > 1536 * 1024) return null;
        bytes.add(chunk);
      }
      final html = utf8.decode(bytes.takeBytes(), allowMalformed: true);
      final title = _metaValue(html, const ['og:title', 'twitter:title']) ??
          _documentTitle(html);
      final description = _metaValue(
        html,
        const ['og:description', 'twitter:description', 'description'],
      );
      final rawImage = _metaValue(
        html,
        const ['og:image:secure_url', 'og:image', 'twitter:image'],
      );
      Uri? image;
      if (rawImage != null && rawImage.trim().isNotEmpty) {
        final candidate = uri.resolve(_decodeHtml(rawImage.trim()));
        if ((candidate.scheme == 'https' || candidate.scheme == 'http') &&
            candidate.host.isNotEmpty) {
          image = candidate;
        }
      }
      return _GCExternalLinkMetadata(
        title: title == null ? null : _decodeHtml(title.trim()),
        description: description == null ? null : _decodeHtml(description.trim()),
        image: image,
      );
    } catch (_) {
      return null;
    } finally {
      client.close(force: true);
    }
  }

  static String? _metaValue(String html, List<String> names) {
    final tags = RegExp(r'<meta\b[^>]*>', caseSensitive: false)
        .allMatches(html);
    for (final match in tags) {
      final tag = match.group(0)!;
      final keyMatch = RegExp(
        r'''(?:property|name)\s*=\s*["']([^"']+)["']''',
        caseSensitive: false,
      ).firstMatch(tag);
      final contentMatch = RegExp(
        r'''content\s*=\s*["']([^"']*)["']''',
        caseSensitive: false,
      ).firstMatch(tag);
      if (keyMatch == null || contentMatch == null) continue;
      final key = keyMatch.group(1)!.toLowerCase();
      if (names.contains(key)) return contentMatch.group(1);
    }
    return null;
  }

  static String? _documentTitle(String html) {
    final match = RegExp(
      r'<title\b[^>]*>(.*?)</title>',
      caseSensitive: false,
      dotAll: true,
    ).firstMatch(html);
    return match?.group(1);
  }

  static String _decodeHtml(String value) => value
      .replaceAll('&amp;', '&')
      .replaceAll('&quot;', '"')
      .replaceAll('&#39;', "'")
      .replaceAll('&apos;', "'")
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll('&#x2F;', '/')
      .replaceAll('&#47;', '/');

  Future<void> _open(BuildContext context) async {
    try {
      final opened = await launchUrl(widget.uri, mode: LaunchMode.externalApplication);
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
    final host = widget.uri.host.replaceFirst(RegExp(r'^www\.'), '');
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 285),
      child: Material(
        color: const Color(0xFF171722),
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => _open(context),
          child: FutureBuilder<_GCExternalLinkMetadata?>(
            future: _preview,
            builder: (context, snapshot) {
              final metadata = snapshot.data;
              final title = metadata?.title?.isNotEmpty == true
                  ? metadata!.title!
                  : host;
              final description = metadata?.description?.isNotEmpty == true
                  ? metadata!.description!
                  : (widget.message.trim().isNotEmpty
                      ? widget.message.trim()
                      : widget.uri.toString());

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (metadata?.image != null)
                    Image.network(
                      metadata!.image.toString(),
                      width: double.infinity,
                      height: 138,
                      fit: BoxFit.cover,
                      cacheWidth: 720,
                      filterQuality: FilterQuality.low,
                      errorBuilder: (_, _, _) => const SizedBox.shrink(),
                    )
                  else if (snapshot.connectionState == ConnectionState.waiting)
                    const GCLoadingBlock(height: 104, radius: 0),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(13, 11, 13, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.language_rounded,
                              color: Color(0xFFD8B4FE),
                              size: 15,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                host,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Color(0xFFD8B4FE),
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            const Icon(
                              Icons.open_in_new_rounded,
                              size: 13,
                              color: Colors.white38,
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            height: 1.25,
                          ),
                        ),
                        if (description.isNotEmpty) ...[
                          const SizedBox(height: 5),
                          Text(
                            description,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white60,
                              fontSize: 11,
                              height: 1.35,
                            ),
                          ),
                        ],
                        if (snapshot.hasError || (metadata == null && snapshot.connectionState == ConnectionState.done))
                          const Padding(
                            padding: EdgeInsets.only(top: 6),
                            child: Text(
                              'Tap to open link',
                              style: TextStyle(
                                color: Color(0xFFD8B4FE),
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
