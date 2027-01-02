import 'package:flutter/material.dart';

import 'gc_backend.dart';
import 'gc_profile.dart';
import 'gc_social_backend.dart';
import 'gc_content_pages.dart';
import 'gc_content_notifications_backend.dart';
import 'gc_loading.dart';
import 'gc_name_fonts.dart';
import 'gc_account_security_pages.dart';
import 'gc_app_preferences.dart';

const _settingsBackground = Color(0xFF090912);
const _settingsSurface = Color(0xFF171625);
const _settingsAccent = Color(0xFFD8B4FE);

class _GCSettingsRowsSkeleton extends StatelessWidget {
  final int rows;
  const _GCSettingsRowsSkeleton({this.rows = 4});

  @override
  Widget build(BuildContext context) => Column(
    children: List.generate(
      rows,
      (index) => const Padding(
        padding: EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            CircleAvatar(radius: 23, backgroundColor: Color(0xFF242033)),
            SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  GCLoadingBlock(width: 138, height: 11, radius: 6),
                  SizedBox(height: 8),
                  GCLoadingBlock(width: 94, height: 9, radius: 5),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _GCSettingsCategoryTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final Color iconColor;

  const _GCSettingsCategoryTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.iconColor = _settingsAccent,
  });

  @override
  Widget build(BuildContext context) => Material(
    color: _settingsSurface,
    borderRadius: BorderRadius.circular(17),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: .12),
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(icon, color: iconColor, size: 20),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                  const SizedBox(height: 3),
                  Text(subtitle, style: const TextStyle(color: Colors.white54, fontSize: 11, height: 1.3)),
                ],
              ),
            ),
            const SizedBox(width: 6),
            const Icon(Icons.chevron_right_rounded, color: Colors.white38),
          ],
        ),
      ),
    ),
  );
}

Widget _settingsSection(String title) => Padding(
  padding: const EdgeInsets.only(left: 3, top: 23, bottom: 10),
  child: Text(
    title.toUpperCase(),
    style: const TextStyle(
      color: _settingsAccent,
      fontSize: 10,
      letterSpacing: 1.2,
      fontWeight: FontWeight.w900,
    ),
  ),
);

class GCSettingsPage extends StatelessWidget {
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

