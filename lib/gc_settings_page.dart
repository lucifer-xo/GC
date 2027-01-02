import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';

import 'gc_backend.dart';
import 'gc_profile.dart';
import 'gc_social_backend.dart';
import 'gc_content_pages.dart';
import 'gc_content_notifications_backend.dart';
import 'gc_loading.dart';
import 'gc_name_fonts.dart';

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

class GCAccountSessionsPage extends StatefulWidget {
  const GCAccountSessionsPage({super.key});

  @override
  State<GCAccountSessionsPage> createState() => _GCAccountSessionsPageState();
}

class _GCAccountSessionsPageState extends State<GCAccountSessionsPage> {
  late Future<List<Map<String, dynamic>>> sessions;
  bool signingOutOthers = false;

  @override
  void initState() {
    super.initState();
    sessions = GCBackend.fetchMyAuthSessions();
  }

  Future<void> _refresh() async {
    final next = GCBackend.fetchMyAuthSessions();
    setState(() => sessions = next);
    await next;
  }

  Future<void> _signOutOthers() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: _settingsSurface,
        title: const Text('Sign out other devices?'),
        content: const Text(
          'GC will revoke the refresh sessions for all other devices and keep this device signed in. Other devices may only be fully locked out when their current access tokens expire.',
          style: TextStyle(color: Colors.white70, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Sign out others'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted || signingOutOthers) return;

    setState(() => signingOutOthers = true);
    try {
      await GCBackend.signOutOtherSessions();
      if (!mounted) return;
      await _refresh();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Other sessions have been signed out.')),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not sign out other devices: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => signingOutOthers = false);
    }
  }

  String _sessionTitle(Map<String, dynamic> row) {
    if (row['is_current'] == true) return 'This device · Current session';
    final agent = (row['user_agent'] as String?)?.trim();
    if (agent == null || agent.isEmpty) return 'Other device or browser';
    return agent.length > 76 ? '${agent.substring(0, 73)}…' : agent;
  }

  String _formatDate(dynamic raw) {
    final parsed = raw is String ? DateTime.tryParse(raw)?.toLocal() : null;
    if (parsed == null) return 'Date unavailable';
    final date = '${parsed.day.toString().padLeft(2, '0')}/${parsed.month.toString().padLeft(2, '0')}/${parsed.year}';
    final time = '${parsed.hour.toString().padLeft(2, '0')}:${parsed.minute.toString().padLeft(2, '0')}';
    return '$date · $time';
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: _settingsBackground,
    appBar: AppBar(
      backgroundColor: _settingsBackground,
      title: const Text('Where you’re logged in'),
    ),
    body: RefreshIndicator.noSpinner(
      onRefresh: _refresh,
      child: FutureBuilder<List<Map<String, dynamic>>>(
        future: sessions,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return ListView(
              padding: const EdgeInsets.all(18),
              children: const [_GCSettingsRowsSkeleton(rows: 4)],
            );
          }
          if (snapshot.hasError) {
            return ListView(
              padding: const EdgeInsets.all(24),
              children: [
                const SizedBox(height: 70),
                const Icon(Icons.cloud_off_rounded, color: Colors.white38, size: 42),
                const SizedBox(height: 12),
                const Text('Could not load account sessions.', textAlign: TextAlign.center),
                const SizedBox(height: 10),
                Center(child: OutlinedButton(onPressed: _refresh, child: const Text('Try again'))),
              ],
            );
          }

          final rows = snapshot.data ?? const <Map<String, dynamic>>[];
          final hasOther = rows.any((row) => row['is_current'] != true);
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 30),
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFF272039),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: _settingsAccent.withValues(alpha: .15)),
                ),
                child: const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.security_rounded, color: _settingsAccent),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'These are the sessions recorded by Supabase Auth for your account. Pull down to refresh this list.',
                        style: TextStyle(color: Colors.white70, fontSize: 12, height: 1.45),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              if (rows.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Text('No session records were returned.', textAlign: TextAlign.center),
                )
              else
                for (final row in rows)
                  Container(
                    margin: const EdgeInsets.only(bottom: 9),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: _settingsSurface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: row['is_current'] == true
                            ? _settingsAccent.withValues(alpha: .22)
                            : Colors.white.withValues(alpha: .05),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: const Color(0xFF2C2041),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            row['is_current'] == true
                                ? Icons.phone_android_rounded
                                : Icons.devices_rounded,
                            color: _settingsAccent,
                          ),
                        ),
                        const SizedBox(width: 11),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _sessionTitle(row),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                'Last updated: ${_formatDate(row['updated_at'])}',
                                style: const TextStyle(color: Colors.white60, fontSize: 10),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                'Signed in: ${_formatDate(row['created_at'])}',
                                style: const TextStyle(color: Colors.white38, fontSize: 10),
                              ),
                              if ((row['ip_address'] as String?)?.isNotEmpty == true) ...[
                                const SizedBox(height: 3),
                                Text(
                                  'IP: ${row['ip_address']}',
                                  style: const TextStyle(color: Colors.white38, fontSize: 10),
                                ),
                              ],
                              const SizedBox(height: 3),
                              Text(
                                'Security level: ${row['assurance_level'] ?? 'aal1'}',
                                style: const TextStyle(color: Colors.white38, fontSize: 10),
                              ),
                            ],
                          ),
                        ),
                        if (row['is_current'] == true)
                          const Padding(
                            padding: EdgeInsets.only(left: 5),
                            child: Icon(Icons.check_circle_rounded, color: Color(0xFF8EE6B8), size: 17),
                          ),
                      ],
                    ),
                  ),
              const SizedBox(height: 12),
              SizedBox(
                height: 50,
                child: OutlinedButton.icon(
                  onPressed: signingOutOthers || !hasOther ? null : _signOutOthers,
                  icon: signingOutOthers
                      ? const SizedBox(width: 18, height: 18, child: GCLoadingMark(size: 18))
                      : const Icon(Icons.logout_rounded, size: 17),
                  label: const Text('Sign out of all other devices'),
                ),
              ),
            ],
          );
        },
      ),
    ),
  );
}

