import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';

import 'gc_backend.dart';
import 'gc_loading.dart';

const _securityBackground = Color(0xFF090912);
const _securitySurface = Color(0xFF171625);
const _securityAccent = Color(0xFFD8B4FE);

class _SecuritySkeleton extends StatelessWidget {
  final int rows;
  const _SecuritySkeleton({this.rows = 4});

  @override
  Widget build(BuildContext context) => Column(
    children: List.generate(
      rows,
      (_) => const Padding(
        padding: EdgeInsets.symmetric(vertical: 9),
        child: Row(
          children: [
            GCLoadingBlock(width: 44, height: 44, radius: 13),
            SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  GCLoadingBlock(width: 150, height: 11, radius: 6),
                  SizedBox(height: 8),
                  GCLoadingBlock(width: 95, height: 9, radius: 5),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _SecurityPanel extends StatelessWidget {
  final Widget child;
  const _SecurityPanel({required this.child});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(15),
    decoration: BoxDecoration(
      color: _securitySurface,
      borderRadius: BorderRadius.circular(17),
      border: Border.all(color: Colors.white.withValues(alpha: .06)),
    ),
    child: child,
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
        backgroundColor: _securitySurface,
        title: const Text('Sign out other devices?'),
        content: const Text(
          'This revokes the refresh sessions on other devices and keeps this device signed in. Their existing access tokens may remain valid until they expire.',
          style: TextStyle(color: Colors.white70, height: 1.45),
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
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('GC could not sign out other sessions. Try again.')),
        );
      }
    } finally {
      if (mounted) setState(() => signingOutOthers = false);
    }
  }

  String _date(dynamic raw) {
    if (raw is! String) return 'Date unavailable';
    final date = DateTime.tryParse(raw)?.toLocal();
    if (date == null) return 'Date unavailable';
    final d = '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
    final t = '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
    return '$d · $t';
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: _securityBackground,
    appBar: AppBar(
      backgroundColor: _securityBackground,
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
              children: const [_SecuritySkeleton(rows: 4)],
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
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
            children: [
              _SecurityPanel(
                child: const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.security_rounded, color: _securityAccent),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Sessions reported by Supabase Auth for this account. Device details depend on what the operating system and network provide.',
                        style: TextStyle(color: Colors.white70, fontSize: 12, height: 1.45),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              if (rows.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Text('No session records were returned.', textAlign: TextAlign.center),
                )
              else
                for (final row in rows)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 9),
                    child: _SecurityPanel(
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
                              color: _securityAccent,
                            ),
                          ),
                          const SizedBox(width: 11),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  row['is_current'] == true
                                      ? 'This device · Current session'
                                      : ((row['user_agent'] as String?)?.trim().isNotEmpty == true
                                          ? (row['user_agent'] as String).trim()
                                          : 'Other device or browser'),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'Last updated: ${_date(row['updated_at'])}',
                                  style: const TextStyle(color: Colors.white60, fontSize: 10),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  'Signed in: ${_date(row['created_at'])}',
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
      setState(() {
        factors = result;
        loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        loading = false;
        errorText = 'Could not load authenticator settings. Check your connection and retry.';
      });
    }
  }

  Future<void> _beginEnrollment() async {
    if (saving) return;
    setState(() {
      saving = true;
      errorText = null;
    });
    try {
      final result = await GCBackend.enrollTotpFactor();
      if (!mounted) return;
      codeController.clear();
      setState(() {
        enrollment = result;
        saving = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        saving = false;
        errorText = 'Could not start authenticator setup. Try again.';
      });
    }
  }

  Future<void> _verifyEnrollment() async {
    final setup = enrollment;
    final code = codeController.text.trim();
    if (setup == null || saving) return;
    if (code.length != 6 || int.tryParse(code) == null) {
      setState(() => errorText = 'Enter the six-digit code from your authenticator app.');
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() {
      saving = true;
      errorText = null;
    });
    try {
      await GCBackend.verifyTotpFactor(factorId: setup['id']!, code: code);
      if (!mounted) return;
      codeController.clear();
      setState(() {
        enrollment = null;
        saving = false;
      });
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
        errorText = 'That code could not be verified. Check the current code and try again.';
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
      setState(() {
        enrollment = null;
        saving = false;
        errorText = null;
      });
      await _loadFactors();
    } catch (_) {
      if (mounted) {
        setState(() {
          saving = false;
          errorText = 'Could not cancel setup. Try again.';
        });
      }
    }
  }

  Future<void> _removeFactor(String factorId) async {
    final controller = TextEditingController();
    final code = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: _securitySurface,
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
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, controller.text.trim()),
            child: const Text('Verify'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (code == null || !mounted || saving) return;
    if (code.length != 6 || int.tryParse(code) == null) {
      setState(() => errorText = 'Enter a valid six-digit code.');
      return;
    }

    setState(() {
      saving = true;
      errorText = null;
    });
    try {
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
    backgroundColor: _securityBackground,
    appBar: AppBar(
      backgroundColor: _securityBackground,
      title: const Text('Two-factor authentication'),
    ),
    body: loading
        ? const ListView(
            padding: EdgeInsets.all(18),
            children: [_SecuritySkeleton(rows: 3)],
          )
        : ListView(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 30),
            children: [
              _SecurityPanel(
                child: Row(
                  children: [
                    const Icon(Icons.shield_moon_rounded, color: _securityAccent, size: 30),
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
                                ? 'Add a time-based code from an authenticator app to protect sign-ins.'
                                : 'GC asks for an authenticator code after your password at sign-in.',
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
                const Text(
                  'STEP 1 · ADD GC TO YOUR AUTHENTICATOR',
                  style: TextStyle(color: _securityAccent, fontSize: 10, letterSpacing: 1.1, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 10),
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
                  'Scan this QR code with your authenticator app. You can also enter the setup key manually.',
                  style: TextStyle(color: Colors.white60, fontSize: 11, height: 1.45),
                ),
                const SizedBox(height: 10),
                _SecurityPanel(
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
                        icon: const Icon(Icons.copy_rounded, color: _securityAccent),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                const Text(
                  'STEP 2 · VERIFY YOUR FIRST CODE',
                  style: TextStyle(color: _securityAccent, fontSize: 10, letterSpacing: 1.1, fontWeight: FontWeight.w900),
                ),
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
                  onSubmitted: (_) => _verifyEnrollment(),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 50,
                  child: FilledButton(
                    onPressed: saving ? null : _verifyEnrollment,
                    child: saving
                        ? const GCLoadingMark(size: 20)
                        : const Text('Enable two-factor authentication'),
                  ),
                ),
                TextButton(
                  onPressed: saving ? null : _cancelEnrollment,
                  child: const Text('Cancel setup'),
                ),
              ] else ...[
                if (factors.isNotEmpty) ...[
                  const SizedBox(height: 18),
                  const Text(
                    'REGISTERED AUTHENTICATORS',
                    style: TextStyle(color: _securityAccent, fontSize: 10, letterSpacing: 1.1, fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(height: 8),
                  for (final factor in factors)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: _SecurityPanel(
                        child: Row(
                          children: [
                            const Icon(Icons.phonelink_lock_rounded, color: _securityAccent),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                factor['name'] ?? 'Authenticator app',
                                style: const TextStyle(fontWeight: FontWeight.w800),
                              ),
                            ),
                            IconButton(
                              tooltip: 'Remove authenticator',
                              onPressed: saving ? null : () => _removeFactor(factor['id']!),
                              icon: const Icon(Icons.delete_outline_rounded, color: Color(0xFFFF9EAA)),
                            ),
                          ],
                        ),
                      ),
                    ),
                ] else ...[
                  const SizedBox(height: 18),
                  const Text(
                    'You have not added an authenticator yet. Set it up to require a rotating code after your password.',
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
                'Keep your setup key private. Anyone who has it can generate sign-in codes for your account.',
                style: TextStyle(color: Colors.white38, fontSize: 10, height: 1.45),
              ),
            ],
          ),
  );
}
