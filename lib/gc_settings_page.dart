import 'package:flutter/material.dart';
import 'package:file_selector/file_selector.dart';

import 'gc_backend.dart';
import 'gc_profile.dart';
import 'gc_social_backend.dart';
import 'gc_content_pages.dart';
import 'gc_content_notifications_backend.dart';
import 'gc_loading.dart';
import 'gc_name_fonts.dart';

class _GCSettingsRowsSkeleton extends StatelessWidget {
  final int rows;
  const _GCSettingsRowsSkeleton({this.rows = 2});

  @override
  Widget build(BuildContext context) => Column(
    children: List.generate(
      rows,
      (index) => const Padding(
        padding: EdgeInsets.symmetric(vertical: 9),
        child: Row(
          children: [
            CircleAvatar(radius: 22, backgroundColor: Color(0xFF242033)),
            SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  GCLoadingBlock(width: 138, height: 11, radius: 6),
                  SizedBox(height: 8),
                  GCLoadingBlock(width: 92, height: 9, radius: 5),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class GCSettingsPage extends StatefulWidget {
  final GCProfile profile;
  final ValueChanged<GCProfile> onProfileChanged;
  final Future<void> Function() onSignOut;
  final VoidCallback? onAccountInfo;

  const GCSettingsPage({
    super.key,
    required this.profile,
    required this.onProfileChanged,
    required this.onSignOut,
    this.onAccountInfo,
  });

  @override
  State<GCSettingsPage> createState() => _GCSettingsPageState();
}

class _GCSettingsPageState extends State<GCSettingsPage> {
  late bool isPrivate;
  bool savingVisibility = false;
  bool loadingBlocks = true;
  List<String> blockedIds = const [];
  bool loadingMuted = true;
  List<String> mutedIds = const [];
  bool loadingNotificationPreferences = true;
  bool savingNotificationPreferences = false;
  GCContentNotificationPreferences notificationPreferences =
      const GCContentNotificationPreferences();
  String? errorText;
  bool signingOut = false;
  bool deletingAccount = false;
  bool savingNameFont = false;
  late GCProfile _appearanceProfile;

  @override
  void initState() {
    super.initState();
    isPrivate = widget.profile.isPrivate;
    _appearanceProfile = widget.profile;
    _loadBlocked();
    _loadMuted();
    _loadNotificationPreferences();
  }

  Future<void> _selectNameFont(String font) async {
    if (savingNameFont) return;
    setState(() { savingNameFont = true; errorText = null; });
    try {
      final updated = await GCBackend.setProfileNameFont(
        userId: widget.profile.id,
        font: font,
      );
      if (!mounted) return;
      setState(() => _appearanceProfile = updated);
      widget.onProfileChanged(updated);
    } catch (error) {
      if (mounted) {
        setState(() => errorText = 'Could not update the name font: $error');
      }
    } finally {
      if (mounted) setState(() => savingNameFont = false);
    }
  }

  Future<void> _uploadNameFont() async {
    if (savingNameFont) return;
    try {
      final selected = await openFile(
        acceptedTypeGroups: const [
          XTypeGroup(
            label: 'Font files',
            extensions: ['ttf', 'otf'],
          ),
        ],
      );
      if (selected == null || !mounted) return;

      final name = selected.name;
      final dot = name.lastIndexOf('.');
      final extension = dot < 0 ? '' : name.substring(dot + 1).toLowerCase();
      if (extension != 'ttf' && extension != 'otf') {
        setState(() => errorText = 'Choose a .ttf or .otf font file.');
        return;
      }
      final bytes = await selected.readAsBytes();
      if (bytes.length > 2 * 1024 * 1024) {
        setState(() => errorText = 'Font files must be smaller than 2 MB.');
        return;
      }

      setState(() { savingNameFont = true; errorText = null; });
      final updated = await GCBackend.uploadProfileNameFont(
        userId: widget.profile.id,
        bytes: bytes,
        extension: extension,
      );
      if (!mounted) return;
      setState(() => _appearanceProfile = updated);
      widget.onProfileChanged(updated);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Your profile font has been updated.')),
      );
    } catch (error) {
      if (mounted) {
        setState(() => errorText = 'Could not upload this font: $error');
      }
    } finally {
      if (mounted) setState(() => savingNameFont = false);
    }
  }

  Future<void> _loadBlocked() async {
    try {
      final ids = await GCSocialBackend.fetchBlockedUserIds();
      if (!mounted) return;
      setState(() { blockedIds = ids; loadingBlocks = false; });
    } catch (e) {
      if (!mounted) return;
      setState(() { loadingBlocks = false; errorText = 'Could not load blocked accounts: $e'; });
    }
  }

  Future<void> _loadMuted() async {
    try {
      final ids = await GCSocialBackend.fetchMutedUserIds();
      if (!mounted) return;
      setState(() { mutedIds = ids; loadingMuted = false; });
    } catch (e) {
      if (!mounted) return;
      setState(() { loadingMuted = false; errorText = 'Could not load muted accounts: $e'; });
    }
  }

  Future<void> _unmute(String id) async {
    try {
      await GCSocialBackend.unmuteUser(id);
      if (!mounted) return;
      setState(() => mutedIds = mutedIds.where((item) => item != id).toList());
    } catch (e) {
      if (mounted) setState(() => errorText = 'Could not unmute account: $e');
    }
  }

  Future<void> _loadNotificationPreferences() async {
    try {
      final preferences = await GCContentNotificationsBackend.fetchPreferences();
      if (!mounted) return;
      setState(() {
        notificationPreferences = preferences;
        loadingNotificationPreferences = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        loadingNotificationPreferences = false;
        errorText = 'Could not load notification settings: $e';
      });
    }
  }

  Future<void> _updateNotificationPreferences({
    bool? likesEnabled,
    bool? commentsEnabled,
  }) async {
    if (savingNotificationPreferences) return;
    final previous = notificationPreferences;
    final next = GCContentNotificationPreferences(
      likesEnabled: likesEnabled ?? previous.likesEnabled,
      commentsEnabled: commentsEnabled ?? previous.commentsEnabled,
    );
    setState(() {
      notificationPreferences = next;
      savingNotificationPreferences = true;
      errorText = null;
    });
    try {
      await GCContentNotificationsBackend.savePreferences(next);
    } catch (e) {
      if (mounted) {
        setState(() {
          notificationPreferences = previous;
          errorText = 'Could not save notification preferences: $e';
        });
      }
    } finally {
      if (mounted) setState(() => savingNotificationPreferences = false);
    }
  }

  Future<void> _setVisibility(bool value) async {
    if (savingVisibility) return;
    setState(() { savingVisibility = true; errorText = null; });
    try {
      await GCBackend.setAccountVisibility(isPrivate: value);
      final updated = GCProfile(
        id: widget.profile.id,
        username: widget.profile.username,
        fullName: widget.profile.fullName,
        bio: widget.profile.bio,
        avatarUrl: widget.profile.avatarUrl,
        bannerUrl: widget.profile.bannerUrl,
        bannerStyle: widget.profile.bannerStyle,
        nameFont: widget.profile.nameFont,
        nameFontUrl: widget.profile.nameFontUrl,
        createdAt: widget.profile.createdAt,
        updatedAt: widget.profile.updatedAt,
        isPrivate: value,
      );
      if (!mounted) return;
      setState(() => isPrivate = value);
      widget.onProfileChanged(updated);
    } catch (e) {
      if (mounted) setState(() => errorText = 'Could not update account visibility: $e');
    } finally {
      if (mounted) setState(() => savingVisibility = false);
    }
  }

  Future<void> _unblock(String id) async {
    try {
      await GCSocialBackend.unblockUser(id);
      if (!mounted) return;
      setState(() => blockedIds = blockedIds.where((item) => item != id).toList());
    } catch (e) {
      if (mounted) setState(() => errorText = 'Could not unblock account: $e');
    }
  }

  Future<void> _confirmDeleteAccount() async {
    final controller = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: const Color(0xFF171625),
        title: const Text('Delete your GC account?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('This permanently removes your account and associated GC data. This action cannot be undone.'),
            const SizedBox(height: 16),
            const Text('Type DELETE to confirm.', style: TextStyle(color: Colors.white70)),
            const SizedBox(height: 8),
            TextField(
              controller: controller,
              autofocus: true,
              textCapitalization: TextCapitalization.characters,
              decoration: const InputDecoration(hintText: 'DELETE'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFFB83B55)),
            onPressed: () => Navigator.pop(dialogContext, controller.text.trim() == 'DELETE'),
            child: const Text('Permanently delete'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (confirmed != true || !mounted) return;
    setState(() { deletingAccount = true; errorText = null; });
    try {
      await GCBackend.deleteAccount();
      // The Supabase auth event returns the app to the signed-out screen.
    } catch (e) {
      if (mounted) setState(() => errorText = 'Account deletion failed. Your account has not been confirmed as deleted. $e');
    } finally {
      if (mounted) setState(() => deletingAccount = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF090912),
      appBar: AppBar(
        backgroundColor: const Color(0xFF090912),
        title: const Text('Settings'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 32),
        children: [
          const Text('PROFILE APPEARANCE', style: TextStyle(color: Color(0xFFD8B4FE), fontSize: 11, letterSpacing: 1.2, fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF171625),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.white.withValues(alpha: .06)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Display name font', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                const SizedBox(height: 4),
                const Text(
                  'Choose how your name appears across GC profiles.',
                  style: TextStyle(color: Colors.white54, fontSize: 11, height: 1.4),
                ),
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0E0D18),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: GCProfileNameText(
                    profile: _appearanceProfile,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final entry in GCNameFonts.labels.entries.where((entry) => entry.key != 'custom'))
                      ChoiceChip(
                        label: Text(entry.value),
                        selected: _appearanceProfile.nameFont == entry.key,
                        onSelected: savingNameFont ? null : (selected) {
                          if (selected) _selectNameFont(entry.key);
                        },
                        selectedColor: const Color(0xFF6C3EC6),
                        backgroundColor: const Color(0xFF242033),
                        labelStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
                        side: BorderSide(
                          color: _appearanceProfile.nameFont == entry.key
                              ? const Color(0xFFD8B4FE)
                              : Colors.white12,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: savingNameFont ? null : _uploadNameFont,
                    icon: savingNameFont
                        ? const SizedBox(width: 16, height: 16, child: GCLoadingBlock(width: 16, height: 16, radius: 8))
                        : const Icon(Icons.upload_file_rounded, size: 18),
                    label: Text(_appearanceProfile.nameFont == 'custom'
                        ? 'Replace custom font'
                        : 'Add your own font'),
                  ),
                ),
                if (_appearanceProfile.nameFont == 'custom') ...[
                  const SizedBox(height: 6),
                  const Text(
                    'Your custom font is shared with people who view your profile.',
                    style: TextStyle(color: Colors.white38, fontSize: 10, height: 1.4),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 26),
          const Text('PRIVACY', style: TextStyle(color: Color(0xFFD8B4FE), fontSize: 11, letterSpacing: 1.2, fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          Material(
            color: const Color(0xFF171625),
            borderRadius: BorderRadius.circular(16),
            clipBehavior: Clip.antiAlias,
            child: SwitchListTile(
              value: isPrivate,
              onChanged: savingVisibility ? null : _setVisibility,
              title: const Text('Private account', style: TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text(isPrivate
                  ? 'Your profile remains discoverable, but private content is reserved for accepted friends.'
                  : 'Your profile is public. Anyone signed in can view public content.'),
              activeThumbColor: const Color(0xFFD8B4FE),
              secondary: const Icon(Icons.lock_outline, color: Color(0xFFD8B4FE)),
            ),
          ),
          if (savingVisibility)
            const Padding(padding: EdgeInsets.only(top: 8), child: LinearProgressIndicator(minHeight: 2)),
          const SizedBox(height: 24),
          const Text('YOUR CONTENT', style: TextStyle(color: Color(0xFFD8B4FE), fontSize: 11, letterSpacing: 1.2, fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          Material(
            color: const Color(0xFF171625),
            borderRadius: BorderRadius.circular(16),
            clipBehavior: Clip.antiAlias,
            child: ListTile(
              leading: const Icon(Icons.bookmark_outline_rounded, color: Color(0xFFD8B4FE)),
              title: const Text('Saved posts & reels', style: TextStyle(fontWeight: FontWeight.w700)),
              subtitle: const Text('Private grid of posts and reels you have saved.'),
              trailing: const Icon(Icons.chevron_right_rounded, color: Colors.white54),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const GCSavedPostsPage()),
              ),
            ),
          ),
          const SizedBox(height: 28),
          const Text('NOTIFICATIONS', style: TextStyle(color: Color(0xFFD8B4FE), fontSize: 11, letterSpacing: 1.2, fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          Material(
            color: const Color(0xFF171625),
            borderRadius: BorderRadius.circular(16),
            clipBehavior: Clip.antiAlias,
            child: loadingNotificationPreferences
                ? const Padding(
                    padding: EdgeInsets.all(16),
                    child: _GCSettingsRowsSkeleton(rows: 2),
                  )
                : Column(children: [
                    SwitchListTile(
                      value: notificationPreferences.likesEnabled,
                      onChanged: savingNotificationPreferences ? null : (value) =>
                          _updateNotificationPreferences(likesEnabled: value),
                      title: const Text('Post and reel likes'),
                      subtitle: const Text('Get an in-app notification when someone likes your content.'),
                      activeThumbColor: const Color(0xFFD8B4FE),
                    ),
                    const Divider(height: 1, color: Colors.white10),
                    SwitchListTile(
                      value: notificationPreferences.commentsEnabled,
                      onChanged: savingNotificationPreferences ? null : (value) =>
                          _updateNotificationPreferences(commentsEnabled: value),
                      title: const Text('Post and reel comments'),
                      subtitle: const Text('Get an in-app notification when someone comments on your content.'),
                      activeThumbColor: const Color(0xFFD8B4FE),
                    ),
                  ]),
          ),
          if (savingNotificationPreferences)
            const Padding(padding: EdgeInsets.only(top: 8), child: LinearProgressIndicator(minHeight: 2)),
          const SizedBox(height: 28),
          const Text('MUTED ACCOUNTS', style: TextStyle(color: Color(0xFFD8B4FE), fontSize: 11, letterSpacing: 1.2, fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          if (loadingMuted)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: _GCSettingsRowsSkeleton(rows: 2),
            )
          else if (mutedIds.isEmpty)
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(color: const Color(0xFF171625), borderRadius: BorderRadius.circular(16)),
              child: const Text('You have not muted anyone.', style: TextStyle(color: Colors.white60)),
            )
          else
            Material(
              color: const Color(0xFF171625),
              borderRadius: BorderRadius.circular(16),
              clipBehavior: Clip.antiAlias,
              child: Column(children: [
                for (final id in mutedIds)
                  FutureBuilder<GCProfile?>(
                    future: GCBackend.fetchProfile(id),
                    builder: (context, snapshot) {
                      final person = snapshot.data;
                      return ListTile(
                        leading: CircleAvatar(
                          backgroundImage: person?.avatarUrl == null ? null : NetworkImage(person!.avatarUrl!),
                          child: person?.avatarUrl == null ? const Icon(Icons.person_outline) : null,
                        ),
                        title: person == null
                            ? const Text('GC account')
                            : GCProfileNameText(profile: person),
                        subtitle: Text(person?.handle ?? ''),
                        trailing: TextButton(onPressed: () => _unmute(id), child: const Text('Unmute')),
                      );
                    },
                  ),
              ]),
            ),
          const SizedBox(height: 28),
          const Text('BLOCKED ACCOUNTS', style: TextStyle(color: Color(0xFFD8B4FE), fontSize: 11, letterSpacing: 1.2, fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          if (loadingBlocks)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: _GCSettingsRowsSkeleton(rows: 2),
            )
          else if (blockedIds.isEmpty)
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(color: const Color(0xFF171625), borderRadius: BorderRadius.circular(16)),
              child: const Text('You have not blocked anyone.', style: TextStyle(color: Colors.white60)),
            )
          else
            Material(
              color: const Color(0xFF171625),
              borderRadius: BorderRadius.circular(16),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  for (final id in blockedIds)
                    FutureBuilder<GCProfile?>(
                      future: GCBackend.fetchProfile(id),
                      builder: (context, snapshot) {
                        final person = snapshot.data;
                        return ListTile(
                          leading: CircleAvatar(
                            backgroundImage: person?.avatarUrl == null ? null : NetworkImage(person!.avatarUrl!),
                            child: person?.avatarUrl == null ? const Icon(Icons.person_outline) : null,
                          ),
                          title: person == null
                              ? const Text('GC account')
                              : GCProfileNameText(profile: person),
                          subtitle: Text(person?.handle ?? ''),
                          trailing: TextButton(onPressed: () => _unblock(id), child: const Text('Unblock')),
                        );
                      },
                    ),
                ],
              ),
            ),
          const SizedBox(height: 28),
          const Text('ABOUT', style: TextStyle(color: Color(0xFFD8B4FE), fontSize: 11, letterSpacing: 1.2, fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          Material(
            color: const Color(0xFF171625),
            borderRadius: BorderRadius.circular(16),
            clipBehavior: Clip.antiAlias,
            child: ListTile(
              leading: const Icon(Icons.info_outline_rounded, color: Color(0xFFD8B4FE)),
              title: const Text('About GC', style: TextStyle(fontWeight: FontWeight.w700)),
              subtitle: const Text('App information, version and support.'),
              trailing: const Icon(Icons.chevron_right_rounded, color: Colors.white54),
              onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const GCAboutPage())),
            ),
          ),
          const SizedBox(height: 28),
          const Text('ACCOUNT INFORMATION', style: TextStyle(color: Color(0xFFD8B4FE), fontSize: 11, letterSpacing: 1.2, fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          Material(
            color: const Color(0xFF171625),
            borderRadius: BorderRadius.circular(16),
            clipBehavior: Clip.antiAlias,
            child: ListTile(
              leading: const Icon(Icons.manage_accounts_outlined, color: Color(0xFFD8B4FE)),
              title: const Text('Account info', style: TextStyle(fontWeight: FontWeight.w700)),
              subtitle: const Text('View your GC account details.'),
              trailing: const Icon(Icons.chevron_right_rounded, color: Colors.white54),
              onTap: widget.onAccountInfo ?? () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => GCSettingsAccountInfoPage(profile: widget.profile)),
              ),
            ),
          ),
          const SizedBox(height: 28),
          const Text('ACCOUNT', style: TextStyle(color: Color(0xFFD8B4FE), fontSize: 11, letterSpacing: 1.2, fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          Material(
            color: const Color(0xFF171625),
            borderRadius: BorderRadius.circular(16),
            clipBehavior: Clip.antiAlias,
            child: Column(children: [
              ListTile(
                leading: const Icon(Icons.logout_rounded, color: Color(0xFFD8B4FE)),
                title: const Text('Log out', style: TextStyle(fontWeight: FontWeight.w700)),
                subtitle: const Text('Sign out of GC on this device.'),
                trailing: signingOut ? const SizedBox(width: 20, height: 20, child: GCLoadingMark(size: 20)) : const Icon(Icons.chevron_right_rounded, color: Colors.white54),
                onTap: signingOut || deletingAccount ? null : () async {
                  setState(() { signingOut = true; errorText = null; });
                  try { await widget.onSignOut(); }
                  catch (e) { if (mounted) setState(() => errorText = 'Could not log out: $e'); }
                  finally { if (mounted) setState(() => signingOut = false); }
                },
              ),
              const Divider(height: 1, color: Colors.white10),
              ListTile(
                leading: const Icon(Icons.delete_forever_outlined, color: Color(0xFFFF8A9A)),
                title: const Text('Delete account', style: TextStyle(color: Color(0xFFFF8A9A), fontWeight: FontWeight.w700)),
                subtitle: const Text('Permanently delete your GC account and data.'),
                trailing: const Icon(Icons.chevron_right_rounded, color: Colors.white54),
                onTap: deletingAccount || signingOut ? null : _confirmDeleteAccount,
              ),
            ]),
          ),
          if (errorText != null) ...[
            const SizedBox(height: 16),
            Text(errorText!, style: const TextStyle(color: Colors.redAccent)),
          ],
        ],
      ),
    );
  }
}


class GCSettingsAccountInfoPage extends StatelessWidget {
  final GCProfile profile;
  const GCSettingsAccountInfoPage({super.key, required this.profile});

  @override
  Widget build(BuildContext context) {
    final createdAt = profile.createdAt;
    final joined = createdAt == null
        ? 'Unavailable'
        : '${createdAt.day}/${createdAt.month}/${createdAt.year}';
    return Scaffold(
      backgroundColor: const Color(0xFF090912),
      appBar: AppBar(backgroundColor: const Color(0xFF090912), title: const Text('Account info')),
      body: ListView(padding: const EdgeInsets.all(20), children: [
        _accountRow('GC ID', profile.handle),
        _accountRow('Display name', profile.fullName),
        _accountRow('Account visibility', profile.isPrivate ? 'Private' : 'Public'),
        _accountRow('Joined GC', joined),
      ]),
    );
  }

  Widget _accountRow(String label, String value) => Container(
    margin: const EdgeInsets.only(bottom: 10),
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(color: const Color(0xFF171625), borderRadius: BorderRadius.circular(14)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: const TextStyle(color: Colors.white54, fontSize: 11)),
      const SizedBox(height: 6),
      Text(value, style: const TextStyle(fontWeight: FontWeight.w700)),
    ]),
  );
}

class GCSavedPostsPage extends StatelessWidget {
  const GCSavedPostsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final userId = GCBackend.currentUser?.id;
    return Scaffold(
      backgroundColor: const Color(0xFF090912),
      appBar: AppBar(
        backgroundColor: const Color(0xFF090912),
        title: const Text('Saved posts & reels'),
      ),
      body: userId == null
          ? const Center(child: Text('Sign in to view saved posts.'))
          : GCContentFeed(
              contentType: 'post',
              currentUserId: userId,
              savedOnly: true,
            ),
    );
  }
}


class GCAboutPage extends StatelessWidget {
  const GCAboutPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFF090912),
    appBar: AppBar(backgroundColor: const Color(0xFF090912), title: const Text('About GC')),
    body: ListView(padding: const EdgeInsets.all(22), children: const [
      Center(child: Text('GC', style: TextStyle(color: Color(0xFFD8B4FE), fontSize: 48, fontWeight: FontWeight.w900, fontStyle: FontStyle.italic))),
      SizedBox(height: 18),
      Text('Your space, your conversations', textAlign: TextAlign.center,
        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
      SizedBox(height: 10),
      Text('GC brings conversations and shared content together in one place.',
        textAlign: TextAlign.center, style: TextStyle(color: Colors.white60, height: 1.5)),
      SizedBox(height: 26),
      ListTile(leading: Icon(Icons.info_outline, color: Color(0xFFD8B4FE)), title: Text('Version'), subtitle: Text('1.0.0')),
      ListTile(leading: Icon(Icons.support_agent_outlined, color: Color(0xFFD8B4FE)), title: Text('Support'), subtitle: Text('Use the Asternel support page to report issues.')),
    ]),
  );
}