class GCAuthenticatorSettingsPage extends StatefulWidget {
  const GCAuthenticatorSettingsPage({super.key});

  @override
  State<GCAuthenticatorSettingsPage> createState() => _GCAuthenticatorSettingsPageState();
}

class _GCAuthenticatorSettingsPageState extends State<GCAuthenticatorSettingsPage> {
  List<Map<String, String>> factors = [];
  Map<String, String>? enrollment;
  bool loading = true;
  bool saving = false;
  String? errorText;
  final codeController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadFactors();
  }

  @override
  void dispose() {
    codeController.dispose();
    super.dispose();
  }

  Future<void> _loadFactors() async {
    try {
      final result = await GCBackend.listVerifiedTotpFactors();
      if (!mounted) return;
      setState(() { factors = result; loading = false; });
    } catch (error) {
      if (!mounted) return;
      setState(() { loading = false; errorText = 'Could not load authenticator settings: $error'; });
    }
  }

  Future<void> _beginEnrollment() async {
    if (saving) return;
    setState(() { saving = true; errorText = null; });
    try {
      final result = await GCBackend.enrollTotpFactor();
      if (!mounted) return;
      codeController.clear();
      setState(() { enrollment = result; saving = false; });
    } catch (error) {
      if (!mounted) return;
      setState(() { saving = false; errorText = 'Could not start authenticator setup: $error'; });
    }
  }

  Future<void> _verifyEnrollment() async {
    final setup = enrollment;
    final code = codeController.text.trim();
    if (setup == null || saving) return;
    if (!RegExp(r'^\d{6}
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
).hasMatch(code)) {
      setState(() => errorText = 'Enter the current six-digit code from your authenticator app.');
      return;
    }
    setState(() { saving = true; errorText = null; });
    try {
      await GCBackend.verifyTotpFactor(factorId: setup['id']!, code: code);
      if (!mounted) return;
      codeController.clear();
      setState(() { enrollment = null; saving = false; });
      await _loadFactors();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Two-factor authentication is enabled.')),
        );
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        saving = false;
        errorText = 'That code could not be verified. Check the code and try again.';
      });
    }
  }

  Future<void> _cancelEnrollment() async {
    final setup = enrollment;
    if (setup == null || saving) return;
    setState(() => saving = true);
    try {
      await GCBackend.removeTotpFactor(setup['id']!);
      if (!mounted) return;
      setState(() { enrollment = null; saving = false; errorText = null; });
      await _loadFactors();
    } catch (error) {
      if (mounted) setState(() { saving = false; errorText = 'Could not cancel setup: $error'; });
    }
  }

  Future<void> _removeFactor(String factorId) async {
    final code = await _requestAuthenticatorCode();
    if (code == null || !mounted || saving) return;
    if (!RegExp(r'^\d{6}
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
).hasMatch(code)) {
      setState(() => errorText = 'Enter a valid six-digit authenticator code.');
      return;
    }
    setState(() { saving = true; errorText = null; });
    try {
      // Step up this session to AAL2 before allowing a verified factor to be removed.
      await GCBackend.verifyTotpFactor(factorId: factorId, code: code);
      await GCBackend.removeTotpFactor(factorId);
      if (!mounted) return;
      setState(() => saving = false);
      await _loadFactors();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Authenticator removed from this account.')),
        );
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          saving = false;
          errorText = 'The code could not be verified or the authenticator could not be removed.';
        });
      }
    }
  }

  Future<String?> _requestAuthenticatorCode() async {
    final controller = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: _settingsSurface,
        title: const Text('Verify before removing'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(6),
          ],
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Six-digit authenticator code'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, controller.text.trim()),
            child: const Text('Verify'),
          ),
        ],
      ),
    );
    controller.dispose();
    return result;
  }

  Future<void> _copySecret(String secret) async {
    await Clipboard.setData(ClipboardData(text: secret));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Setup key copied. Keep it private.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: _settingsBackground,
    appBar: AppBar(
      backgroundColor: _settingsBackground,
      title: const Text('Two-factor authentication'),
    ),
    body: loading
        ? const ListView(padding: EdgeInsets.all(18), children: [_GCSettingsRowsSkeleton(rows: 3)])
        : ListView(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 30),
            children: [
              Container(
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  color: _settingsSurface,
                  borderRadius: BorderRadius.circular(17),
                  border: Border.all(color: Colors.white.withValues(alpha: .06)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.shield_moon_rounded, color: _settingsAccent, size: 30),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            factors.isEmpty ? 'Not enabled' : 'Authenticator enabled',
                            style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            factors.isEmpty
                                ? 'Add a time-based code from an authenticator app to protect new sign-ins.'
                                : 'GC will ask for an authenticator code after your password at sign-in.',
                            style: const TextStyle(color: Colors.white60, fontSize: 11, height: 1.4),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (errorText != null) ...[
                const SizedBox(height: 12),
                Text(errorText!, style: const TextStyle(color: Color(0xFFFF8A9A), fontSize: 12)),
              ],
              if (enrollment != null) ...[
                const SizedBox(height: 18),
                const Text('STEP 1 · ADD GC TO YOUR AUTHENTICATOR', style: TextStyle(
                  color: _settingsAccent, fontSize: 10, letterSpacing: 1.1, fontWeight: FontWeight.w900,
                )),
                const SizedBox(height: 9),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Center(
                    child: QrImageView(
                      data: enrollment!['uri']!,
                      size: 208,
                      backgroundColor: Colors.white,
                      foregroundColor: Colors.black,
                      errorCorrectionLevel: QrErrorCorrectLevel.M,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Scan this QR code with your authenticator app. If scanning is not available, enter the setup key manually.',
                  style: TextStyle(color: Colors.white60, fontSize: 11, height: 1.45),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(
                    color: _settingsSurface,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: SelectableText(
                          enrollment!['secret']!,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.2,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () => _copySecret(enrollment!['secret']!),
                        icon: const Icon(Icons.copy_rounded, color: _settingsAccent),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                const Text('STEP 2 · VERIFY YOUR FIRST CODE', style: TextStyle(
                  color: _settingsAccent, fontSize: 10, letterSpacing: 1.1, fontWeight: FontWeight.w900,
                )),
                const SizedBox(height: 9),
                TextField(
                  controller: codeController,
                  enabled: !saving,
                  keyboardType: TextInputType.number,
                  textAlign: TextAlign.center,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(6),
                  ],
                  style: const TextStyle(fontSize: 22, letterSpacing: 8, fontWeight: FontWeight.w800),
                  decoration: const InputDecoration(labelText: 'Six-digit code'),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 50,
                  child: FilledButton(
                    onPressed: saving ? null : _verifyEnrollment,
                    child: saving ? const GCLoadingMark(size: 20) : const Text('Enable two-factor authentication'),
                  ),
                ),
                TextButton(
                  onPressed: saving ? null : _cancelEnrollment,
                  child: const Text('Cancel setup'),
                ),
              ] else ...[
                if (factors.isNotEmpty) ...[
                  const SizedBox(height: 18),
                  const Text('REGISTERED AUTHENTICATORS', style: TextStyle(
                    color: _settingsAccent, fontSize: 10, letterSpacing: 1.1, fontWeight: FontWeight.w900,
                  )),
                  const SizedBox(height: 8),
                  for (final factor in factors)
                    Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      decoration: BoxDecoration(
                        color: _settingsSurface,
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: ListTile(
                        leading: const Icon(Icons.phonelink_lock_rounded, color: _settingsAccent),
                        title: Text(factor['name'] ?? 'Authenticator app', style: const TextStyle(fontWeight: FontWeight.w800)),
                        subtitle: Text('Added ${_formatDate(factor['created_at'])}', style: const TextStyle(color: Colors.white54, fontSize: 10)),
                        trailing: IconButton(
                          tooltip: 'Remove authenticator',
                          onPressed: saving ? null : () => _removeFactor(factor['id']!),
                          icon: const Icon(Icons.delete_outline_rounded, color: Color(0xFFFF9EAA)),
                        ),
                      ),
                    ),
                ] else ...[
                  const SizedBox(height: 18),
                  const Text(
                    'You have not added an authenticator app yet. Add one to require a rotating code after your password.',
                    style: TextStyle(color: Colors.white60, height: 1.45, fontSize: 12),
                  ),
                ],
                const SizedBox(height: 18),
                SizedBox(
                  height: 50,
                  child: FilledButton.icon(
                    onPressed: saving ? null : _beginEnrollment,
                    icon: const Icon(Icons.add_rounded),
                    label: Text(factors.isEmpty ? 'Set up authenticator app' : 'Add another authenticator'),
                  ),
                ),
              ],
              const SizedBox(height: 18),
              const Text(
                'Keep your setup key private. Anyone who has it can generate sign-in codes for your account. GC does not receive or store the codes from your authenticator app.',
                style: TextStyle(color: Colors.white38, fontSize: 10, height: 1.45),
              ),
            ],
          ),
  );

  String _formatDate(String? raw) {
    final date = raw == null ? null : DateTime.tryParse(raw)?.toLocal();
    if (date == null) return 'unknown date';
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
  }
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