  void _push(BuildContext context, Widget page) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: _settingsBackground,
    appBar: AppBar(
      backgroundColor: _settingsBackground,
      title: const Text('Settings', style: TextStyle(fontWeight: FontWeight.w900)),
    ),
    body: ListView(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 34),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF302147), Color(0xFF171625)],
            ),
            borderRadius: BorderRadius.circular(21),
            border: Border.all(color: _settingsAccent.withValues(alpha: .13)),
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 27,
                backgroundColor: const Color(0xFF29223B),
                backgroundImage: profile.avatarUrl == null ? null : NetworkImage(profile.avatarUrl!),
                child: profile.avatarUrl == null
                    ? Text(profile.initials, style: const TextStyle(color: _settingsAccent, fontWeight: FontWeight.w800))
                    : null,
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    GCProfileNameText(
                      profile: profile,
                      style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
                    ),
                    const SizedBox(height: 3),
                    Text(profile.handle, style: const TextStyle(color: _settingsAccent, fontSize: 11)),
                  ],
                ),
              ),
              const Icon(Icons.tune_rounded, color: _settingsAccent),
            ],
          ),
        ),
        _settingsSection('Your account'),
        _GCSettingsCategoryTile(
          icon: Icons.manage_accounts_outlined,
          title: 'Account',
          subtitle: 'Account information, sign out and deletion',
          onTap: () => _push(context, GCAccountSettingsPage(
            profile: profile,
            onSignOut: onSignOut,
            onAccountInfo: onAccountInfo,
          )),
        ),
        const SizedBox(height: 9),
        _GCSettingsCategoryTile(
          icon: Icons.lock_outline_rounded,
          title: 'Privacy and safety',
          subtitle: 'Account visibility, blocked and muted accounts',
          onTap: () => _push(context, GCPrivacySettingsPage(
            profile: profile,
            onProfileChanged: onProfileChanged,
          )),
        ),
        _settingsSection('How you use GC'),
        _GCSettingsCategoryTile(
          icon: Icons.notifications_none_rounded,
          title: 'Notifications',
          subtitle: 'Choose which activity can notify you',
          onTap: () => _push(context, const GCNotificationSettingsPage()),
        ),
        const SizedBox(height: 9),
        _GCSettingsCategoryTile(
          icon: Icons.bookmark_border_rounded,
          title: 'Saved',
          subtitle: 'Your private collection of saved posts and reels',
          onTap: () => _push(context, const GCSavedPostsPage()),
        ),
        _GCSettingsCategoryTile(
          icon: Icons.tune_rounded,
          title: 'App preferences',
          subtitle: 'Reel autoplay and offline media storage',
          onTap: () => _push(context, const GCAppPreferencesPage()),
        ),
        _settingsSection('Connections'),
        _GCSettingsCategoryTile(
          icon: Icons.volume_off_outlined,
          title: 'Muted accounts',
          subtitle: 'Manage accounts you have muted',
          onTap: () => _push(context, const GCMutedAccountsPage()),
        ),
        const SizedBox(height: 9),
        _GCSettingsCategoryTile(
          icon: Icons.block_rounded,
          title: 'Blocked accounts',
          subtitle: 'Manage accounts you have blocked',
          iconColor: const Color(0xFFFFA0AD),
          onTap: () => _push(context, const GCBlockedAccountsPage()),
        ),
        _settingsSection('More'),
        _GCSettingsCategoryTile(
          icon: Icons.info_outline_rounded,
          title: 'About GC',
          subtitle: 'Version information and support',
          onTap: () => _push(context, const GCAboutPage()),
        ),
        const SizedBox(height: 17),
        const Center(
          child: Text(
            'GC  ·  Your space, your conversations',
            style: TextStyle(color: Colors.white30, fontSize: 10, letterSpacing: .3),
          ),
        ),
      ],
    ),
  );
}

class GCAccountSettingsPage extends StatefulWidget {
  final GCProfile profile;
  final Future<void> Function() onSignOut;
  final VoidCallback? onAccountInfo;

  const GCAccountSettingsPage({
    super.key,
    required this.profile,
    required this.onSignOut,
    this.onAccountInfo,
  });

  @override
  State<GCAccountSettingsPage> createState() => _GCAccountSettingsPageState();
}

class _GCAccountSettingsPageState extends State<GCAccountSettingsPage> {
  bool signingOut = false;
  bool deletingAccount = false;
  String? errorText;

  Future<void> _signOut() async {
    if (signingOut || deletingAccount) return;
    setState(() { signingOut = true; errorText = null; });
    try {
      await widget.onSignOut();
    } catch (error) {
      if (mounted) setState(() => errorText = 'Could not log out: $error');
    } finally {
      if (mounted) setState(() => signingOut = false);
    }
  }

