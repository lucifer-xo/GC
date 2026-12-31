import 'package:flutter/material.dart';

import 'gc_backend.dart';
import 'gc_content_backend.dart';
import 'gc_content_pages.dart';
import 'gc_profile.dart';

class GCShareLinkRouter {
  GCShareLinkRouter._();

  static Uri? extract(String text) {
    final match = RegExp(r'gc://share/[^\s]+').firstMatch(text);
    if (match == null) return null;
    return Uri.tryParse(match.group(0)!.replaceAll(RegExp(r'[),.!?]+$'), ''));
  }

  static Future<void> open(
    BuildContext context,
    Uri uri, {
    required ValueChanged<GCProfile> onOpenProfile,
  }) async {
    if (uri.scheme != 'gc' || uri.host != 'share') return;
    final segments = uri.pathSegments;
    if (segments.length < 2) return;
    final type = segments[0];
    final idOrUsername = segments[1];
    try {
      if (type == 'profile') {
        final profile = await GCBackend.fetchPublicProfile(idOrUsername);
        if (!context.mounted) return;
        if (profile == null) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('This GC profile is unavailable.')),
          );
          return;
        }
        onOpenProfile(profile);
        return;
      }
      if (type == 'post' || type == 'reel') {
        final item = await GCContentBackend.fetchContentById(idOrUsername);
        if (!context.mounted) return;
        if (item == null || item.isReel != (type == 'reel')) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('This GC post or reel is unavailable.')),
          );
          return;
        }
        await Navigator.of(context).push<void>(
          MaterialPageRoute(
            builder: (_) => GCContentDetailPage(
              item: item,
              currentUserId: GCBackend.currentUser?.id ?? '',
            ),
          ),
        );
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not open this GC link: $error')),
        );
      }
    }
  }
}