  Future<void> _deleteAccount() async {
    final controller = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: _settingsSurface,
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
    if (confirmed != true || !mounted || signingOut) return;

    setState(() { deletingAccount = true; errorText = null; });
    try {
      await GCBackend.deleteAccount();
    } catch (error) {
      if (mounted) {
        setState(() => errorText = 'Account deletion failed. Your account has not been confirmed as deleted. $error');
      }
    } finally {
      if (mounted) setState(() => deletingAccount = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: _settingsBackground,
    appBar: AppBar(backgroundColor: _settingsBackground, title: const Text('Account')),
    body: ListView(
      padding: const EdgeInsets.all(18),
      children: [
        _GCSettingsCategoryTile(
          icon: Icons.badge_outlined,
          title: 'Account information',
          subtitle: 'Your GC ID, display name, email and account details',
          onTap: widget.onAccountInfo ?? () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => GCSettingsAccountInfoPage(profile: widget.profile)),
          ),
        ),
        const SizedBox(height: 9),
        _GCSettingsCategoryTile(
          icon: Icons.password_rounded,
          title: 'Change password',
          subtitle: 'Verify your current password before updating it',
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const GCChangePasswordPage()),
          ),
        ),
        const SizedBox(height: 9),
        _GCSettingsCategoryTile(
          icon: Icons.phonelink_lock_rounded,
          title: 'Two-factor authentication',
          subtitle: 'Protect sign-ins with an authenticator app',
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const GCAuthenticatorSettingsPage()),
          ),
        ),
        const SizedBox(height: 9),
        _GCSettingsCategoryTile(
          icon: Icons.devices_rounded,
          title: 'Where you’re logged in',
          subtitle: 'Review sessions and sign out other devices',
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const GCAccountSessionsPage()),
          ),
        ),
        const SizedBox(height: 10),
        Material(
          color: _settingsSurface,
          borderRadius: BorderRadius.circular(17),
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.logout_rounded, color: _settingsAccent),
                title: const Text('Log out', style: TextStyle(fontWeight: FontWeight.w800)),
                subtitle: const Text('Sign out of GC on this device.'),
                trailing: signingOut
                    ? const SizedBox(width: 22, height: 22, child: GCLoadingMark(size: 22))
                    : const Icon(Icons.chevron_right_rounded, color: Colors.white38),
                onTap: signingOut || deletingAccount ? null : _signOut,
              ),
              const Divider(height: 1, color: Colors.white10),
              ListTile(
                leading: const Icon(Icons.delete_forever_outlined, color: Color(0xFFFF8A9A)),
                title: const Text('Delete account', style: TextStyle(color: Color(0xFFFF8A9A), fontWeight: FontWeight.w800)),
                subtitle: const Text('Permanently delete your GC account and data.'),
                trailing: deletingAccount
                    ? const SizedBox(width: 22, height: 22, child: GCLoadingMark(size: 22))
                    : const Icon(Icons.chevron_right_rounded, color: Colors.white38),
                onTap: signingOut || deletingAccount ? null : _deleteAccount,
              ),
            ],
          ),
        ),
        if (errorText != null) ...[
          const SizedBox(height: 14),
          Text(errorText!, style: const TextStyle(color: Color(0xFFFF8A9A), fontSize: 12)),
        ],
      ],
    ),
  );
}

class GCChangePasswordPage extends StatefulWidget {
  const GCChangePasswordPage({super.key});

  @override
  State<GCChangePasswordPage> createState() => _GCChangePasswordPageState();
}

class _GCChangePasswordPageState extends State<GCChangePasswordPage> {
  final current = TextEditingController();
  final next = TextEditingController();
  final confirm = TextEditingController();
  bool saving = false;
  bool obscureCurrent = true;
  bool obscureNext = true;
  bool obscureConfirm = true;
  String? errorText;
  String? successText;

  @override
  void dispose() {
    current.dispose();
    next.dispose();
    confirm.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (saving) return;
    final oldPassword = current.text;
    final newPassword = next.text;
    if (oldPassword.isEmpty) {
      setState(() => errorText = 'Enter your current password.');
      return;
    }
    if (newPassword.length < 8) {
      setState(() => errorText = 'Your new password must contain at least 8 characters.');
      return;
    }
    if (newPassword != confirm.text) {
      setState(() => errorText = 'The new passwords do not match.');
      return;
    }
    if (oldPassword == newPassword) {
      setState(() => errorText = 'Choose a password different from your current one.');
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() { saving = true; errorText = null; successText = null; });
    try {
      await GCBackend.changePassword(
        currentPassword: oldPassword,
        newPassword: newPassword,
      );
      if (!mounted) return;
      current.clear();
      next.clear();
      confirm.clear();
      setState(() => successText = 'Your password has been updated.');
    } catch (error) {
      if (!mounted) return;
      final message = error.toString().toLowerCase().contains('invalid')
          ? 'Your current password is incorrect.'
          : 'Could not update your password. Please check your connection and try again.';
      setState(() => errorText = message);
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Widget _passwordField(
    String label,
    TextEditingController controller,
    bool obscure,
    VoidCallback toggle,
  ) => TextField(
    controller: controller,
    obscureText: obscure,
    enableSuggestions: false,
    autocorrect: false,
    autofillHints: null,
    decoration: InputDecoration(
      labelText: label,
      suffixIcon: IconButton(
        onPressed: () => setState(toggle),
        icon: Icon(obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: _settingsBackground,
    appBar: AppBar(
      backgroundColor: _settingsBackground,
      title: const Text('Change password'),
    ),
    body: ListView(
      padding: const EdgeInsets.all(18),
      children: [
        const Text(
          'Confirm it’s you',
          style: TextStyle(fontSize: 21, fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 7),
        const Text(
          'Enter your current password, then choose a new one. GC will keep you in the app while it updates your account.',
          style: TextStyle(color: Colors.white60, height: 1.45, fontSize: 12),
        ),
        const SizedBox(height: 22),
        _passwordField('Current password', current, obscureCurrent, () {
          obscureCurrent = !obscureCurrent;
        }),
        const SizedBox(height: 12),
        _passwordField('New password', next, obscureNext, () {
          obscureNext = !obscureNext;
        }),
        const SizedBox(height: 12),
        _passwordField('Confirm new password', confirm, obscureConfirm, () {
          obscureConfirm = !obscureConfirm;
        }),
        if (errorText != null) ...[
          const SizedBox(height: 14),
          Text(errorText!, style: const TextStyle(color: Color(0xFFFF8A9A), fontSize: 12)),
        ],
        if (successText != null) ...[
          const SizedBox(height: 14),
          Text(successText!, style: const TextStyle(color: Color(0xFF8EE6B8), fontSize: 12)),
        ],
        const SizedBox(height: 22),
        SizedBox(
          height: 52,
          child: FilledButton(
            onPressed: saving ? null : _save,
            child: saving
                ? const GCLoadingMark(size: 20)
                : const Text('Update password'),
          ),
        ),
      ],
    ),
  );
}


class GCPrivacySettingsPage extends StatefulWidget {
  final GCProfile profile;
  final ValueChanged<GCProfile> onProfileChanged;

  const GCPrivacySettingsPage({
    super.key,
    required this.profile,
    required this.onProfileChanged,
  });

  @override
  State<GCPrivacySettingsPage> createState() => _GCPrivacySettingsPageState();
}

class _GCPrivacySettingsPageState extends State<GCPrivacySettingsPage> {
  late bool isPrivate;
  bool saving = false;
  String? errorText;

  @override
  void initState() {
    super.initState();
    isPrivate = widget.profile.isPrivate;
  }

  Future<void> _setVisibility(bool value) async {
    if (saving) return;
    setState(() { saving = true; errorText = null; });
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
    } catch (error) {
      if (mounted) setState(() => errorText = 'Could not update account visibility: $error');
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: _settingsBackground,
    appBar: AppBar(backgroundColor: _settingsBackground, title: const Text('Privacy and safety')),
    body: ListView(
      padding: const EdgeInsets.all(18),
      children: [
        Material(
          color: _settingsSurface,
          borderRadius: BorderRadius.circular(17),
          child: SwitchListTile(
            value: isPrivate,
            onChanged: saving ? null : _setVisibility,
            title: const Text('Private account', style: TextStyle(fontWeight: FontWeight.w800)),
            subtitle: Text(
              isPrivate
                  ? 'Your profile stays discoverable, but private content is reserved for accepted friends.'
                  : 'Your profile is public. Anyone signed in can view public content.',
              style: const TextStyle(color: Colors.white54, height: 1.35, fontSize: 11),
            ),
            activeThumbColor: _settingsAccent,
            secondary: const Icon(Icons.lock_outline_rounded, color: _settingsAccent),
          ),
        ),
        if (saving) const Padding(
          padding: EdgeInsets.only(top: 8),
          child: LinearProgressIndicator(minHeight: 2),
        ),
        if (errorText != null) ...[
          const SizedBox(height: 12),
          Text(errorText!, style: const TextStyle(color: Color(0xFFFF8A9A), fontSize: 12)),
        ],
        const Padding(
          padding: EdgeInsets.only(left: 3, top: 24, bottom: 10),
          child: Text('MANAGE CONNECTIONS', style: TextStyle(
            color: _settingsAccent, fontSize: 10, letterSpacing: 1.2, fontWeight: FontWeight.w900,
          )),
        ),
        _GCSettingsCategoryTile(
          icon: Icons.volume_off_outlined,
          title: 'Muted accounts',
          subtitle: 'Accounts whose posts and activity you have muted',
          onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const GCMutedAccountsPage())),
        ),
        const SizedBox(height: 9),
        _GCSettingsCategoryTile(
          icon: Icons.block_rounded,
          title: 'Blocked accounts',
          subtitle: 'Accounts you have blocked from interacting with you',
          iconColor: const Color(0xFFFFA0AD),
          onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const GCBlockedAccountsPage())),
        ),
      ],
    ),
  );
}

enum _GCManagedAccountKind { muted, blocked }

class GCMutedAccountsPage extends StatelessWidget {
  const GCMutedAccountsPage({super.key});

  @override
  Widget build(BuildContext context) => const _GCManagedAccountsPage(
    kind: _GCManagedAccountKind.muted,
  );
}

class GCBlockedAccountsPage extends StatelessWidget {
  const GCBlockedAccountsPage({super.key});

  @override
  Widget build(BuildContext context) => const _GCManagedAccountsPage(
    kind: _GCManagedAccountKind.blocked,
  );
}

class _GCManagedAccountsPage extends StatefulWidget {
  final _GCManagedAccountKind kind;
  const _GCManagedAccountsPage({required this.kind});

  @override
  State<_GCManagedAccountsPage> createState() => _GCManagedAccountsPageState();
}

class _GCManagedAccountsPageState extends State<_GCManagedAccountsPage> {
  late Future<List<String>> _ids;

  bool get _muted => widget.kind == _GCManagedAccountKind.muted;
  String get _title => _muted ? 'Muted accounts' : 'Blocked accounts';

  @override
  void initState() {
    super.initState();
    _ids = _load();
  }

  Future<List<String>> _load() => _muted
      ? GCSocialBackend.fetchMutedUserIds()
      : GCSocialBackend.fetchBlockedUserIds();

  Future<void> _refresh() async {
    final next = _load();
    setState(() => _ids = next);
    await next;
  }

  Future<void> _remove(String id) async {
    try {
      if (_muted) {
        await GCSocialBackend.unmuteUser(id);
      } else {
        await GCSocialBackend.unblockUser(id);
      }
      if (!mounted) return;
      final current = await _ids;
      if (!mounted) return;
      setState(() => _ids = Future.value(current.where((value) => value != id).toList()));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_muted ? 'Account unmuted.' : 'Account unblocked.')),
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not update this account: $error')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: _settingsBackground,
    appBar: AppBar(backgroundColor: _settingsBackground, title: Text(_title)),
    body: RefreshIndicator.noSpinner(
      onRefresh: _refresh,
      child: FutureBuilder<List<String>>(
        future: _ids,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return ListView(
              padding: const EdgeInsets.all(18),
              children: const [_GCSettingsRowsSkeleton(rows: 6)],
            );
          }
          if (snapshot.hasError) {
            return ListView(
              padding: const EdgeInsets.all(28),
              children: [
                const SizedBox(height: 80),
                const Icon(Icons.cloud_off_rounded, color: Colors.white38, size: 42),
                const SizedBox(height: 12),
                const Text('Could not load accounts.', textAlign: TextAlign.center),
                const SizedBox(height: 12),
                Center(child: OutlinedButton(onPressed: _refresh, child: const Text('Try again'))),
              ],
            );
          }
          final ids = snapshot.data ?? const <String>[];
          if (ids.isEmpty) {
            return ListView(
              padding: const EdgeInsets.all(28),
              children: [
                const SizedBox(height: 90),
                Icon(
                  _muted ? Icons.volume_up_outlined : Icons.block_outlined,
                  color: _settingsAccent,
                  size: 44,
                ),
                const SizedBox(height: 14),
                Text(
                  _muted ? 'No muted accounts' : 'No blocked accounts',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
                ),
                const SizedBox(height: 7),
                Text(
                  _muted
                      ? 'Accounts you mute will appear here.'
                      : 'Accounts you block will appear here.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white54, height: 1.4, fontSize: 12),
                ),
              ],
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 26),
            itemCount: ids.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final id = ids[index];
              return FutureBuilder<GCProfile?>(
                future: GCBackend.fetchProfile(id),
                builder: (context, personSnapshot) {
                  final person = personSnapshot.data;
                  return Material(
                    color: _settingsSurface,
                    borderRadius: BorderRadius.circular(16),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 13, vertical: 5),
                      leading: CircleAvatar(
                        backgroundColor: const Color(0xFF29223B),
                        backgroundImage: person?.avatarUrl == null ? null : NetworkImage(person!.avatarUrl!),
                        child: person?.avatarUrl == null
                            ? const Icon(Icons.person_outline_rounded, color: _settingsAccent)
                            : null,
                      ),
                      title: person == null
                          ? const Text('GC account')
                          : GCProfileNameText(profile: person),
                      subtitle: Text(person?.handle ?? ''),
                      trailing: TextButton(
                        onPressed: personSnapshot.connectionState == ConnectionState.waiting
                            ? null
                            : () => _remove(id),
                        child: Text(_muted ? 'Unmute' : 'Unblock'),
                      ),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    ),
  );
}

class GCNotificationSettingsPage extends StatefulWidget {
  const GCNotificationSettingsPage({super.key});

  @override
  State<GCNotificationSettingsPage> createState() => _GCNotificationSettingsPageState();
}

class _GCNotificationSettingsPageState extends State<GCNotificationSettingsPage> {
  bool loading = true;
  bool saving = false;
  String? errorText;
  GCContentNotificationPreferences preferences =
      const GCContentNotificationPreferences();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final result = await GCContentNotificationsBackend.fetchPreferences();
      if (!mounted) return;
      setState(() { preferences = result; loading = false; });
    } catch (error) {
      if (!mounted) return;
      setState(() { loading = false; errorText = 'Could not load notification settings: $error'; });
    }
  }

  Future<void> _update({bool? likesEnabled, bool? commentsEnabled}) async {
    if (saving) return;
    final previous = preferences;
    final next = GCContentNotificationPreferences(
      likesEnabled: likesEnabled ?? previous.likesEnabled,
      commentsEnabled: commentsEnabled ?? previous.commentsEnabled,
    );
    setState(() { preferences = next; saving = true; errorText = null; });
    try {
      await GCContentNotificationsBackend.savePreferences(next);
    } catch (error) {
      if (mounted) {
        setState(() {
          preferences = previous;
          errorText = 'Could not save notification preferences: $error';
        });
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: _settingsBackground,
    appBar: AppBar(backgroundColor: _settingsBackground, title: const Text('Notifications')),
    body: loading
        ? ListView(padding: const EdgeInsets.all(18), children: const [_GCSettingsRowsSkeleton(rows: 3)])
        : ListView(
            padding: const EdgeInsets.all(18),
            children: [
              const Text(
                'CONTENT ACTIVITY',
                style: TextStyle(color: _settingsAccent, fontSize: 10, letterSpacing: 1.2, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 10),
              Material(
                color: _settingsSurface,
                borderRadius: BorderRadius.circular(17),
                child: Column(
                  children: [
                    SwitchListTile(
                      value: preferences.likesEnabled,
                      onChanged: saving ? null : (value) => _update(likesEnabled: value),
                      title: const Text('Post and reel likes', style: TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: const Text('In-app notification when someone likes your content.'),
                      activeThumbColor: _settingsAccent,
                    ),
                    const Divider(height: 1, color: Colors.white10),
                    SwitchListTile(
                      value: preferences.commentsEnabled,
                      onChanged: saving ? null : (value) => _update(commentsEnabled: value),
                      title: const Text('Post and reel comments', style: TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: const Text('In-app notification when someone comments on your content.'),
                      activeThumbColor: _settingsAccent,
                    ),
                  ],
                ),
              ),
              if (saving) const Padding(
                padding: EdgeInsets.only(top: 12),
                child: LinearProgressIndicator(minHeight: 2),
              ),
              if (errorText != null) ...[
                const SizedBox(height: 12),
                Text(errorText!, style: const TextStyle(color: Color(0xFFFF8A9A), fontSize: 12)),
              ],
            ],
          ),
  );
}


class GCAppPreferencesPage extends StatefulWidget {
  const GCAppPreferencesPage({super.key});

  @override
  State<GCAppPreferencesPage> createState() => _GCAppPreferencesPageState();
}

class _GCAppPreferencesPageState extends State<GCAppPreferencesPage> {
  late Future<void> _loaded;
  bool saving = false;
  String? errorText;

  @override
  void initState() {
    super.initState();
    _loaded = GCAppPreferencesStore.load();
  }

  Future<void> _update({
    bool? autoplayReels,
    bool? saveReelsForOffline,
  }) async {
    if (saving) return;
    setState(() { saving = true; errorText = null; });
    try {
      await GCAppPreferencesStore.update(
        autoplayReels: autoplayReels,
        saveReelsForOffline: saveReelsForOffline,
      );
    } catch (_) {
      if (mounted) {
        setState(() => errorText = 'Could not save this preference. Please try again.');
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: _settingsBackground,
    appBar: AppBar(
      backgroundColor: _settingsBackground,
      title: const Text('App preferences'),
    ),
    body: FutureBuilder<void>(
      future: _loaded,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return ListView(
            padding: const EdgeInsets.all(18),
            children: const [_GCSettingsRowsSkeleton(rows: 2)],
          );
        }
        return ValueListenableBuilder<GCAppPreferences>(
          valueListenable: GCAppPreferencesStore.value,
          builder: (context, preferences, _) => ListView(
            padding: const EdgeInsets.all(18),
            children: [
              const Text(
                'PLAYBACK',
                style: TextStyle(
                  color: _settingsAccent,
                  fontSize: 10,
                  letterSpacing: 1.2,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 10),
              Material(
                color: _settingsSurface,
                borderRadius: BorderRadius.circular(17),
                child: SwitchListTile(
                  value: preferences.autoplayReels,
                  onChanged: saving ? null : (value) => _update(autoplayReels: value),
                  title: const Text(
                    'Autoplay reels',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                  subtitle: const Text(
                    'Play a reel when it becomes the active item. Turn this off to start reels manually.',
                    style: TextStyle(color: Colors.white54, height: 1.35, fontSize: 11),
                  ),
                  activeThumbColor: _settingsAccent,
                  secondary: const Icon(Icons.play_circle_outline_rounded, color: _settingsAccent),
                ),
              ),
              const Padding(
                padding: EdgeInsets.only(left: 3, top: 24, bottom: 10),
                child: Text(
                  'STORAGE',
                  style: TextStyle(
                    color: _settingsAccent,
                    fontSize: 10,
                    letterSpacing: 1.2,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              Material(
                color: _settingsSurface,
                borderRadius: BorderRadius.circular(17),
                child: SwitchListTile(
                  value: preferences.saveReelsForOffline,
                  onChanged: saving ? null : (value) => _update(saveReelsForOffline: value),
                  title: const Text(
                    'Save viewed reels offline',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                  subtitle: const Text(
                    'Keep a local copy after a reel loads so it can replay without streaming again. Turning this off stops new background saves; existing saved files are kept.',
                    style: TextStyle(color: Colors.white54, height: 1.35, fontSize: 11),
                  ),
                  activeThumbColor: _settingsAccent,
                  secondary: const Icon(Icons.offline_pin_outlined, color: _settingsAccent),
                ),
              ),
              if (saving) const Padding(
                padding: EdgeInsets.only(top: 12),
                child: LinearProgressIndicator(minHeight: 2),
              ),
              if (errorText != null) ...[
                const SizedBox(height: 12),
                Text(
                  errorText!,
                  style: const TextStyle(color: Color(0xFFFF8A9A), fontSize: 12),
                ),
              ],
            ],
          ),
        );
      },
    ),
  );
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
      backgroundColor: _settingsBackground,
      appBar: AppBar(backgroundColor: _settingsBackground, title: const Text('Account information')),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          _accountRow('GC ID', profile.handle),
          _accountRow('Display name', profile.fullName),
          _accountRow('Account visibility', profile.isPrivate ? 'Private' : 'Public'),
          _accountRow('Joined GC', joined),
        ],
      ),
    );
  }

  Widget _accountRow(String label, String value) => Container(
    margin: const EdgeInsets.only(bottom: 9),
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: _settingsSurface,
      borderRadius: BorderRadius.circular(15),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: Colors.white54, fontSize: 10)),
        const SizedBox(height: 6),
        Text(value, style: const TextStyle(fontWeight: FontWeight.w800)),
      ],
    ),
  );
}

class GCSavedPostsPage extends StatelessWidget {
  const GCSavedPostsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final userId = GCBackend.currentUser?.id;
    return Scaffold(
      backgroundColor: _settingsBackground,
      appBar: AppBar(
        backgroundColor: _settingsBackground,
        title: const Text('Saved posts & reels'),
      ),
      body: userId == null
          ? Center(child: Text('Sign in to view saved posts.'))
          : GCContentFeed(
              contentType: 'all',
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
    backgroundColor: _settingsBackground,
    appBar: AppBar(backgroundColor: _settingsBackground, title: const Text('About GC')),
    body: ListView(
      padding: const EdgeInsets.fromLTRB(22, 34, 22, 32),
      children: const [
        Center(
          child: Text(
            'GC',
            style: TextStyle(
              color: _settingsAccent,
              fontSize: 48,
              fontWeight: FontWeight.w900,
              fontStyle: FontStyle.italic,
            ),
          ),
        ),
        SizedBox(height: 18),
        Text(
          'Your space, your conversations',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
        ),
        SizedBox(height: 10),
        Text(
          'GC brings conversations and shared content together in one place.',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.white60, height: 1.5),
        ),
        SizedBox(height: 26),
        ListTile(
          leading: Icon(Icons.info_outline, color: _settingsAccent),
          title: Text('Version'),
          subtitle: Text('1.0.0'),
        ),
        ListTile(
          leading: Icon(Icons.support_agent_outlined, color: _settingsAccent),
          title: Text('Support'),
          subtitle: Text('Use the Asternel support page to report issues.'),
        ),
      ],
    ),
  );
}
