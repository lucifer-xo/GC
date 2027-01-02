import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:file_selector/file_selector.dart';
import 'package:firebase_core/firebase_core.dart';
import 'gc_push_notifications.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'gc_backend.dart';
import 'gc_profile.dart';
import 'gc_social_pages.dart';
import 'gc_social_backend.dart';
import 'gc_settings_page.dart';
import 'gc_content_pages.dart';
import 'gc_content_backend.dart';
import 'gc_notifications_page.dart';
import 'gc_content_notifications_backend.dart';
import 'gc_image_editor.dart';
import 'gc_media_picker.dart';
import 'gc_story_pages.dart';
import 'gc_safety_pages.dart';
import 'gc_loading.dart';
import 'gc_name_fonts.dart';
import 'gc_share_sheet.dart';
import 'gc_share_router.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final imageCache = PaintingBinding.instance.imageCache;
  imageCache.maximumSize = 90;
  imageCache.maximumSizeBytes = 64 << 20;
  GCAppLinkService.start();

  // Restore Supabase's local session before building the first screen. Firebase
  // setup runs after the first frame so an offline install never waits on FCM.
  await GCBackend.init();
  runApp(const GCApp());
  unawaited(_initializePushNotifications());
}

Future<void> _initializePushNotifications() async {
  try {
    await Firebase.initializeApp();
    await GCPushNotifications.initialize();
  } catch (error) {
    debugPrint('GC push notifications are unavailable: $error');
  }
}

/// Displays the GC mark with its black source canvas converted to alpha.
/// Android launcher assets remain unchanged; only in-app brand placements use it.
class _GCTransparentLogo extends StatelessWidget {
  final double size;
  const _GCTransparentLogo({required this.size});

  static const ColorFilter _removeBlackCanvas = ColorFilter.matrix([
    0, 0, 0, 0, 255,
    0, 0, 0, 0, 255,
    0, 0, 0, 0, 255,
    0.2126, 0.7152, 0.0722, 0, 0,
  ]);

  @override
  Widget build(BuildContext context) => ColorFiltered(
    colorFilter: _removeBlackCanvas,
    child: Image.asset(
      'assets/branding/gc_logo.webp',
      width: size,
      height: size,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.high,
    ),
  );
}

class GCApp extends StatelessWidget {
  const GCApp({super.key});

  static const Color background = Color(0xFF090912);
  static const Color surface = Color(0xFF171625);
  static const Color primary = Color(0xFF8B5CF6);
  static const Color lilac = Color(0xFFD8B4FE);
  static final GlobalKey<ScaffoldMessengerState> scaffoldMessengerKey =
      GlobalKey<ScaffoldMessengerState>();

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'GC',
      scaffoldMessengerKey: scaffoldMessengerKey,
      builder: (context, child) => _GCForegroundPushListener(
        child: child ?? const SizedBox.shrink(),
      ),
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: background,
        colorScheme: const ColorScheme.dark(
          primary: primary,
          secondary: lilac,
          surface: surface,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: background,
          foregroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
          centerTitle: false,
          titleTextStyle: TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
          iconTheme: IconThemeData(color: Colors.white),
        ),
        inputDecorationTheme: const InputDecorationTheme(
          filled: true,
          fillColor: surface,
          contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          hintStyle: TextStyle(color: Colors.white38, fontSize: 13),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(16)),
            borderSide: BorderSide(color: Colors.white12),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(16)),
            borderSide: BorderSide(color: Colors.white12),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(16)),
            borderSide: BorderSide(color: lilac, width: 1.3),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(16)),
            borderSide: BorderSide(color: Color(0xFFFF8A9A)),
          ),
          focusedErrorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(16)),
            borderSide: BorderSide(color: Color(0xFFFF8A9A), width: 1.3),
          ),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            minimumSize: const Size(48, 48),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            textStyle: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(48, 48),
            foregroundColor: Colors.white,
            side: const BorderSide(color: Colors.white24),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        ),
        snackBarTheme: SnackBarThemeData(
          behavior: SnackBarBehavior.floating,
          backgroundColor: surface,
          contentTextStyle: const TextStyle(color: Colors.white),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        dividerTheme: const DividerThemeData(
          color: Colors.white10,
          thickness: 1,
          space: 1,
        ),
        textSelectionTheme: TextSelectionThemeData(
          cursorColor: lilac,
          selectionColor: primary.withValues(alpha: .30),
          selectionHandleColor: lilac,
        ),
        useMaterial3: true,
      ),
      home: const GCLaunchSplash(),
    );
  }
}


class _GCForegroundPushListener extends StatefulWidget {
  final Widget child;

  const _GCForegroundPushListener({required this.child});

  @override
  State<_GCForegroundPushListener> createState() =>
      _GCForegroundPushListenerState();
}

class _GCForegroundPushListenerState
    extends State<_GCForegroundPushListener> {
  StreamSubscription<Map<String, String>>? _subscription;

  @override
  void initState() {
    super.initState();
    _subscription = GCPushNotifications.foregroundMessages.listen((message) {
      final title = message['title']?.trim() ?? 'GC';
      final body = message['body']?.trim() ?? 'You have a new notification.';
      final messenger = GCApp.scaffoldMessengerKey.currentState;
      if (messenger == null) return;

      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            duration: const Duration(seconds: 4),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title.isEmpty ? 'GC' : title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 3),
                Text(
                  body,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        );
    });
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}


class GCLaunchSplash extends StatefulWidget {
  const GCLaunchSplash({super.key});

  @override
  State<GCLaunchSplash> createState() => _GCLaunchSplashState();
}

class _GCLaunchSplashState extends State<GCLaunchSplash> {
  Timer? _timer;
  bool _showApp = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(milliseconds: 1100), () {
      if (mounted) setState(() => _showApp = true);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 360),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      child: _showApp
          ? const AuthGate(key: ValueKey('gc-auth-gate'))
          : Scaffold(
              key: const ValueKey('gc-brand-splash'),
              backgroundColor: Colors.black,
              body: SizedBox.expand(
                child: Image.asset(
                  'assets/branding/gc_splash.webp',
                  fit: BoxFit.cover,
                  alignment: Alignment.center,
                ),
              ),
            ),
    );
  }
}

// ---------------------------------------------------------------------------
// Authentication
//
// AuthGate follows the REAL Supabase session. Signing in, signing out and a
// restored session all arrive through GCBackend.authChanges, so no screen has
// to navigate by hand after an auth call.
// ---------------------------------------------------------------------------

enum _GateStage { configError, signedOut, loading, loadError, needsMfa, needsProfile, ready }


/// Shared avatar renderer with initials fallback when no image is set or the
/// remote image cannot be loaded.
class _ProfileAvatar extends StatelessWidget {
  final String? imageUrl;
  final String initials;
  final double size;

  const _ProfileAvatar({
    required this.imageUrl,
    required this.initials,
    required this.size,
  });

  @override
  Widget build(BuildContext context) {
    final url = imageUrl;
    final decodeSize = (size * MediaQuery.devicePixelRatioOf(context))
        .round()
        .clamp(96, 512)
        .toInt();
    return SizedBox.square(
      dimension: size,
      child: ClipOval(
        child: url == null || url.isEmpty
            ? ColoredBox(
                color: const Color(0xFF211B35),
                child: _fallback(),
              )
            : Image.network(
                url,
                width: size,
                height: size,
                fit: BoxFit.cover,
                alignment: Alignment.center,
                cacheWidth: decodeSize,
                cacheHeight: decodeSize,
                filterQuality: FilterQuality.low,
                errorBuilder: (context, error, stackTrace) => ColoredBox(
                  color: const Color(0xFF211B35),
                  child: _fallback(),
                ),
              ),
      ),
    );
  }

  Widget _fallback() {
    final safeInitials = String.fromCharCodes(initials.runes);
    if (safeInitials == '?') {
      return Center(
        child: Icon(Icons.person_rounded, color: GCApp.lilac, size: size * .52),
      );
    }
    return Center(
      child: Text(
        safeInitials,
        style: TextStyle(
          color: GCApp.lilac,
          fontSize: size * .29,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  StreamSubscription<AuthState>? _authSubscription;
  _GateStage _stage = _GateStage.signedOut;
  String? _userId;
  String _email = '';
  GCProfile? _profile;
  String _errorMessage = '';
  int _loadId = 0;
  String? _mfaFactorId;
  String? _mfaError;
  bool _mfaBusy = false;

  @override
  void initState() {
    super.initState();

    if (!GCBackend.isReady) {
      _stage = _GateStage.configError;
      _errorMessage =
          GCBackend.initError ?? 'The GC backend could not be started.';
      return;
    }

    _authSubscription = GCBackend.authChanges.listen(
      _onAuthChanged,
      onError: _onAuthStreamError,
    );

    // Supabase.initialize() (awaited in main) has already restored a saved
    // session, and its "initial session" event was sent before this widget
    // existed, so read the current user directly.
    final user = GCBackend.currentUser;
    if (user != null) {
      _userId = user.id;
      _email = user.email ?? '';
      _stage = _GateStage.loading;
      unawaited(_checkMfaThenLoadProfile(user.id));
    }
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    super.dispose();
  }

  void _onAuthStreamError(Object error, StackTrace stackTrace) {
    // Background failures such as a token refresh while offline. Anything the
    // user is waiting on reports its own error, so only log here.
    debugPrint('GC: auth stream error: $error');
  }

  void _onAuthChanged(AuthState data) {
    if (!mounted) return;
    final user = data.session?.user;

    // Same user as before (token refresh, user updated, repeated sign-in
    // event): keep the current screen.
    if (user?.id == _userId) {
      final newEmail = user?.email;
      if (newEmail != null && newEmail != _email) {
        setState(() => _email = newEmail);
      }
      return;
    }

    _userId = user?.id;
    _loadId++; // ignore any profile load that is still in flight

    if (user == null) {
      // Signed out (or the session ended): close screens and dialogs that were
      // opened on top of the previous user's Home.
      Navigator.of(context).popUntil((route) => route.isFirst);
      setState(() {
        _profile = null;
        _email = '';
        _stage = _GateStage.signedOut;
      });
      return;
    }

    setState(() {
      _profile = null;
      _email = user.email ?? '';
      _mfaFactorId = null;
      _mfaError = null;
      _stage = _GateStage.loading;
    });
    unawaited(_checkMfaThenLoadProfile(user.id));
  }

  Future<void> _loadProfile(String userId) async {
    final loadId = ++_loadId;
    GCProfile? cached;
    try {
      cached = await GCBackend.fetchCachedProfileForStartup(userId);
      if (!mounted || loadId != _loadId) return;
      if (cached != null) {
        // Use the last known account immediately while the server refreshes.
        setState(() {
          _profile = cached;
          _stage = _GateStage.ready;
        });
      }

      final profile = await GCBackend.fetchProfile(userId)
          .timeout(const Duration(seconds: 8));
      if (!mounted || loadId != _loadId) return;
      setState(() {
        _profile = profile;
        _stage = profile == null ? _GateStage.needsProfile : _GateStage.ready;
      });
    } catch (error) {
      if (!mounted || loadId != _loadId || cached != null) return;
      setState(() {
        _errorMessage = error is GCException
            ? error.message
            : 'GC could not reach the server. Check your connection and try again.';
        _stage = _GateStage.loadError;
      });
    }
  }

  void _retryLoad() {
    final userId = _userId;
    if (userId == null) return;
    setState(() => _stage = _GateStage.loading);
    unawaited(_checkMfaThenLoadProfile(userId));
  }

  Future<void> _checkMfaThenLoadProfile(String userId) async {
    final checkId = ++_loadId;
    try {
      final needsSecondFactor =
          GCBackend.currentAuthenticatorLevel != AuthenticatorAssuranceLevels.aal2 &&
          GCBackend.nextAuthenticatorLevel == AuthenticatorAssuranceLevels.aal2;

      if (needsSecondFactor) {
        final factors = await GCBackend.listVerifiedTotpFactors();
        if (!mounted || checkId != _loadId) return;
        if (factors.isEmpty) {
          setState(() {
            _errorMessage = 'This account has two-step verification enabled, but no verified authenticator factor is available. Contact GC support before signing in.';
            _stage = _GateStage.loadError;
          });
          return;
        }
        setState(() {
          _mfaFactorId = factors.first['id'];
          _mfaError = null;
          _mfaBusy = false;
          _stage = _GateStage.needsMfa;
        });
        return;
      }

      if (!mounted || checkId != _loadId) return;
      await _loadProfile(userId);
    } catch (error) {
      if (!mounted || checkId != _loadId) return;
      setState(() {
        _errorMessage = 'GC could not verify your account security status. Check your connection and retry. $error';
        _stage = _GateStage.loadError;
      });
    }
  }

  Future<void> _verifySignInMfa(String code) async {
    final userId = _userId;
    final factorId = _mfaFactorId;
    if (_mfaBusy || userId == null || factorId == null) return;

    setState(() { _mfaBusy = true; _mfaError = null; });
    try {
      await GCBackend.verifyTotpFactor(factorId: factorId, code: code);
      if (!mounted) return;
      setState(() {
        _mfaBusy = false;
        _mfaFactorId = null;
        _mfaError = null;
        _stage = _GateStage.loading;
      });
      unawaited(_loadProfile(userId));
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _mfaBusy = false;
        _mfaError = 'That code could not be verified. Check the latest code in your authenticator app and try again.';
      });
    }
  }

  void _onProfileCreated(GCProfile profile) {
    unawaited(GCBackend.cacheProfileForOffline(profile));
    setState(() {
      _profile = profile;
      _stage = _GateStage.ready;
    });
  }

  void _onProfileChanged(GCProfile profile) {
    unawaited(GCBackend.cacheProfileForOffline(profile));
    setState(() => _profile = profile);
  }

  @override
  Widget build(BuildContext context) {
    final Widget page = switch (_stage) {
      _GateStage.configError => _GateMessagePage(
          icon: Icons.settings_suggest_outlined,
          title: 'GC can’t start yet',
          message: _errorMessage,
        ),
      _GateStage.signedOut => const AuthFlowPage(),
      _GateStage.loading => const _GateMessagePage(
          busy: true,
          title: 'Getting GC ready…',
          message: '',
        ),
      _GateStage.loadError => _GateMessagePage(
          icon: Icons.cloud_off_rounded,
          title: 'Couldn’t load your profile',
          message: _errorMessage,
          actions: [
            _gcPrimaryButton(label: 'Try again', onPressed: _retryLoad),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => _gcSignOut(context),
              child: const Text('Log out'),
            ),
          ],
        ),
      _GateStage.needsMfa => _GCMfaChallengePage(
          busy: _mfaBusy,
          errorText: _mfaError,
          onVerify: _verifySignInMfa,
          onUseAnotherAccount: () => _gcSignOut(context),
        ),
      _GateStage.needsProfile => ProfileSetupPage(
          userId: _userId ?? '',
          email: _email,
          onCreated: _onProfileCreated,
        ),
      _GateStage.ready => HomePage(
          profile: _profile!,
          email: _email,
          onProfileChanged: _onProfileChanged,
        ),
    };

    // Same fade + slight upward slide GC used when moving into Home.
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 420),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.025),
            end: Offset.zero,
          ).animate(animation),
          child: child,
        ),
      ),
      child: KeyedSubtree(key: ValueKey<_GateStage>(_stage), child: page),
    );
  }
}

class _GCMfaChallengePage extends StatefulWidget {
  final bool busy;
  final String? errorText;
  final ValueChanged<String> onVerify;
  final VoidCallback onUseAnotherAccount;

  const _GCMfaChallengePage({
    required this.busy,
    required this.errorText,
    required this.onVerify,
    required this.onUseAnotherAccount,
  });

  @override
  State<_GCMfaChallengePage> createState() => _GCMfaChallengePageState();
}

class _GCMfaChallengePageState extends State<_GCMfaChallengePage> {
  final codeController = TextEditingController();

  @override
  void dispose() {
    codeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: GCApp.background,
    body: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(26, 28, 26, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Center(child: _GCTransparentLogo(size: 76)),
              const SizedBox(height: 30),
              const Icon(Icons.phonelink_lock_rounded, color: GCApp.lilac, size: 42),
              const SizedBox(height: 20),
              const Text(
                'Verify it’s you',
                style: TextStyle(fontSize: 32, height: 1.1, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 10),
              const Text(
                'Enter the six-digit code from your authenticator app. GC will keep this sign-in screen open while you verify.',
                style: TextStyle(color: Colors.white60, height: 1.5, fontSize: 13),
              ),
              const SizedBox(height: 24),
              TextField(
                controller: codeController,
                enabled: !widget.busy,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.oneTimeCode],
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(6),
                ],
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 25, letterSpacing: 9, fontWeight: FontWeight.w800),
                decoration: const InputDecoration(
                  labelText: 'Authenticator code',
                  hintText: '000000',
                ),
                onSubmitted: (_) {
                  final code = codeController.text.trim();
                  if (code.length == 6 && !widget.busy) widget.onVerify(code);
                },
              ),
              if (widget.errorText != null) ...[
                const SizedBox(height: 13),
                _GCBanner(text: widget.errorText!, isError: true),
              ],
              const SizedBox(height: 20),
              _gcPrimaryButton(
                label: 'Verify and continue',
                onPressed: () => widget.onVerify(codeController.text.trim()),
                busy: widget.busy,
              ),
              const SizedBox(height: 8),
              Center(
                child: TextButton(
                  onPressed: widget.busy ? null : widget.onUseAnotherAccount,
                  child: const Text('Use another account'),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Signs out of Supabase. The screen changes through the auth stream.
Future<void> _gcSignOut(BuildContext context) async {
  final messenger = ScaffoldMessenger.of(context);
  try {
    await GCBackend.signOut();
  } on GCException catch (error) {
    // The saved session is cleared before the server is contacted, so an error
    // only matters if we are somehow still signed in.
    if (GCBackend.currentUser != null) {
      messenger.showSnackBar(SnackBar(content: Text(error.message)));
    }
  }
}

class _GateMessagePage extends StatelessWidget {
  final IconData? icon;
  final String title;
  final String message;
  final bool busy;
  final List<Widget> actions;

  const _GateMessagePage({
    this.icon,
    required this.title,
    required this.message,
    this.busy = false,
    this.actions = const [],
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: GCApp.background,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const _GCTransparentLogo(size: 86),
                const SizedBox(height: 28),
                if (busy)
                  const SizedBox(
                    width: 28,
                    height: 28,
                    child: GCLoadingMark(size: 28, color: GCApp.lilac),
                  )
                else if (icon != null)
                  Icon(icon, color: GCApp.lilac, size: 40),
                const SizedBox(height: 18),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w700),
                ),
                if (message.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(
                    message,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white60, height: 1.5),
                  ),
                ],
                if (actions.isNotEmpty) ...[
                  const SizedBox(height: 26),
                  ...actions,
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ----------------------------------------------------- shared auth widgets ----

/// The glow, GC wordmark and progress bar that frame every sign-in screen.
class _AuthScaffold extends StatelessWidget {
  final int step; // 0..2, how much of the progress bar is lit
  final VoidCallback? onBack;
  final Key bodyKey;
  final Widget child;

  const _AuthScaffold({
    required this.step,
    required this.bodyKey,
    required this.child,
    this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: GCApp.background,
      body: Stack(
        children: [
          Positioned(
            top: -120,
            right: -100,
            child: Container(
              width: 310,
              height: 310,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: GCApp.primary.withValues(alpha: 0.12),
                boxShadow: [
                  BoxShadow(
                    color: GCApp.primary.withValues(alpha: 0.12),
                    blurRadius: 100,
                    spreadRadius: 35,
                  ),
                ],
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 12, 18, 0),
                  child: Row(
                    children: [
                      if (onBack != null)
                        IconButton(
                          onPressed: onBack,
                          icon: const Icon(Icons.arrow_back_rounded),
                          color: Colors.white70,
                        )
                      else
                        const SizedBox(width: 48),
                      const Spacer(),
                      const _GCTransparentLogo(size: 40),
                      const Spacer(),
                      const SizedBox(width: 48),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(28, 18, 28, 0),
                  child: Row(
                    children: List.generate(3, (index) {
                      final active = index <= step;
                      return Expanded(
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 260),
                          height: 3,
                          margin: EdgeInsets.only(right: index == 2 ? 0 : 7),
                          decoration: BoxDecoration(
                            color: active ? GCApp.lilac : Colors.white12,
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      );
                    }),
                  ),
                ),
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 320),
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeInCubic,
                    transitionBuilder: (child, animation) {
                      final slide = Tween<Offset>(
                        begin: const Offset(0.035, 0),
                        end: Offset.zero,
                      ).animate(animation);
                      return FadeTransition(
                        opacity: animation,
                        child: SlideTransition(position: slide, child: child),
                      );
                    },
                    child: KeyedSubtree(key: bodyKey, child: child),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

Widget _gcField({
  required TextEditingController controller,
  required String label,
  required String hint,
  bool obscure = false,
  bool enabled = true,
  String? prefix,
  TextInputType? keyboardType,
  TextInputAction textInputAction = TextInputAction.next,
  Iterable<String>? autofillHints,
  ValueChanged<String>? onSubmitted,
}) {
  return TextField(
    controller: controller,
    enabled: enabled,
    obscureText: obscure,
    autocorrect: false,
    enableSuggestions: !obscure,
    keyboardType: keyboardType,
    textInputAction: textInputAction,
    autofillHints: autofillHints,
    onSubmitted: onSubmitted,
    style: const TextStyle(color: Colors.white, fontSize: 14),
    decoration: InputDecoration(
      labelText: label,
      hintText: hint,
      prefixText: prefix,
      filled: true,
      fillColor: GCApp.surface,
      labelStyle: const TextStyle(color: Colors.white60),
      hintStyle: const TextStyle(color: Colors.white30, fontSize: 13),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.06)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: const BorderSide(color: GCApp.lilac, width: 1.2),
      ),
    ),
  );
}

/// The purple primary button. While [busy] it shows a spinner and ignores taps,
/// which is what stops a request being submitted twice.
Widget _gcPrimaryButton({
  required String label,
  required VoidCallback onPressed,
  bool busy = false,
}) {
  return SizedBox(
    width: double.infinity,
    height: 54,
    child: FilledButton(
      onPressed: busy ? null : onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: GCApp.primary,
        foregroundColor: Colors.white,
        disabledBackgroundColor: GCApp.primary.withValues(alpha: 0.6),
        disabledForegroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      child: busy
          ? const SizedBox(
              width: 22,
              height: 22,
              child: GCLoadingMark(size: 22, color: Colors.white),
            )
          : Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
    ),
  );
}

const Color _gcErrorColor = Color(0xFFFF8A9A);

/// Inline message box in the style of the existing info panels.
class _GCBanner extends StatelessWidget {
  final String text;
  final bool isError;

  const _GCBanner({required this.text, this.isError = false});

  @override
  Widget build(BuildContext context) {
    final accent = isError ? _gcErrorColor : GCApp.primary;
    return Semantics(
      liveRegion: isError,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: accent.withValues(alpha: 0.09),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: accent.withValues(alpha: isError ? 0.4 : 0.22)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              isError ? Icons.error_outline_rounded : Icons.info_outline_rounded,
              color: isError ? _gcErrorColor : GCApp.lilac,
              size: 18,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                text,
                style: TextStyle(
                  color: isError ? Colors.white : Colors.white60,
                  fontSize: 12.5,
                  height: 1.45,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ----------------------------------------------------------- sign in / up ----

enum _AuthStep { welcome, credentials, verify }

class AuthFlowPage extends StatefulWidget {
  const AuthFlowPage({super.key});

  @override
  State<AuthFlowPage> createState() => _AuthFlowPageState();
}

class _AuthFlowPageState extends State<AuthFlowPage> {
  _AuthStep step = _AuthStep.welcome;
  bool creating = true; // true: create account, false: sign in
  bool busy = false;
  String? errorText;
  GCErrorKind? errorKind;
  String? noticeText;
  String confirmationEmail = '';

  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final TextEditingController confirmPasswordController = TextEditingController();

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    confirmPasswordController.dispose();
    super.dispose();
  }

  void _clearMessages() {
    errorText = null;
    errorKind = null;
    noticeText = null;
  }

  void _clearPasswords() {
    passwordController.clear();
    confirmPasswordController.clear();
  }

  void openCredentials({required bool create}) {
    setState(() {
      creating = create;
      step = _AuthStep.credentials;
      _clearMessages();
    });
  }

  void toggleMode() {
    if (busy) return;
    _clearPasswords();
    setState(() {
      creating = !creating;
      _clearMessages();
    });
  }

  void continueToSignIn() {
    _clearPasswords();
    setState(() {
      creating = false;
      step = _AuthStep.credentials;
      _clearMessages();
    });
  }

  void goBack() {
    if (busy || step == _AuthStep.welcome) return;
    FocusScope.of(context).unfocus();
    _clearPasswords();
    setState(() {
      step = step == _AuthStep.verify ? _AuthStep.credentials : _AuthStep.welcome;
      _clearMessages();
    });
  }

  Future<void> submit() async {
    if (busy) return;

    final rawIdentifier = emailController.text.trim();
    final email = GCValidators.normalizeEmail(rawIdentifier);
    final username = GCValidators.normalizeUsername(rawIdentifier);
    final usingEmail = rawIdentifier.contains('@');
    final password = passwordController.text;

    final usernameProblem = GCValidators.username(username);
    final identityProblem = creating || usingEmail
        ? GCValidators.email(email)
        : (usernameProblem != null &&
                usernameProblem.startsWith('Use only letters')
            ? GCValidators.email(email)
            : usernameProblem);
    final problem = identityProblem ??
        (creating
            ? GCValidators.newPassword(password)
            : GCValidators.existingPassword(password)) ??
        (creating
            ? GCValidators.confirmPassword(password, confirmPasswordController.text)
            : null);
    if (problem != null) {
      setState(() {
        _clearMessages();
        errorText = problem;
      });
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() {
      busy = true;
      _clearMessages();
    });

    try {
      if (creating) {
        final signedIn = await GCBackend.signUp(email: email, password: password);
        if (!mounted) return;
        if (!signedIn) {
          // Email confirmation is enabled in Supabase: no session yet.
          _clearPasswords();
          setState(() {
            confirmationEmail = email;
            step = _AuthStep.verify;
          });
        }
        // If signedIn is true, AuthGate reacts to the auth stream and moves on.
      } else if (usingEmail) {
        await GCBackend.signIn(email: email, password: password);
      } else {
        await GCBackend.signInWithUsername(username: username, password: password);
      }
    } on GCException catch (error) {
      if (!mounted) return;
      setState(() {
        errorText = error.message;
        errorKind = error.kind;
      });
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> resendConfirmation(String rawEmail) async {
    if (busy) return;
    final email = GCValidators.normalizeEmail(rawEmail);
    final problem = GCValidators.email(email);
    if (problem != null) {
      setState(() {
        _clearMessages();
        errorText = problem;
      });
      return;
    }

    setState(() {
      busy = true;
      _clearMessages();
    });
    try {
      await GCBackend.resendConfirmation(email);
      if (!mounted) return;
      setState(() {
        confirmationEmail = email;
        step = _AuthStep.verify;
        noticeText = 'We sent a new confirmation email to $email.';
      });
    } on GCException catch (error) {
      if (!mounted) return;
      setState(() {
        errorText = error.message;
        errorKind = error.kind;
      });
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return _AuthScaffold(
      step: step == _AuthStep.welcome ? 0 : 1,
      onBack: step == _AuthStep.welcome ? null : goBack,
      bodyKey: ValueKey<String>('${step.name}-$creating'),
      child: switch (step) {
        _AuthStep.welcome => _buildWelcome(),
        _AuthStep.credentials => _buildCredentials(),
        _AuthStep.verify => _buildVerify(),
      },
    );
  }

  Widget _buildWelcome() {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(28, 34, 28, 30),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 26),
          Container(
            width: 68,
            height: 68,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(23),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFFB783FF), Color(0xFF6030C5)],
              ),
              boxShadow: [
                BoxShadow(
                  color: GCApp.primary.withValues(alpha: 0.32),
                  blurRadius: 28,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: const Icon(Icons.bubble_chart_rounded, color: Colors.white, size: 34),
          ),
          const SizedBox(height: 34),
          const Text(
            'Your people.\nYour place.',
            style: TextStyle(
              fontSize: 38,
              height: 1.08,
              letterSpacing: -1.4,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'A space for conversations, creativity and the moments in between.',
            style: TextStyle(color: Colors.white60, fontSize: 15, height: 1.55),
          ),
          const SizedBox(height: 34),
          _gcPrimaryButton(
            label: 'Create account',
            onPressed: () => openCredentials(create: true),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 54,
            child: OutlinedButton(
              onPressed: () => openCredentials(create: false),
              style: OutlinedButton.styleFrom(
                foregroundColor: GCApp.lilac,
                side: BorderSide(color: GCApp.lilac.withValues(alpha: 0.45)),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              child: const Text('Sign in', style: TextStyle(fontWeight: FontWeight.w700)),
            ),
          ),
          const SizedBox(height: 22),
          Row(
            children: [
              Expanded(child: Divider(color: Colors.white.withValues(alpha: 0.1))),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 12),
                child: Text('or', style: TextStyle(color: Colors.white38, fontSize: 12)),
              ),
              Expanded(child: Divider(color: Colors.white.withValues(alpha: 0.1))),
            ],
          ),
          const SizedBox(height: 22),
          // Google OAuth is a separate feature and is NOT implemented yet, so
          // this button is disabled instead of pretending to work.
          SizedBox(
            width: double.infinity,
            height: 56,
            child: FilledButton.icon(
              onPressed: null,
              icon: const Icon(Icons.g_mobiledata_rounded, size: 28),
              label: const Text(
                'Continue with Google',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
              style: FilledButton.styleFrom(
                disabledBackgroundColor: Colors.white.withValues(alpha: 0.08),
                disabledForegroundColor: Colors.white38,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(17)),
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Center(
            child: Text(
              'Google sign-in isn’t available yet. Use email and password.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white38, fontSize: 11),
            ),
          ),
          const SizedBox(height: 28),
          const Center(
            child: Text(
              'By continuing, you agree to use GC respectfully.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white30, fontSize: 11),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCredentials() {
    final showSignInInstead = creating && errorKind == GCErrorKind.emailExists;
    final showResend = !creating && errorKind == GCErrorKind.emailNotConfirmed;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(26, 32, 26, 30),
      child: AutofillGroup(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 18),
            Icon(
              creating ? Icons.lock_outline_rounded : Icons.login_rounded,
              color: GCApp.lilac,
              size: 42,
            ),
            const SizedBox(height: 26),
            Text(
              creating ? 'Create your\nGC account' : 'Welcome\nback',
              style: const TextStyle(
                fontSize: 34,
                height: 1.1,
                fontWeight: FontWeight.w800,
                letterSpacing: -1,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              creating
                  ? 'Use your email and a password that is only for GC.'
                  : 'Sign in with your email or GC username and password.',
              style: const TextStyle(color: Colors.white60, height: 1.5),
            ),
            const SizedBox(height: 26),
            _gcField(
              controller: emailController,
              label: creating ? 'Email' : 'Email or username',
              hint: creating ? 'you@example.com' : 'email address or @username',
              enabled: !busy,
              keyboardType: creating ? TextInputType.emailAddress : TextInputType.text,
              autofillHints: creating
                  ? const [AutofillHints.email]
                  : const [AutofillHints.username, AutofillHints.email],
            ),
            const SizedBox(height: 16),
            _gcField(
              controller: passwordController,
              label: creating ? 'Create password' : 'Password',
              hint: creating ? 'At least 8 characters' : 'Your GC password',
              obscure: true,
              enabled: !busy,
              textInputAction: creating ? TextInputAction.next : TextInputAction.done,
              autofillHints: [
                creating ? AutofillHints.newPassword : AutofillHints.password,
              ],
              onSubmitted: creating ? null : (_) => submit(),
            ),
            if (creating) ...[
              const SizedBox(height: 16),
              _gcField(
                controller: confirmPasswordController,
                label: 'Confirm password',
                hint: 'Enter it again',
                obscure: true,
                enabled: !busy,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.newPassword],
                onSubmitted: (_) => submit(),
              ),
            ],
            const SizedBox(height: 18),
            if (errorText != null) ...[
              _GCBanner(text: errorText!, isError: true),
              const SizedBox(height: 6),
            ],
            if (showSignInInstead)
              TextButton(
                onPressed: busy ? null : toggleMode,
                child: const Text('Sign in instead'),
              ),
            if (showResend)
              TextButton(
                onPressed: busy ? null : () => resendConfirmation(emailController.text),
                child: const Text('Resend confirmation email'),
              ),
            const SizedBox(height: 6),
            const _GCBanner(
              text: 'Your password is sent securely to Supabase Auth over HTTPS. '
                  'GC never stores it on your device.',
            ),
            const SizedBox(height: 28),
            _gcPrimaryButton(
              label: creating ? 'Create account' : 'Sign in',
              onPressed: submit,
              busy: busy,
            ),
            const SizedBox(height: 14),
            Center(
              child: TextButton(
                onPressed: busy ? null : toggleMode,
                child: Text(
                  creating ? 'Already have an account? Sign in' : 'New to GC? Create an account',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildVerify() {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(26, 32, 26, 30),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 18),
          const Icon(Icons.mark_email_unread_outlined, color: GCApp.lilac, size: 42),
          const SizedBox(height: 26),
          const Text(
            'Check your\ninbox',
            style: TextStyle(
              fontSize: 34,
              height: 1.1,
              fontWeight: FontWeight.w800,
              letterSpacing: -1,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            confirmationEmail,
            style: const TextStyle(
              color: GCApp.lilac,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'We sent a confirmation link to this address. Open it, then come '
            'back here and sign in. It can take a minute to arrive, and it may '
            'land in your spam folder.',
            style: TextStyle(color: Colors.white60, height: 1.5),
          ),
          const SizedBox(height: 22),
          if (noticeText != null) ...[
            _GCBanner(text: noticeText!),
            const SizedBox(height: 10),
          ],
          if (errorText != null) ...[
            _GCBanner(text: errorText!, isError: true),
            const SizedBox(height: 10),
          ],
          const SizedBox(height: 8),
          _gcPrimaryButton(
            label: 'I’ve confirmed — sign in',
            onPressed: continueToSignIn,
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: OutlinedButton(
              onPressed: busy ? null : () => resendConfirmation(confirmationEmail),
              style: OutlinedButton.styleFrom(
                foregroundColor: GCApp.lilac,
                side: BorderSide(color: GCApp.lilac.withValues(alpha: 0.45)),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              child: busy
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: GCLoadingMark(size: 20, color: GCApp.lilac),
                    )
                  : const Text('Resend confirmation email'),
            ),
          ),
        ],
      ),
    );
  }
}

// ------------------------------------------------------------ first profile ----

/// Shown once after the first sign-in, when the account has no profile yet.
class ProfileSetupPage extends StatefulWidget {
  final String userId;
  final String email;
  final ValueChanged<GCProfile> onCreated;

  const ProfileSetupPage({
    super.key,
    required this.userId,
    required this.email,
    required this.onCreated,
  });

  @override
  State<ProfileSetupPage> createState() => _ProfileSetupPageState();
}

class _ProfileSetupPageState extends State<ProfileSetupPage> {
  final TextEditingController nameController = TextEditingController();
  final TextEditingController usernameController = TextEditingController();
  bool busy = false;
  String? errorText;

  @override
  void dispose() {
    nameController.dispose();
    usernameController.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (busy) return;

    final name = nameController.text.trim();
    final username = GCValidators.normalizeUsername(usernameController.text);
    final problem = GCValidators.fullName(name) ?? GCValidators.username(username);
    if (problem != null) {
      setState(() => errorText = problem);
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() {
      busy = true;
      errorText = null;
    });

    try {
      final profile = await GCBackend.createProfile(
        userId: widget.userId,
        username: username,
        fullName: name,
      );
      if (!mounted) return;
      widget.onCreated(profile);
    } on GCException catch (error) {
      if (!mounted) return;
      setState(() => errorText = error.message);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return _AuthScaffold(
      step: 2,
      bodyKey: const ValueKey<String>('profile-setup'),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(26, 32, 26, 30),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 18),
            const Icon(Icons.person_add_alt_1_rounded, color: GCApp.lilac, size: 42),
            const SizedBox(height: 26),
            const Text(
              'Make GC\nfeel like you.',
              style: TextStyle(
                fontSize: 34,
                height: 1.1,
                fontWeight: FontWeight.w800,
                letterSpacing: -1,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Set up the basics. You can edit your profile later.',
              style: TextStyle(color: Colors.white60, height: 1.5),
            ),
            const SizedBox(height: 28),
            _gcField(
              controller: nameController,
              label: 'Display name',
              hint: 'How people will see you',
              enabled: !busy,
            ),
            const SizedBox(height: 16),
            _gcField(
              controller: usernameController,
              label: 'Username',
              hint: 'Choose a unique username',
              prefix: '@',
              enabled: !busy,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => submit(),
            ),
            const SizedBox(height: 18),
            if (errorText != null) ...[
              _GCBanner(text: errorText!, isError: true),
              const SizedBox(height: 12),
            ],
            Container(
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                color: GCApp.surface,
                borderRadius: BorderRadius.circular(15),
                border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
              ),
              child: const Row(
                children: [
                  Icon(Icons.alternate_email_rounded, color: GCApp.lilac),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Your username helps friends find you on GC. Use 3–24 '
                      'letters, numbers, dots or underscores.',
                      style: TextStyle(color: Colors.white60, fontSize: 12, height: 1.4),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),
            _gcPrimaryButton(
              label: 'Create my GC profile',
              onPressed: submit,
              busy: busy,
            ),
            const SizedBox(height: 12),
            const Center(
              child: Text(
                'You can add a bio later from Edit profile.',
                style: TextStyle(color: Colors.white38, fontSize: 11),
              ),
            ),
            const SizedBox(height: 8),
            Center(
              child: TextButton(
                onPressed: busy ? null : () => _gcSignOut(context),
                child: Text(
                  widget.email.isEmpty ? 'Log out' : 'Signed in as ${widget.email} · Log out',
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class HomePage extends StatefulWidget {
  final GCProfile profile;
  final String email;
  final ValueChanged<GCProfile> onProfileChanged;

  const HomePage({
    super.key,
    required this.profile,
    required this.email,
    required this.onProfileChanged,
  });

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int selectedIndex = 1;
  int chatsRefreshVersion = 0;
  StreamSubscription<Uri>? _shareLinkSubscription;
  String? _lastHandledShareLink;

  final List<Map<String, dynamic>> chats = const [];

  @override
  void initState() {
    super.initState();
    _shareLinkSubscription = GCAppLinkService.stream.listen(_handleShareLink);
    final pending = GCAppLinkService.takePending();
    if (pending != null) _handleShareLink(pending);
  }

  void _handleShareLink(Uri uri) {
    if (uri.scheme != 'gc' || uri.host != 'share') return;
    if (_lastHandledShareLink == uri.toString()) return;
    _lastHandledShareLink = uri.toString();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(GCShareLinkRouter.open(
        context,
        uri,
        onOpenProfile: openPublicProfile,
      ));
    });
  }

  @override
  void dispose() {
    _shareLinkSubscription?.cancel();
    super.dispose();
  }

  void openChat(Map<String, dynamic> chat) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => ConversationPage(chat: chat)))
        .then((_) { if (mounted) setState(() {}); });
  }

  void openFriends() {
    Navigator.push(context, MaterialPageRoute(builder: (_) => const GCFriendRequestsPage()));
  }

  void openUserSearch() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => UserSearchPage(currentUserId: widget.profile.id),
      ),
    );
  }

  void openPublicProfile(GCProfile profile) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PublicProfilePage(username: profile.username),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      GCChatsPage(key: ValueKey(chatsRefreshVersion), currentUserId: widget.profile.id, onOpenSearch: openUserSearch, onOpenProfile: openPublicProfile),
      HomeFeedPage(
        firstName: widget.profile.firstName,
        currentUserId: widget.profile.id,
        onOpenFriends: openFriends,
        onOpenUserSearch: openUserSearch,
        isActive: selectedIndex == 1,
      ),
      const DropPage(),
      GCContentPage(
        currentUserId: widget.profile.id,
        profile: widget.profile,
        onProfileChanged: widget.onProfileChanged,
        onSignOut: () => _gcSignOut(context),
        isActive: selectedIndex == 3,
      ),
      ProfilePage(
        profile: widget.profile,
        email: widget.email,
        onProfileChanged: widget.onProfileChanged,
      ),
    ];

    return Scaffold(
      backgroundColor: GCApp.background,
      body: IndexedStack(index: selectedIndex, children: pages),
      bottomNavigationBar: NavigationBar(
        height: 72,
        backgroundColor: const Color(0xFF080914),
        indicatorColor: GCApp.primary.withValues(alpha: 0.16),
        selectedIndex: selectedIndex,
        onDestinationSelected: (index) => setState(() {
          selectedIndex = index;
          if (index == 0) chatsRefreshVersion++;
        }),
        destinations: [
          const NavigationDestination(icon: Icon(Icons.chat_bubble_outline), selectedIcon: Icon(Icons.chat_bubble, color: GCApp.lilac), label: 'Chats'),
          const NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home_rounded, color: GCApp.lilac), label: 'Home'),
          NavigationDestination(
            icon: Container(width: 48, height: 48, decoration: BoxDecoration(
              shape: BoxShape.circle, gradient: const LinearGradient(colors: [Color(0xFF9B63F5), Color(0xFF5427B8)]),
              boxShadow: [BoxShadow(color: GCApp.primary.withValues(alpha: 0.45), blurRadius: 18)]),
              child: const Icon(Icons.auto_awesome, color: Colors.white, size: 25)),
            selectedIcon: Container(width: 50, height: 50, decoration: BoxDecoration(
              shape: BoxShape.circle, border: Border.all(color: GCApp.lilac, width: 2),
              gradient: const LinearGradient(colors: [Color(0xFFAD76FF), Color(0xFF6333C9)]),
              boxShadow: [BoxShadow(color: GCApp.primary.withValues(alpha: 0.55), blurRadius: 20)]),
              child: const Icon(Icons.auto_awesome, color: Colors.white, size: 26)), label: 'Drop'),
          const NavigationDestination(icon: Icon(Icons.play_circle_outline), selectedIcon: Icon(Icons.play_circle_fill, color: GCApp.lilac), label: 'Content'),
          const NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person, color: GCApp.lilac), label: 'Profile'),
        ],
      ),
    );
  }
}

class HomeFeedPage extends StatefulWidget {
  final String firstName;
  final String currentUserId;
  final VoidCallback onOpenFriends;
  final VoidCallback onOpenUserSearch;
  final bool isActive;
  const HomeFeedPage({
    super.key,
    required this.firstName,
    required this.currentUserId,
    required this.onOpenFriends,
    required this.onOpenUserSearch,
    this.isActive = true,
  });

  @override
  State<HomeFeedPage> createState() => _HomeFeedPageState();
}

class _HomeFeedPageState extends State<HomeFeedPage> with WidgetsBindingObserver {
  final Map<int, List<Map<String, String>>> postComments = {};
  StreamSubscription<List<Map<String, dynamic>>>? _notificationSubscription;
  bool _hasUnreadNotifications = false;
  DateTime _localNow = DateTime.now();
  Timer? _hourlyThoughtTimer;

  static const List<String> _hourlyThoughts = [
    'Better days. Same chaos. New hour.',
    'A little progress still counts.',
    'Keep the good weird. Drop the extra noise.',
    'One thing at a time is still a plan.',
    'Make room for the things that matter.',
    'Small wins deserve their own moment.',
    'A fresh hour. A softer reset.',
    'Stay curious. Stay kind. Keep moving.',
    'Not every plot twist needs a reaction.',
    'Give the next thing a fair chance.',
    'Less rushing. More living.',
    'Keep your pace. It is yours.',
    'Somewhere in the chaos, there is a bright bit.',
    'Start small. Let the rest unfold.',
    'You can change the mood of the next hour.',
    'A quiet win is still a win.',
    'Leave a little space for surprise.',
    'Do the next good thing.',
    'The day can turn around in small ways.',
    'More moments. Fewer expectations.',
    'Keep what feels real. Let the rest pass.',
    'A new hour does not need a perfect plan.',
    'Find one thing worth smiling about.',
    'Same universe. Slightly different energy.',
  ];

  String get _timeGreeting {
    final hour = _localNow.hour;
    if (hour >= 5 && hour < 12) return 'morning';
    if (hour >= 12 && hour < 17) return 'afternoon';
    if (hour >= 17 && hour < 21) return 'evening';
    return 'night';
  }

  String get _hourlyThought => _hourlyThoughts[_localNow.hour];

  void _scheduleHourlyThoughtRefresh() {
    _hourlyThoughtTimer?.cancel();
    final now = DateTime.now();
    final nextHour = DateTime(now.year, now.month, now.day, now.hour + 1);
    final delay = nextHour.difference(now);
    _hourlyThoughtTimer = Timer(
      delay.isNegative || delay == Duration.zero
          ? const Duration(seconds: 1)
          : delay + const Duration(milliseconds: 80),
      () {
        if (!mounted) return;
        setState(() => _localNow = DateTime.now());
        _scheduleHourlyThoughtRefresh();
      },
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      if (mounted) setState(() => _localNow = DateTime.now());
      _scheduleHourlyThoughtRefresh();
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _scheduleHourlyThoughtRefresh();

    // HomeFeedPage is also exercised directly by widget tests and can be
    // embedded before the app-level Supabase initialization. Do not touch
    // Supabase until GCBackend has completed initialization.
    if (!GCBackend.isReady) return;

    unawaited(_refreshUnreadNotifications());
    _notificationSubscription = GCContentNotificationsBackend.watchForCurrentUser().listen((rows) {
      if (!mounted) return;
      setState(() => _hasUnreadNotifications = rows.any((row) => row['read_at'] == null));
    }, onError: (_) {});
  }

  Future<void> _refreshUnreadNotifications() async {
    if (!GCBackend.isReady) return;
    try {
      final rows = await GCContentNotificationsBackend.fetchLatest();
      if (mounted) setState(() => _hasUnreadNotifications = rows.any((item) => !item.isRead));
    } catch (_) {}
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _hourlyThoughtTimer?.cancel();
    _notificationSubscription?.cancel();
    super.dispose();
  }

  Future<void> openNotifications() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => const GCNotificationsPage()),
    );
    if (!mounted) return;
    try {
      final rows = await GCContentNotificationsBackend.fetchLatest();
      if (mounted) setState(() => _hasUnreadNotifications = rows.any((item) => !item.isRead));
    } catch (_) {}
  }
  Future<void> openComments(int id, String postName) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => _CommentsSheet(
          postName: postName,
          initialComments: List<Map<String, String>>.from(postComments[id] ?? const []),
          onCommentsChanged: (comments) {
            if (mounted) setState(() => postComments[id] = comments);
          },
        ),
      ),
    );
  }

  void sharePost(String name, String message) {
    Clipboard.setData(ClipboardData(text: '$name on GC: $message'));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Post text copied. You can share it anywhere.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: NestedScrollView(
        headerSliverBuilder: (context, innerBoxIsScrolled) => [
          SliverAppBar(
            pinned: true,
            floating: false,
            automaticallyImplyLeading: false,
            backgroundColor: GCApp.background,
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            toolbarHeight: 64,
            titleSpacing: 20,
            title: const _GCTransparentLogo(size: 48),
            actions: [
              IconButton(tooltip: 'Search users', onPressed: widget.onOpenUserSearch,
                icon: const Icon(Icons.search_rounded, color: GCApp.lilac)),
              IconButton(tooltip: 'Friends', onPressed: widget.onOpenFriends,
                icon: const Icon(Icons.people_outline, color: Colors.white)),
              IconButton(tooltip: 'Notifications', onPressed: openNotifications,
                icon: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    const Icon(Icons.notifications_none_rounded, color: GCApp.lilac),
                    if (_hasUnreadNotifications)
                      Positioned(
                        right: -1,
                        top: -1,
                        child: Container(
                          width: 9,
                          height: 9,
                          decoration: BoxDecoration(
                            color: const Color(0xFFFF4D67),
                            shape: BoxShape.circle,
                            border: Border.all(color: const Color(0xFF160D22), width: 1.5),
                          ),
                        ),
                      ),
                  ],
                )),
              const SizedBox(width: 4),
            ],
          ),
          if (GCBackend.isReady)
            SliverToBoxAdapter(
              child: GCStoriesStrip(currentUserId: widget.currentUserId),
            ),
          SliverToBoxAdapter(child: _greetingBanner()),
        ],
        body: GCContentFeed(
          key: const ValueKey('gc-home-mixed-feed'),
          contentType: 'all',
          currentUserId: widget.currentUserId,
          isActive: widget.isActive,
        ),
      ),
    );
  }

  Widget _greetingBanner() => Container(
    margin: const EdgeInsets.fromLTRB(18, 12, 18, 10),
    padding: const EdgeInsets.fromLTRB(18, 17, 18, 16),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(24),
      border: Border.all(color: GCApp.lilac.withValues(alpha: .16)),
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF35214E), Color(0xFF1D1930), Color(0xFF111322)],
      ),
      boxShadow: [
        BoxShadow(
          color: GCApp.primary.withValues(alpha: .10),
          blurRadius: 24,
          spreadRadius: -8,
        ),
      ],
    ),
    child: Stack(
      children: [
        Positioned(
          right: 0,
          top: -6,
          child: Icon(
            Icons.auto_awesome_rounded,
            size: 72,
            color: GCApp.lilac.withValues(alpha: .10),
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 29,
                  height: 29,
                  decoration: BoxDecoration(
                    color: GCApp.lilac.withValues(alpha: .13),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.wb_twilight_rounded, color: GCApp.lilac, size: 17),
                ),
                const SizedBox(width: 9),
                Text(
                  'GOOD $_timeGreeting',
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 10,
                    letterSpacing: 1.3,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              '${widget.firstName} ✦',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 27,
                height: 1.08,
                fontWeight: FontWeight.w900,
                letterSpacing: -.6,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              _hourlyThought,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Colors.white70, fontSize: 12, height: 1.4),
            ),
            const SizedBox(height: 15),
            Wrap(
              spacing: 9,
              runSpacing: 8,
              children: [
                _homeQuickAction(
                  icon: Icons.person_search_rounded,
                  label: 'Discover people',
                  onTap: widget.onOpenUserSearch,
                ),
                _homeQuickAction(
                  icon: Icons.people_alt_outlined,
                  label: 'Friends',
                  onTap: widget.onOpenFriends,
                ),
              ],
            ),
          ],
        ),
      ],
    ),
  );

  Widget _homeQuickAction({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) => Material(
    color: Colors.white.withValues(alpha: .07),
    borderRadius: BorderRadius.circular(12),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: GCApp.lilac, size: 15),
            const SizedBox(width: 7),
            Text(label, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
          ],
        ),
      ),
    ),
  );


}

class _CommentsSheet extends StatefulWidget {
  final String postName;
  final List<Map<String, String>> initialComments;
  final ValueChanged<List<Map<String, String>>> onCommentsChanged;

  const _CommentsSheet({required this.postName, required this.initialComments, required this.onCommentsChanged});

  @override
  State<_CommentsSheet> createState() => _CommentsSheetState();
}

class _CommentsSheetState extends State<_CommentsSheet> {
  late final TextEditingController controller;
  late final List<Map<String, String>> comments;

  @override
  void initState() {
    super.initState();
    controller = TextEditingController();
    comments = List<Map<String, String>>.from(widget.initialComments);
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  void addComment() {
    final value = controller.text.trim();
    if (value.isEmpty) return;
    setState(() => comments.add({'name': 'You', 'handle': '@you', 'text': value}));
    widget.onCommentsChanged(List<Map<String, String>>.from(comments));
    controller.clear();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF111321),
      appBar: AppBar(
        backgroundColor: const Color(0xFF111321),
        title: Text('Comments on ${widget.postName}'),
      ),
      body: SafeArea(
        child: Column(children: [
          const SizedBox(height: 11),
          Container(width: 42, height: 4, decoration: BoxDecoration(
            color: Colors.white30, borderRadius: BorderRadius.circular(10),
          )),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 17, 12, 14),
            child: Row(children: [
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('CONVERSATION', style: TextStyle(
                  color: GCApp.lilac, fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1,
                )),
                const SizedBox(height: 4),
                Text('Comments on ${widget.postName}', style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
              ])),
              IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.arrow_back_rounded)),
            ]),
          ),
          const Divider(height: 1, color: Colors.white12),
          Expanded(child: comments.isEmpty
            ? const Center(child: Text('No comments yet. Start the conversation.', style: TextStyle(color: Colors.white60)))
            : ListView.builder(

                padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
                itemCount: comments.length,
                itemBuilder: (context, index) {
                  final comment = comments[index];
                  final isYou = comment['name'] == 'You';
                  return TweenAnimationBuilder<double>(
                    key: ValueKey('comment-$index-${comment['text']}'),
                    tween: Tween(begin: 0, end: 1),
                    duration: Duration(milliseconds: 220 + (index.clamp(0, 5) * 35).toInt()),
                    curve: Curves.easeOutCubic,
                    builder: (context, value, child) => Opacity(
                      opacity: value,
                      child: Transform.translate(offset: Offset(0, 10 * (1 - value)), child: child),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 19),
                      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        CircleAvatar(radius: 18, backgroundColor: isYou ? const Color(0xFF67449A) : const Color(0xFF29263D),
                          child: Icon(isYou ? Icons.person : Icons.person_outline, size: 19, color: GCApp.lilac)),
                        const SizedBox(width: 11),
                        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Row(children: [
                            Text(comment['name'] ?? 'User', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                            const SizedBox(width: 7),
                            Expanded(child: Text(comment['handle'] ?? '', overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: Colors.white38, fontSize: 11))),
                            if (isYou) const Text('YOU', style: TextStyle(color: GCApp.lilac, fontSize: 9, fontWeight: FontWeight.bold)),
                          ]),
                          const SizedBox(height: 5),
                          Text(comment['text'] ?? '', style: const TextStyle(height: 1.4, color: Color(0xFFE7E4F0))),
                        ])),
                      ]),
                    ),
                  );
                },
              )),
          const Divider(height: 1, color: Colors.white12),
          Padding(
            padding: EdgeInsets.fromLTRB(14, 11, 14, 12 + MediaQuery.of(context).padding.bottom),
            child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              const CircleAvatar(radius: 17, backgroundColor: Color(0xFF67449A),
                child: Icon(Icons.person, size: 18, color: GCApp.lilac)),
              const SizedBox(width: 9),
              Expanded(child: TextField(
                controller: controller,
                minLines: 1,
                maxLines: 4,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  hintText: 'Write a comment...', filled: true, fillColor: const Color(0xFF090B15),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(22), borderSide: BorderSide.none),
                ),
                onChanged: (_) => setState(() {}),
                onSubmitted: (_) => addComment(),
              )),
              const SizedBox(width: 7),
              AnimatedScale(
                scale: controller.text.trim().isEmpty ? .9 : 1,
                duration: const Duration(milliseconds: 160),
                child: IconButton.filled(
                  onPressed: addComment,
                  style: IconButton.styleFrom(backgroundColor: GCApp.primary, foregroundColor: Colors.white),
                  icon: const Icon(Icons.arrow_upward_rounded, size: 19),
                  tooltip: 'Post comment',
                ),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}

class DropPage extends StatelessWidget {
  const DropPage({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 104,
                  height: 104,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(
                      colors: [Color(0xFFB27AFF), Color(0xFF5426B7)],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: GCApp.primary.withValues(alpha: .4),
                        blurRadius: 28,
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.auto_awesome,
                    size: 48,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 24),
                const Text(
                  'Your Daily Drop',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                const Text(
                  'A new challenge. A fresh spark. Something to discover every day.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white60, height: 1.5),
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: null,
                  child: const Text('Daily challenges · Coming soon'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class ChatsPage extends StatelessWidget {
  final List<Map<String, dynamic>> chats;
  final Function(Map<String, dynamic>) onChatTap;

  const ChatsPage({
    super.key,
    required this.chats,
    required this.onChatTap,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 22),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Search conversations',
                hintStyle: const TextStyle(color: Colors.white38),
                prefixIcon: const Icon(
                  Icons.search,
                  color: GCApp.lilac,
                ),
                filled: true,
                fillColor: GCApp.surface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
                contentPadding:
                    const EdgeInsets.symmetric(vertical: 15),
              ),
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              'Messages',
              style: TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: chats.isEmpty
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(28),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.forum_outlined, size: 52, color: GCApp.lilac),
                          SizedBox(height: 16),
                          Text(
                            'No conversations yet',
                            style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
                          ),
                          SizedBox(height: 8),
                          Text(
                            'Your real conversations will appear here. Find people from the Home tab to view their profiles.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.white54, height: 1.5),
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: chats.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 5),
                    itemBuilder: (context, index) {
                      final chat = chats[index];
                      final messages = chat['messages'] as List;
                      final lastMessage = messages.isNotEmpty
                          ? messages.last['text'] as String
                          : chat['message'] as String;
                      return ChatTile(
                        name: chat['name'] as String,
                        message: lastMessage,
                        time: chat['time'] as String,
                        initials: chat['initials'] as String,
                        onTap: () => onChatTap(chat),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class ChatTile extends StatelessWidget {
  final String name;
  final String message;
  final String time;
  final String initials;
  final VoidCallback onTap;

  const ChatTile({
    super.key,
    required this.name,
    required this.message,
    required this.time,
    required this.initials,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 5,
      ),
      leading: CircleAvatar(
        radius: 25,
        backgroundColor: GCApp.primary.withValues(alpha: 0.2),
        child: Text(
          initials,
          style: const TextStyle(
            color: GCApp.lilac,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      title: Text(
        name,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w600,
        ),
      ),
      subtitle: Text(
        message,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(color: Colors.white54),
      ),
      trailing: Text(
        time,
        style: const TextStyle(
          color: Colors.white38,
          fontSize: 11,
        ),
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
      ),
      onTap: onTap,
    );
  }
}

class ConversationPage extends StatefulWidget {
  final Map<String, dynamic> chat;

  const ConversationPage({
    super.key,
    required this.chat,
  });

  @override
  State<ConversationPage> createState() => _ConversationPageState();
}

class _ConversationPageState extends State<ConversationPage> {
  final TextEditingController messageController =
      TextEditingController();
  final ScrollController scrollController = ScrollController();

  late List<Map<String, dynamic>> messages;

  @override
  void initState() {
    super.initState();
    messages = List<Map<String, dynamic>>.from(
      widget.chat['messages'] as List,
    );
  }

  void sendMessage() {
    final text = messageController.text.trim();

    if (text.isEmpty) return;

    setState(() {
      messages.add({
        'text': text,
        'sent': true,
      });

      widget.chat['messages'] = messages;
      widget.chat['message'] = text;
    });

    messageController.clear();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (scrollController.hasClients) {
        scrollController.animateTo(
          scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  void dispose() {
    messageController.dispose();
    scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final name = widget.chat['name'] as String;
    final initials = widget.chat['initials'] as String;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: GCApp.background,
        titleSpacing: 0,
        title: Row(
          children: [
            CircleAvatar(
              radius: 19,
              backgroundColor:
                  GCApp.primary.withValues(alpha: 0.2),
              child: Text(
                initials,
                style: const TextStyle(
                  color: GCApp.lilac,
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                name,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: () {},
            icon: const Icon(
              Icons.more_vert,
              color: GCApp.lilac,
            ),
          ),
        ],
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF111020),
              GCApp.background,
              Color(0xFF100D1D),
            ],
          ),
        ),
        child: Column(
          children: [
            Expanded(
              child: ListView.builder(
                controller: scrollController,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 20,
                ),
                itemCount: messages.length,
                itemBuilder: (context, index) {
                  final message = messages[index];
                  final isSent = message['sent'] as bool;

                  return Align(
                    alignment: isSent
                        ? Alignment.centerRight
                        : Alignment.centerLeft,
                    child: Container(
                      constraints: BoxConstraints(
                        maxWidth:
                            MediaQuery.of(context).size.width * 0.76,
                      ),
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        gradient: isSent
                            ? const LinearGradient(
                                colors: [
                                  Color(0xFF7542D8),
                                  Color(0xFF9B68F5),
                                ],
                              )
                            : null,
                        color: isSent ? null : GCApp.surface,
                        borderRadius: BorderRadius.only(
                          topLeft: const Radius.circular(18),
                          topRight: const Radius.circular(18),
                          bottomLeft: Radius.circular(
                            isSent ? 18 : 5,
                          ),
                          bottomRight: Radius.circular(
                            isSent ? 5 : 18,
                          ),
                        ),
                        boxShadow: isSent
                            ? [
                                BoxShadow(
                                  color: GCApp.primary.withValues(
                                    alpha: 0.18,
                                  ),
                                  blurRadius: 15,
                                  spreadRadius: 1,
                                ),
                              ]
                            : [],
                      ),
                      child: Text(
                        message['text'] as String,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          height: 1.4,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
              decoration: BoxDecoration(
                color: GCApp.background.withValues(alpha: 0.95),
                border: const Border(
                  top: BorderSide(
                    color: Color(0xFF29253A),
                    width: 0.6,
                  ),
                ),
              ),
              child: SafeArea(
                top: false,
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: messageController,
                        minLines: 1,
                        maxLines: 5,
                        textCapitalization:
                            TextCapitalization.sentences,
                        onSubmitted: (_) => sendMessage(),
                        decoration: InputDecoration(
                          hintText: 'Message...',
                          hintStyle:
                              const TextStyle(color: Colors.white38),
                          filled: true,
                          fillColor: GCApp.surface,
                          contentPadding:
                              const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 13,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(25),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [
                            Color(0xFF7542D8),
                            Color(0xFFAA7BFF),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(18),
                        boxShadow: [
                          BoxShadow(
                            color: GCApp.primary.withValues(
                              alpha: 0.3,
                            ),
                            blurRadius: 12,
                          ),
                        ],
                      ),
                      child: IconButton(
                        onPressed: sendMessage,
                        icon: const Icon(
                          Icons.send_rounded,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class FriendsPage extends StatefulWidget {
  const FriendsPage({super.key});

  @override
  State<FriendsPage> createState() => _FriendsPageState();
}

class _FriendsPageState extends State<FriendsPage> {
  final TextEditingController searchController =
      TextEditingController();

  final List<Map<String, dynamic>> friends = [];
  final List<Map<String, String>> requests = [];
  final List<Map<String, String>> suggestions = [];

  final Set<String> sentRequests = {};

  String searchQuery = '';

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  void acceptRequest(int index) {
    final request = requests[index];

    setState(() {
      friends.add({
        'name': request['name']!,
        'initials': request['initials']!,
        'status': 'Offline',
      });

      requests.removeAt(index);
    });
  }

  void declineRequest(int index) {
    setState(() {
      requests.removeAt(index);
    });
  }

  void sendRequest(String name) {
    setState(() {
      sentRequests.add(name);
    });
  }

  void openConversation(Map<String, dynamic> friend) {
    final chat = {
      'name': friend['name'],
      'initials': friend['initials'],
      'message': 'Start a conversation',
      'time': '',
      'messages': <Map<String, dynamic>>[],
    };

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ConversationPage(chat: chat),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filteredFriends = friends.where((friend) {
      return (friend['name'] as String)
          .toLowerCase()
          .contains(searchQuery);
    }).toList();

    final filteredSuggestions = suggestions.where((person) {
      return person['name']!
              .toLowerCase()
              .contains(searchQuery) &&
          !sentRequests.contains(person['name']);
    }).toList();

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        children: [
          TextField(
            controller: searchController,
            onChanged: (value) {
              setState(() {
                searchQuery = value.trim().toLowerCase();
              });
            },
            decoration: InputDecoration(
              hintText: 'Search people',
              hintStyle: const TextStyle(color: Colors.white38),
              prefixIcon: const Icon(
                Icons.search,
                color: GCApp.lilac,
              ),
              filled: true,
              fillColor: GCApp.surface,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
            ),
          ),

          const SizedBox(height: 28),

          _sectionTitle('Friend requests', requests.length),

          if (requests.isEmpty)
             _emptyMessage('No pending friend requests.')
          else
            ...List.generate(requests.length, (index) {
              final request = requests[index];

              return _requestCard(
                name: request['name']!,
                initials: request['initials']!,
                onAccept: () => acceptRequest(index),
                onDecline: () => declineRequest(index),
              );
            }),

          const SizedBox(height: 28),

          _sectionTitle('Your friends', friends.length),

          if (filteredFriends.isEmpty)
             _emptyMessage('No matching friends found.')
          else
            ...filteredFriends.map((friend) {
              return ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  vertical: 5,
                  horizontal: 4,
                ),
                leading: _avatar(friend['initials'] as String),
                title: Text(
                  friend['name'] as String,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: Text(
                  friend['status'] as String,
                  style: const TextStyle(
                    color: Colors.white54,
                    fontSize: 12,
                  ),
                ),
                trailing: const Icon(
                  Icons.chat_bubble_outline,
                  color: GCApp.lilac,
                ),
                onTap: () => openConversation(friend),
              );
            }),

          const SizedBox(height: 28),

          _sectionTitle('People you may know', null),

          if (filteredSuggestions.isEmpty)
             _emptyMessage('No more suggestions found.')
          else
            ...filteredSuggestions.map((person) {
              final name = person['name']!;

              return ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  vertical: 5,
                  horizontal: 4,
                ),
                leading: _avatar(person['initials']!),
                title: Text(
                  name,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                trailing: TextButton(
                  onPressed: () => sendRequest(name),
                  child: const Text('Add'),
                ),
              );
            }),

          if (sentRequests.isNotEmpty) ...[
            const SizedBox(height: 20),
            const Text(
              'Requests sent',
              style: TextStyle(
                color: GCApp.lilac,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            ...sentRequests.map((name) {
              return ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(
                  Icons.person_outline,
                  color: GCApp.lilac,
                ),
                title: Text(name),
                trailing: const Text(
                  'Pending',
                  style: TextStyle(color: Colors.white54),
                ),
              );
            }),
          ],
        ],
      ),
    );
  }

  Widget _sectionTitle(String title, int? count) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.bold,
            ),
          ),
          if (count != null) ...[
            const SizedBox(width: 9),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 9,
                vertical: 3,
              ),
              decoration: BoxDecoration(
                color: GCApp.primary.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '$count',
                style: const TextStyle(
                  color: GCApp.lilac,
                  fontSize: 12,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _avatar(String initials) {
    return CircleAvatar(
      radius: 23,
      backgroundColor: GCApp.primary.withValues(alpha: 0.2),
      child: Text(
        initials,
        style: const TextStyle(
          color: GCApp.lilac,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _emptyMessage(String message) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Text(
        message,
        style: const TextStyle(color: Colors.white54),
      ),
    );
  }

  Widget _requestCard({
    required String name,
    required String initials,
    required VoidCallback onAccept,
    required VoidCallback onDecline,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: GCApp.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: GCApp.primary.withValues(alpha: 0.12),
        ),
      ),
      child: Row(
        children: [
          _avatar(initials),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              name,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          IconButton(
            onPressed: onDecline,
            icon: const Icon(
              Icons.close,
              color: Colors.white54,
            ),
          ),
          IconButton(
            onPressed: onAccept,
            icon: const Icon(
              Icons.check_circle,
              color: GCApp.lilac,
            ),
          ),
        ],
      ),
    );
  }
}


class UserSearchPage extends StatefulWidget {
  final String currentUserId;

  const UserSearchPage({super.key, required this.currentUserId});

  @override
  State<UserSearchPage> createState() => _UserSearchPageState();
}

class _UserSearchPageState extends State<UserSearchPage> {
  final TextEditingController controller = TextEditingController();
  List<GCProfile> results = const [];
  bool loading = false;
  bool searched = false;
  String? errorText;
  int requestId = 0;

  Timer? _searchDebounce;

  @override
  void dispose() {
    _searchDebounce?.cancel();
    controller.dispose();
    super.dispose();
  }

  Future<void> search(String rawQuery) async {
    _searchDebounce?.cancel();
    final query = rawQuery.trim();
    final id = ++requestId;
    if (query.length < 2) {
      if (!mounted) return;
      setState(() {
        results = const [];
        searched = false;
        loading = false;
        errorText = null;
      });
      return;
    }

    setState(() {
      loading = true;
      searched = true;
      errorText = null;
    });

    try {
      final found = await GCBackend.searchProfiles(
        query,
        excludeUserId: widget.currentUserId,
      );
      if (!mounted || id != requestId) return;
      setState(() {
        results = found;
        loading = false;
      });
    } on GCException catch (error) {
      if (!mounted || id != requestId) return;
      setState(() {
        loading = false;
        errorText = error.message;
        results = const [];
      });
    }
  }

  void _onSearchChanged(String value) {
    _searchDebounce?.cancel();
    requestId++; // Ignore any result from the previous typed query immediately.
    final query = value.trim();
    if (query.length < 2) {
      search(value);
      return;
    }
    setState(() {
      loading = true;
      searched = true;
      errorText = null;
    });
    _searchDebounce = Timer(const Duration(milliseconds: 350), () {
      if (mounted) unawaited(search(value));
    });
  }

  void openProfile(GCProfile profile) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PublicProfilePage(username: profile.username),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: GCApp.background,
      appBar: AppBar(
        backgroundColor: GCApp.background,
        title: const Text('Find people'),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 13, 18, 15),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Find your people',
                    style: TextStyle(fontSize: 21, fontWeight: FontWeight.w900, letterSpacing: -.4),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Search by GC ID, username or display name.',
                    style: TextStyle(color: Colors.white54, fontSize: 11, height: 1.4),
                  ),
                  const SizedBox(height: 13),
                  TextField(
                controller: controller,
                autofocus: true,
                textInputAction: TextInputAction.search,
                onSubmitted: search,
                onChanged: _onSearchChanged,
                decoration: InputDecoration(
                  hintText: 'Search GC ID (@username) or name',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: controller.text.isEmpty
                      ? const Icon(Icons.keyboard_rounded, color: Colors.white38)
                      : IconButton(
                          tooltip: 'Clear search',
                          onPressed: () {
                            controller.clear();
                            _onSearchChanged('');
                          },
                          icon: const Icon(Icons.close_rounded),
                        ),
                  filled: true,
                  fillColor: GCApp.surface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide.none,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(color: Colors.white.withValues(alpha: .07)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(color: GCApp.lilac),
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
              child: _buildResults(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResults() {
    if (loading) {
      return ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        itemCount: 6,
        separatorBuilder: (_, _) => const SizedBox(height: 8),
        itemBuilder: (_, _) => const Row(
          children: [
            CircleAvatar(radius: 22, backgroundColor: Color(0xFF242033)),
            SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  GCLoadingBlock(width: 138, height: 12, radius: 6),
                  SizedBox(height: 8),
                  GCLoadingBlock(width: 94, height: 9, radius: 5),
                ],
              ),
            ),
            GCLoadingBlock(width: 62, height: 9, radius: 5),
          ],
        ),
      );
    }
    if (errorText != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Text(errorText!, textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white70, height: 1.5)),
        ),
      );
    }
    if (results.isEmpty) {
      final message = searched
          ? 'No profiles found. Try another name or username.'
          : 'Search by someone’s name or GC username.';
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.person_search_rounded, size: 48,
                  color: GCApp.lilac.withValues(alpha: .8)),
              const SizedBox(height: 14),
              Text(message, textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white54, height: 1.5)),
            ],
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      itemCount: results.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final profile = results[index];
        return Material(
          color: const Color(0xFF151522),
          borderRadius: BorderRadius.circular(17),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(17),
              border: Border.all(color: Colors.white.withValues(alpha: .055)),
            ),
            child: ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
            leading: _ProfileAvatar(
              imageUrl: profile.avatarUrl,
              initials: profile.initials,
              size: 44,
            ),
            title: GCProfileNameText(
              profile: profile,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            subtitle: Text(profile.handle,
                style: const TextStyle(color: GCApp.lilac, fontSize: 12)),
            trailing: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('View profile', style: TextStyle(color: GCApp.lilac, fontSize: 11, fontWeight: FontWeight.w600)),
                SizedBox(width: 4),
                Icon(Icons.chevron_right_rounded, color: Colors.white38),
              ],
            ),
            onTap: () => openProfile(profile),
            ),
          ),
        );
      },
    );
  }
}

class _GCProfileBanner extends StatefulWidget {
  static const Map<String, List<Color>> _palettes = {
    'aurora': [Color(0xFF39265B), Color(0xFF1B1B35), Color(0xFF0A1424)],
    'violet': [Color(0xFF7B2CBF), Color(0xFF3C096C), Color(0xFF10002B)],
    'sunset': [Color(0xFFFF6B6B), Color(0xFF9D4EDD), Color(0xFF240046)],
    'ocean': [Color(0xFF0077B6), Color(0xFF023E8A), Color(0xFF03045E)],
    'mono': [Color(0xFF555555), Color(0xFF242424), Color(0xFF090909)],
  };

  final GCProfile profile;
  final double height;
  const _GCProfileBanner({required this.profile, this.height = 356});

  @override
  State<_GCProfileBanner> createState() => _GCProfileBannerState();
}

class _GCProfileBannerState extends State<_GCProfileBanner> {
  File? _cachedBanner;
  String? _cachedUrl;

  @override
  void initState() {
    super.initState();
    _loadCachedBanner();
  }

  @override
  void didUpdateWidget(covariant _GCProfileBanner oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.profile.bannerUrl != widget.profile.bannerUrl) {
      _cachedBanner = null;
      _cachedUrl = null;
      _loadCachedBanner();
    }
  }

  Future<void> _loadCachedBanner() async {
    final url = widget.profile.bannerUrl;
    if (url == null || url.isEmpty) return;
    final file = await GCBackend.cachedProfileBannerFile(url);
    if (!mounted || file == null) return;
    setState(() {
      _cachedBanner = file;
      _cachedUrl = url;
    });
  }

  @override
  Widget build(BuildContext context) {
    final profile = widget.profile;
    final colors = _GCProfileBanner._palettes[profile.bannerStyle] ?? _GCProfileBanner._palettes['aurora']!;
    final cached = _cachedUrl == profile.bannerUrl ? _cachedBanner : null;
    return Container(
      width: double.infinity,
      height: widget.height,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(32)),
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: colors),
        image: profile.bannerUrl == null ? null : DecorationImage(
          image: ResizeImage(
            cached != null
                ? FileImage(cached)
                : NetworkImage(profile.bannerUrl!),
            width: 1080,
          ),
          fit: BoxFit.cover,
          onError: (_, _) {},
        ),

      ),
      child: Stack(children: [
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.black.withValues(alpha: .015),
                  Colors.black.withValues(alpha: .08),
                  GCApp.background.withValues(alpha: .62),
                  GCApp.background.withValues(alpha: .94),
                  GCApp.background,
                ],
                stops: const [0, .34, .66, .88, 1],
              ),
            ),
          ),
        ),
        Positioned(right: -38, top: -68, child: Container(
          width: 190, height: 190,
          decoration: BoxDecoration(shape: BoxShape.circle,
            border: Border.all(color: Colors.white.withValues(alpha: .14), width: 1.2)),
        )),
        Positioned(right: 18, top: 18, child: Icon(Icons.blur_on_rounded,
          color: Colors.white.withValues(alpha: .30), size: 48)),
        Positioned(left: 24, bottom: 22, child: Icon(Icons.auto_awesome_rounded,
          color: Colors.white.withValues(alpha: .45), size: 20)),
      ]),
    );
  }
}

class _GCProfileHero extends StatelessWidget {
  final GCProfile profile;
  final Widget? topBar;
  final VoidCallback? onFriendsTap;
  final double horizontalBleed;
  final bool extendToScreenTop;

  const _GCProfileHero({
    required this.profile,
    this.topBar,
    this.onFriendsTap,
    this.horizontalBleed = 16,
    this.extendToScreenTop = false,
  });

  @override
  Widget build(BuildContext context) {
    final topBleed = extendToScreenTop
        ? MediaQuery.viewPaddingOf(context).top + 8
        : 8.0;
    return SizedBox(
      height: 356,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: -horizontalBleed,
            right: -horizontalBleed,
            top: -topBleed,
            child: _GCProfileBanner(
              profile: profile,
              height: 356 + topBleed,
            ),
          ),
        if (topBar != null)
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            child: topBar!,
          ),
        Positioned(
          left: 12,
          right: 10,
          bottom: 0,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: GCApp.background,
                  border: Border.all(color: GCApp.lilac, width: 2),
                  boxShadow: [
                    BoxShadow(
                      color: GCApp.primary.withValues(alpha: .20),
                      blurRadius: 16,
                      spreadRadius: -5,
                    ),
                  ],
                ),
                child: _ProfileAvatar(
                  imageUrl: profile.avatarUrl,
                  initials: profile.initials,
                  size: 108,
                ),
              ),
              Expanded(
                child: Align(
                  alignment: Alignment.bottomRight,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.bottomRight,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          GCFriendsCount(
                            userId: profile.id,
                            expanded: true,
                            onTap: onFriendsTap,
                          ),
                          const SizedBox(width: 8),
                          _GCProfileContentCount(userId: profile.id),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
    );
  }
}

class _GCProfileContentCount extends StatefulWidget {
  final String userId;
  const _GCProfileContentCount({required this.userId});

  @override
  State<_GCProfileContentCount> createState() => _GCProfileContentCountState();
}

class _GCProfileContentCountState extends State<_GCProfileContentCount> {
  late Future<int> _count;

  @override
  void initState() {
    super.initState();
    _count = GCContentBackend.fetchProfileContentCount(widget.userId);
  }

  @override
  void didUpdateWidget(covariant _GCProfileContentCount oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.userId != widget.userId) {
      _count = GCContentBackend.fetchProfileContentCount(widget.userId);
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<int>(
    future: _count,
    builder: (context, snapshot) => Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          snapshot.hasData ? snapshot.data.toString() : '—',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 19,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 3),
        const Text(
          'Posts & reels',
          style: TextStyle(color: Colors.white54, fontSize: 11),
        ),
      ],
    ),
  );
}

class _GCPublicProfileSkeleton extends StatelessWidget {
  const _GCPublicProfileSkeleton();

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.fromLTRB(18, 12, 18, 30),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 356,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                left: -18,
                right: -18,
                top: -12,
                child: Container(
                  height: 368,
                  decoration: BoxDecoration(
                    borderRadius: const BorderRadius.vertical(
                      bottom: Radius.circular(32),
                    ),
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        const Color(0xFF39265B),
                        const Color(0xFF1B1B35),
                        GCApp.background,
                      ],
                    ),
                  ),
                ),
              ),
              const Positioned(
                left: 8,
                top: 12,
                child: GCLoadingBlock(width: 116, height: 14, radius: 7),
              ),
              const Positioned(
                left: 12,
                bottom: 0,
                child: CircleAvatar(
                  radius: 57,
                  backgroundColor: Color(0xFF29223B),
                ),
              ),
              const Positioned(
                right: 16,
                bottom: 18,
                child: GCLoadingBlock(width: 64, height: 30, radius: 12),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        const GCLoadingBlock(width: 174, height: 18, radius: 8),
        const SizedBox(height: 9),
        const GCLoadingBlock(width: 112, height: 11, radius: 6),
        const SizedBox(height: 18),
        const GCLoadingBlock(height: 46, radius: 15),
        const SizedBox(height: 18),
        Row(
          children: List.generate(
            3,
            (_) => const Expanded(
              child: Padding(
                padding: EdgeInsets.all(2),
                child: GCLoadingBlock(height: 112, radius: 8),
              ),
            ),
          ),
        ),
        const SizedBox(height: 5),
        Row(
          children: List.generate(
            3,
            (_) => const Expanded(
              child: Padding(
                padding: EdgeInsets.all(2),
                child: GCLoadingBlock(height: 112, radius: 8),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

class PublicProfilePage extends StatefulWidget {
  final String username;

  const PublicProfilePage({super.key, required this.username});

  @override
  State<PublicProfilePage> createState() => _PublicProfilePageState();
}

class _PublicProfilePageState extends State<PublicProfilePage> {
  GCProfile? profile;
  bool loading = true;
  bool canViewPrivateContent = true;
  bool mutedByMe = false;
  String? errorText;

  @override
  void initState() {
    super.initState();
    loadProfile();
  }

  Future<void> _confirmBlockProfile(GCProfile value) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: const Color(0xFF1B1929),
        title: Text('Block ${value.fullName}?'),
        content: const Text(
          'They will no longer be able to contact you on GC. You can unblock this account later from its profile.',
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFF9C435A)),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Block account'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await GCSocialBackend.blockUser(value.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${value.fullName} has been blocked.')),
      );
      setState(() {});
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not block account: $error')),
      );
    }
  }

  Future<void> _toggleMuteProfile(GCProfile value) async {
    final wasMuted = mutedByMe;
    try {
      if (wasMuted) {
        await GCSocialBackend.unmuteUser(value.id);
      } else {
        await GCSocialBackend.muteUser(value.id);
      }
      if (!mounted) return;
      setState(() => mutedByMe = !wasMuted);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(wasMuted
            ? '${value.fullName} is no longer muted.'
            : '${value.fullName} has been muted. Their posts and Stories will be hidden from your feeds.')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not update mute settings: $error')),
      );
    }
  }

  Future<void> _reportProfile(GCProfile value) async {
    await showGCReportDialog(
      context,
      targetUserId: value.id,
      title: 'Report account',
    );
  }

  Future<void> _shareViewedProfile(GCProfile value) async {
    final link = GCShareLinks.profile(value.username).toString();
    await showGCShareSheet(
      context,
      title: 'Share ${value.fullName}',
      text: 'Find ${value.fullName} on GC: ${value.handle}\n$link',
      link: link,
      shareCard: GCShareCardData(
        kind: 'profile',
        id: value.username,
        title: value.fullName,
        subtitle: value.handle,
        link: link,
        previewImageUrl: value.bannerUrl ?? value.avatarUrl,
      ),
    );
  }

  Future<void> loadProfile() async {
    try {
      final loaded = await GCBackend.fetchPublicProfile(widget.username);
      var canView = loaded == null || !loaded.isPrivate;
      if (loaded != null && loaded.isPrivate) {
        try {
          canView = await GCSocialBackend.canViewProfileContent(loaded.id);
        } catch (_) {
          canView = false;
        }
      }
      var nextMutedByMe = false;
      if (loaded != null && loaded.id != GCBackend.currentUser?.id) {
        try {
          nextMutedByMe = await GCSocialBackend.isMutedByMe(loaded.id);
        } catch (_) {}
      }
      if (!mounted) return;
      setState(() {
        profile = loaded;
        canViewPrivateContent = canView;
        mutedByMe = nextMutedByMe;
        loading = false;
      });
    } on GCException catch (error) {
      if (!mounted) return;
      setState(() {
        errorText = error.message;
        loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: GCApp.background,
      appBar: AppBar(
        backgroundColor: GCApp.background,
        title: const Text('Profile'),
        actions: [
          if (profile != null)
            IconButton(
              tooltip: 'Share profile',
              onPressed: () => _shareViewedProfile(profile!),
              icon: const Icon(Icons.share_outlined, color: GCApp.lilac),
            ),
          if (profile != null && profile!.id != GCBackend.currentUser?.id)
            PopupMenuButton<String>(
              tooltip: 'Profile options',
              icon: const Icon(Icons.more_vert_rounded),
              onSelected: (value) {
                final person = profile!;
                if (value == 'block') _confirmBlockProfile(person);
                if (value == 'report') _reportProfile(person);
                if (value == 'mute' || value == 'unmute') _toggleMuteProfile(person);
              },
              itemBuilder: (_) => [
                PopupMenuItem<String>(
                  value: mutedByMe ? 'unmute' : 'mute',
                  child: Row(
                    children: [
                      Icon(mutedByMe ? Icons.volume_up_outlined : Icons.volume_off_outlined,
                        color: const Color(0xFFD8B4FE), size: 19),
                      const SizedBox(width: 10),
                      Text(mutedByMe ? 'Unmute account' : 'Mute account'),
                    ],
                  ),
                ),
                const PopupMenuItem<String>(
                  value: 'report',
                  child: Row(children: [
                    Icon(Icons.flag_outlined, color: Color(0xFFFFC46B), size: 19),
                    SizedBox(width: 10),
                    Text('Report account'),
                  ]),
                ),
                const PopupMenuItem<String>(
                  value: 'block',
                  child: Row(
                    children: [
                      Icon(Icons.block_rounded, color: Color(0xFFFF8A9A), size: 19),
                      SizedBox(width: 10),
                      Text('Block account', style: TextStyle(color: Color(0xFFFF8A9A))),
                    ],
                  ),
                ),
              ],
            ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: loading
              ? const _GCPublicProfileSkeleton()
              : errorText != null
                  ? Padding(
                      padding: const EdgeInsets.all(28),
                      child: Text(errorText!, textAlign: TextAlign.center,
                          style: const TextStyle(color: Colors.white70, height: 1.5)),
                    )
                  : profile == null
                      ? const Text('This profile is no longer available.',
                          style: TextStyle(color: Colors.white54))
                      : _publicProfileContent(profile!, canViewPrivateContent),
        ),
      ),
    );
  }

  Widget _publicProfileContent(GCProfile value, bool canViewContent) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 30),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _GCProfileHero(
            profile: value,
            horizontalBleed: 16,
            onFriendsTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => GCFriendsListPage(
                  userId: value.id,
                  profileName: value.fullName,
                  onOpenProfile: (friend) => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => PublicProfilePage(username: friend.username),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          GCProfileNameText(
            profile: value,
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, letterSpacing: -.5),
          ),
          const SizedBox(height: 4),
          Text(value.handle, style: const TextStyle(color: GCApp.lilac, fontSize: 14, fontWeight: FontWeight.w600)),
          if (value.bio.trim().isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(value.bio, style: const TextStyle(color: Colors.white70, fontSize: 13, height: 1.5)),
          ],
          const SizedBox(height: 18),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: GCApp.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.white.withValues(alpha: .06)),
            ),
            child: GCFriendActions(profile: value, onOpenProfile: (_) => Navigator.of(context).pop()),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Icon(value.isPrivate ? Icons.lock_outline : Icons.public, size: 16, color: GCApp.lilac),
              const SizedBox(width: 8),
              Text(value.isPrivate ? 'Private account' : 'Public account',
                style: const TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.w600)),
            ],
          ),
          const SizedBox(height: 12),
          if (value.isPrivate && !canViewContent)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFF11111C),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: Colors.white.withValues(alpha: .055)),
              ),
              child: const Text(
                'This account is private. Become friends to view its private content.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white54, fontSize: 12, height: 1.5),
              ),
            )
          else ...[
            GCStoryHighlightsStrip(
              profile: value,
              currentUserId: GCBackend.currentUser?.id ?? '',
            ),
            const SizedBox(height: 10),
            GCProfileContent(
              profileId: value.id,
              currentUserId: GCBackend.currentUser?.id ?? '',
            ),
          ],
        ],
      ),
    );
  }
}

class ProfilePage extends StatefulWidget {
  final GCProfile profile;
  final String email;
  final ValueChanged<GCProfile> onProfileChanged;

  const ProfilePage({
    super.key,
    required this.profile,
    required this.email,
    required this.onProfileChanged,
  });

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  int profileContentVersion = 0;

  Future<void> editProfile() async {
    final updated = await Navigator.of(context).push<GCProfile>(
      MaterialPageRoute(
        builder: (_) => _EditProfilePage(profile: widget.profile),
      ),
    );

    if (!mounted || updated == null) return;
    widget.onProfileChanged(updated);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Profile saved.')),
    );
  }

  Future<void> showAccountInfo() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => _GCAccountDetailsPage(profile: widget.profile, email: widget.email),
      ),
    );
  }

  Future<void> showSettings() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => GCSettingsPage(
          profile: widget.profile,
          onProfileChanged: widget.onProfileChanged,
          onSignOut: () => _gcSignOut(context),
          onAccountInfo: showAccountInfo,
        ),
      ),
    );
  }

  Future<void> _shareProfile() async {
    final link = GCShareLinks.profile(widget.profile.username).toString();
    await showGCShareSheet(
      context,
      title: 'Share your GC profile',
      text: 'Find me on GC: ${widget.profile.handle}\n$link',
      link: link,
      shareCard: GCShareCardData(
        kind: 'profile',
        id: widget.profile.username,
        title: widget.profile.fullName,
        subtitle: widget.profile.handle,
        link: link,
        previewImageUrl: widget.profile.bannerUrl ?? widget.profile.avatarUrl,
      ),
    );
  }


  @override
  Widget build(BuildContext context) {
    final profile = widget.profile;

    return SafeArea(
      top: false,
      child: ListView(
        padding: EdgeInsets.fromLTRB(
          18,
          MediaQuery.viewPaddingOf(context).top + 8,
          18,
          28,
        ),
        children: [
          _GCProfileHero(
            profile: profile,
            horizontalBleed: 18,
            extendToScreenTop: true,
            topBar: Row(
              children: [
                Expanded(
                  child: Text(
                    profile.handle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -.3,
                      shadows: [Shadow(color: Colors.black54, blurRadius: 10)],
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Share profile',
                  onPressed: _shareProfile,
                  icon: const Icon(Icons.share_outlined, color: GCApp.lilac),
                ),
                IconButton(
                  tooltip: 'Create post or reel',
                  onPressed: () async {
                    final navigator = Navigator.of(context);
                    final type = await navigator.push<String>(
                      MaterialPageRoute(builder: (_) => const GCContentTypePage()),
                    );
                    if (type == null || !mounted) return;
                    final published = await navigator.push<bool>(
                      MaterialPageRoute(
                        builder: (_) => type == 'drafts'
                            ? const GCDraftsPage()
                            : GCComposeContentPage(contentType: type),
                      ),
                    );
                    if (published == true && mounted) {
                      setState(() => profileContentVersion++);
                    }
                  },
                  icon: const Icon(Icons.add_circle_outline_rounded, color: GCApp.lilac),
                ),
                IconButton(
                  tooltip: 'Settings',
                  onPressed: showSettings,
                  icon: const Icon(Icons.settings_outlined, color: GCApp.lilac),
                ),
              ],
            ),
            onFriendsTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => GCFriendsListPage(
                  userId: profile.id,
                  profileName: profile.fullName,
                  onOpenProfile: (friend) => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => PublicProfilePage(username: friend.username),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          GCProfileNameText(
            profile: profile,
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, letterSpacing: -.5),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 4),
          Text(profile.handle, style: const TextStyle(color: GCApp.lilac, fontSize: 14, fontWeight: FontWeight.w600)),
          const SizedBox(height: 10),
          Text(
            profile.bio.trim().isEmpty ? 'No bio added yet.' : profile.bio,
            style: TextStyle(color: profile.bio.trim().isEmpty ? Colors.white38 : Colors.white70, fontSize: 13, height: 1.5),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 42,
                  child: FilledButton.icon(
                    onPressed: editProfile,
                    icon: const Icon(Icons.edit_outlined, size: 16),
                    label: const Text('Edit profile', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                    style: FilledButton.styleFrom(
                      backgroundColor: GCApp.primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: SizedBox(
                  height: 42,
                  child: OutlinedButton.icon(
                    onPressed: _shareProfile,
                    icon: const Icon(Icons.share_outlined, size: 16),
                    label: const Text('Share', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: Colors.white24),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          GCStoryHighlightsStrip(
            profile: profile,
            currentUserId: GCBackend.currentUser?.id ?? profile.id,
          ),
          const SizedBox(height: 10),
          GCProfileContent(
            key: ValueKey('${profile.id}-$profileContentVersion'),
            profileId: profile.id,
            currentUserId: GCBackend.currentUser?.id ?? profile.id,
          ),
          const SizedBox(height: 12),
          const SizedBox(height: 12),
          const SizedBox(height: 17),
          const Center(
            child: Text(
              'GC • Your space, your conversations',
              style: TextStyle(
                color: Colors.white30,
                fontSize: 10,
                letterSpacing: 0.3,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GCAccountDetailsPage extends StatelessWidget {
  final GCProfile profile;
  final String email;
  const _GCAccountDetailsPage({required this.profile, required this.email});

  String _date(DateTime value) {
    final local = value.toLocal();
    final month = local.month.toString().padLeft(2, '0');
    final day = local.day.toString().padLeft(2, '0');
    return '${local.year}-$month-$day';
  }

  @override
  Widget build(BuildContext context) {
    Widget row(String label, String value) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label.toUpperCase(), style: const TextStyle(color: Colors.white54, fontSize: 10, letterSpacing: 1.1)),
          const SizedBox(height: 5),
          Text(value, style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w600)),
        ],
      ),
    );

    return Scaffold(
      backgroundColor: GCApp.background,
      appBar: AppBar(
        backgroundColor: GCApp.background,
        title: const Text('Account details'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: GCApp.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white.withValues(alpha: .06)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                row('GC ID', profile.handle),
                const Divider(color: Colors.white12, height: 1),
                row('Name', profile.fullName),
                const Divider(color: Colors.white12, height: 1),
                row('Email', email.isEmpty ? 'Not available' : email),
                const Divider(color: Colors.white12, height: 1),
                row('Account type', 'Personal'),
                if (profile.createdAt != null) ...[
                  const Divider(color: Colors.white12, height: 1),
                  row('Joined', _date(profile.createdAt!)),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Your GC ID is your username. It is the identifier people can use to find your profile.',
            style: TextStyle(color: Colors.white54, fontSize: 12, height: 1.5),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: profile.handle));
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('GC username copied')),
              );
            },
            icon: const Icon(Icons.copy_rounded),
            label: const Text('Copy GC username'),
          ),
        ],
      ),
    );
  }
}

/// Dedicated full-screen profile editor. Saving returns the updated row to
/// the profile tab; validation and server errors stay on this page.
class _EditProfilePage extends StatefulWidget {
  final GCProfile profile;
  const _EditProfilePage({required this.profile});

  @override
  State<_EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<_EditProfilePage> {
  late final TextEditingController nameController;
  late final TextEditingController usernameController;
  late final TextEditingController bioController;
  Uint8List? selectedAvatarBytes;
  String? selectedAvatarExtension;
  bool removeAvatarRequested = false;
  String selectedBannerStyle = 'aurora';
  Uint8List? selectedBannerBytes;
  String? selectedBannerExtension;
  bool removeBannerRequested = false;
  bool usePresetBannerRequested = false;
  String selectedNameFont = 'default';
  String selectedNameFontCategory = 'Clean & modern';
  Uint8List? selectedNameFontBytes;
  String? selectedNameFontExtension;
  String? selectedNameFontFileName;
  bool busy = false;
  String? errorText;

  @override
  void initState() {
    super.initState();
    nameController = TextEditingController(text: widget.profile.fullName);
    usernameController = TextEditingController(text: widget.profile.username);
    bioController = TextEditingController(text: widget.profile.bio);
    selectedBannerStyle = widget.profile.bannerStyle;
    selectedNameFont = widget.profile.nameFont;
  }

  @override
  void dispose() {
    nameController.dispose();
    usernameController.dispose();
    bioController.dispose();
    super.dispose();
  }

  Future<void> pickAvatar() async {
    if (busy) return;
    try {
      final picked = await Navigator.of(context).push<List<GCMediaSelection>>(
        MaterialPageRoute(builder: (_) => const GCMediaPickerPage(
          kind: GCMediaPickerKind.images,
          maxSelection: 1,
          title: 'Choose profile photo',
        )),
      );
      if (picked == null || picked.isEmpty || !mounted) return;
      final sourceBytes = await picked.first.file.readAsBytes();
      if (!mounted) return;
      if (sourceBytes.isEmpty || sourceBytes.length > 5 * 1024 * 1024) {
        setState(() => errorText = 'Choose an image smaller than 5 MB.');
        return;
      }
      final bytes = await Navigator.of(context).push<Uint8List>(
        MaterialPageRoute(builder: (_) => GCImageEditorPage(bytes: sourceBytes, aspectRatio: 1, title: 'Edit profile photo')),
      );
      if (bytes == null || !mounted) return;
      setState(() {
        selectedAvatarBytes = bytes;
        selectedAvatarExtension = 'jpg';
        removeAvatarRequested = false;
        errorText = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => errorText = 'GC could not open that image. Try another one.');
    }
  }

  Future<void> pickBanner() async {
    if (busy) return;
    try {
      final picked = await Navigator.of(context).push<List<GCMediaSelection>>(
        MaterialPageRoute(builder: (_) => const GCMediaPickerPage(
          kind: GCMediaPickerKind.images,
          maxSelection: 1,
          title: 'Choose profile banner',
        )),
      );
      if (picked == null || picked.isEmpty || !mounted) return;
      final sourceBytes = await picked.first.file.readAsBytes();
      if (!mounted) return;
      if (sourceBytes.isEmpty || sourceBytes.length > 8 * 1024 * 1024) {
        setState(() => errorText = 'Choose a banner image smaller than 8 MB.');
        return;
      }
      final bytes = await Navigator.of(context).push<Uint8List>(
        MaterialPageRoute(builder: (_) => GCImageEditorPage(bytes: sourceBytes, aspectRatio: 16 / 9, title: 'Edit profile banner')),
      );
      if (bytes == null || !mounted) return;
      setState(() {
        selectedBannerBytes = bytes;
        selectedBannerExtension = 'jpg';
        removeBannerRequested = false;
        usePresetBannerRequested = false;
        errorText = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => errorText = 'GC could not open that banner image. Try another one.');
    }
  }

  GCProfile get _fontPreviewProfile => GCProfile(
    id: widget.profile.id,
    username: widget.profile.username,
    fullName: nameController.text.trim().isEmpty
        ? widget.profile.fullName
        : nameController.text.trim(),
    bio: widget.profile.bio,
    avatarUrl: widget.profile.avatarUrl,
    bannerUrl: widget.profile.bannerUrl,
    bannerStyle: widget.profile.bannerStyle,
    nameFont: selectedNameFont,
    nameFontUrl: selectedNameFont == widget.profile.nameFont
        ? widget.profile.nameFontUrl
        : null,
    isPrivate: widget.profile.isPrivate,
    createdAt: widget.profile.createdAt,
    updatedAt: widget.profile.updatedAt,
  );

  Future<void> pickNameFont() async {
    if (busy) return;
    try {
      final selected = await openFile(
        acceptedTypeGroups: const [
          XTypeGroup(label: 'Font files', extensions: ['ttf', 'otf']),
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
      if (!mounted) return;
      if (bytes.length > 2 * 1024 * 1024) {
        setState(() => errorText = 'Font files must be smaller than 2 MB.');
        return;
      }
      if (bytes.length < 12) {
        setState(() => errorText = 'That font file is not valid.');
        return;
      }
      setState(() {
        selectedNameFont = 'custom';
        selectedNameFontBytes = bytes;
        selectedNameFontExtension = extension;
        selectedNameFontFileName = name;
        errorText = null;
      });
    } catch (_) {
      if (mounted) setState(() => errorText = 'GC could not open that font file.');
    }
  }

  Future<void> save() async {
    if (busy) return;

    final name = nameController.text.trim();
    final username = GCValidators.normalizeUsername(usernameController.text);
    final bio = bioController.text.trim();

    final problem = GCValidators.fullName(name) ??
        GCValidators.username(username) ??
        GCValidators.bio(bio);
    if (problem != null) {
      setState(() => errorText = problem);
      return;
    }

    final current = widget.profile;
    final textChanged = name != current.fullName ||
        username != current.username || bio != current.bio;
    final avatarChanged = selectedAvatarBytes != null || removeAvatarRequested;
    final bannerChanged = selectedBannerBytes != null || removeBannerRequested || usePresetBannerRequested ||
        selectedBannerStyle != widget.profile.bannerStyle;
    final fontChanged = selectedNameFontBytes != null ||
        selectedNameFont != current.nameFont;
    if (!textChanged && !avatarChanged && !bannerChanged && !fontChanged) {
      Navigator.pop(context);
      return;
    }

    setState(() {
      busy = true;
      errorText = null;
    });

    try {
      var updated = current;
      if (textChanged) {
        updated = await GCBackend.updateProfile(
          userId: current.id,
          username: username,
          fullName: name,
          bio: bio,
        );
      }
      if (selectedAvatarBytes != null) {
        updated = await GCBackend.uploadAvatar(
          userId: current.id,
          bytes: selectedAvatarBytes!,
          extension: selectedAvatarExtension ?? 'jpg',
        );
      } else if (removeAvatarRequested) {
        updated = await GCBackend.removeAvatar(current.id);
      }
      if (selectedBannerBytes != null) {
        updated = await GCBackend.uploadProfileBanner(
          userId: current.id,
          bytes: selectedBannerBytes!,
          extension: selectedBannerExtension ?? 'jpg',
        );
      } else if (removeBannerRequested) {
        updated = await GCBackend.removeProfileBanner(current.id);
      } else if (usePresetBannerRequested || selectedBannerStyle != current.bannerStyle) {
        updated = await GCBackend.setProfileBannerStyle(userId: current.id, style: selectedBannerStyle);
      }
      if (selectedNameFontBytes != null) {
        updated = await GCBackend.uploadProfileNameFont(
          userId: current.id,
          bytes: selectedNameFontBytes!,
          extension: selectedNameFontExtension ?? 'ttf',
        );
      } else if (selectedNameFont != current.nameFont) {
        updated = await GCBackend.setProfileNameFont(
          userId: current.id,
          font: selectedNameFont,
        );
      }
      if (!mounted) return;
      Navigator.pop(context, updated);
    } on GCException catch (error) {
      if (!mounted) return;
      setState(() {
        busy = false;
        errorText = error.message;
      });
    }
  }

  Widget _bannerChoice(String label, String style, List<Color> colors) {
    final selected = selectedBannerBytes == null && !removeBannerRequested &&
        (usePresetBannerRequested || widget.profile.bannerUrl == null) && selectedBannerStyle == style;
    return InkWell(
      onTap: busy ? null : () => setState(() {
        selectedBannerStyle = style;
        selectedBannerBytes = null;
        selectedBannerExtension = null;
        removeBannerRequested = false;
        usePresetBannerRequested = true;
      }),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: selected ? GCApp.lilac : Colors.white24, width: selected ? 1.5 : 1),
          gradient: LinearGradient(colors: colors),
        ),
        child: Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
      ),
    );
  }

  InputDecoration _decoration(String label, {String? prefix, String? hint}) {
    return InputDecoration(
      labelText: label,
      prefixText: prefix,
      hintText: hint,
      filled: true,
      fillColor: GCApp.surface,
      counterStyle: const TextStyle(color: Colors.white38),
      labelStyle: const TextStyle(color: Colors.white60),
      hintStyle: const TextStyle(color: Colors.white30),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.07)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: const BorderSide(color: GCApp.lilac, width: 1.2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !busy,
      child: Scaffold(
        backgroundColor: GCApp.background,
        appBar: AppBar(
          backgroundColor: GCApp.background,
          title: const Text('Edit profile'),
          actions: [
            TextButton(
              onPressed: busy ? null : () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            const SizedBox(width: 8),
          ],
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(22, 18, 22, 112),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Make it yours.',
                  style: TextStyle(
                    fontSize: 25,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.6,
                  ),
                ),
                const SizedBox(height: 7),
                const Text(
                  'Your profile is how people recognise you on GC.',
                  style: TextStyle(color: Colors.white54, height: 1.45),
                ),
                const SizedBox(height: 26),
                Center(
                  child: Column(
                    children: [
                      if (selectedAvatarBytes != null)
                        ClipOval(
                          child: Image.memory(
                            selectedAvatarBytes!,
                            width: 104,
                            height: 104,
                            fit: BoxFit.cover,
                          ),
                        )
                      else if (removeAvatarRequested)
                        _ProfileAvatar(imageUrl: null, initials: widget.profile.initials, size: 104)
                      else
                        _ProfileAvatar(
                          imageUrl: widget.profile.avatarUrl,
                          initials: widget.profile.initials,
                          size: 104,
                        ),
                      const SizedBox(height: 12),
                      Wrap(
                        alignment: WrapAlignment.center,
                        spacing: 8,
                        children: [
                          OutlinedButton.icon(
                            onPressed: busy ? null : pickAvatar,
                            icon: const Icon(Icons.photo_library_outlined, size: 17),
                            label: const Text('Change photo'),
                          ),
                          if (widget.profile.avatarUrl != null && !removeAvatarRequested)
                            TextButton(
                              onPressed: busy ? null : () => setState(() {
                                selectedAvatarBytes = null;
                                selectedAvatarExtension = null;
                                removeAvatarRequested = true;
                              }),
                              child: const Text('Remove'),
                            ),
                        ],
                      ),
                      const Text(
                        'JPG, PNG, WebP or HEIC · up to 5 MB',
                        style: TextStyle(color: Colors.white38, fontSize: 11),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 28),
                const SizedBox(height: 8),
                const Text('Profile banner', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                const SizedBox(height: 6),
                const Text('Choose a GC design or use an image of your own.',
                  style: TextStyle(color: Colors.white54, fontSize: 12, height: 1.4)),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: SizedBox(
                    height: 132,
                    width: double.infinity,
                    child: selectedBannerBytes != null
                        ? Image.memory(selectedBannerBytes!, fit: BoxFit.cover)
                        : (removeBannerRequested || usePresetBannerRequested || widget.profile.bannerUrl == null)
                            ? Container(decoration: const BoxDecoration(gradient: LinearGradient(
                                colors: [Color(0xFF39265B), Color(0xFF1B1B35), Color(0xFF0A1424)])))
                            : widget.profile.bannerUrl != null
                                ? Image.network(widget.profile.bannerUrl!, fit: BoxFit.cover,
                                    errorBuilder: (_, _, _) => Container(color: GCApp.surface))
                                : Container(decoration: BoxDecoration(gradient: LinearGradient(
                                    colors: _GCProfileBanner._palettes[selectedBannerStyle] ?? _GCProfileBanner._palettes['aurora']!))),
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 9,
                  runSpacing: 9,
                  children: [
                    _bannerChoice('Aurora', 'aurora', const [Color(0xFF39265B), Color(0xFF0A1424)]),
                    _bannerChoice('Violet', 'violet', const [Color(0xFF7B2CBF), Color(0xFF10002B)]),
                    _bannerChoice('Sunset', 'sunset', const [Color(0xFFFF6B6B), Color(0xFF240046)]),
                    _bannerChoice('Ocean', 'ocean', const [Color(0xFF0077B6), Color(0xFF03045E)]),
                    _bannerChoice('Mono', 'mono', const [Color(0xFF555555), Color(0xFF090909)]),
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: busy ? null : pickBanner,
                      icon: const Icon(Icons.image_outlined, size: 17),
                      label: Text(widget.profile.bannerUrl == null && selectedBannerBytes == null ? 'Upload image' : 'Replace image'),
                    ),
                    if (widget.profile.bannerUrl != null || selectedBannerBytes != null)
                      TextButton(
                        onPressed: busy ? null : () => setState(() {
                          selectedBannerBytes = null;
                          selectedBannerExtension = null;
                          removeBannerRequested = true;
                          usePresetBannerRequested = false;
                          selectedBannerStyle = 'aurora';
                        }),
                        child: const Text('Remove image'),
                      ),
                  ],
                ),
                const Text('JPG, PNG or WebP · up to 8 MB',
                  style: TextStyle(color: Colors.white38, fontSize: 11)),
                const SizedBox(height: 24),
                TextField(
                  controller: nameController,
                  enabled: !busy,
                  maxLength: GCValidators.maxNameLength,
                  textCapitalization: TextCapitalization.words,
                  decoration: _decoration('Display name'),
                ),
                const SizedBox(height: 18),
                TextField(
                  controller: usernameController,
                  enabled: !busy,
                  maxLength: GCValidators.maxUsernameLength,
                  autocorrect: false,
                  decoration: _decoration('Username', prefix: '@'),
                ),
                const SizedBox(height: 18),
                TextField(
                  controller: bioController,
                  enabled: !busy,
                  maxLength: GCValidators.maxBioLength,
                  maxLines: 4,
                  minLines: 3,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: _decoration(
                    'Bio',
                    hint: 'A little about you…',
                  ).copyWith(alignLabelWithHint: true),
                ),
                const SizedBox(height: 26),
                const Text(
                  'Display name font',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 5),
                const Text(
                  'Pick a style for your name across GC. It will also show on your profile to other people.',
                  style: TextStyle(color: Colors.white54, fontSize: 12, height: 1.45),
                ),
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
                  decoration: BoxDecoration(
                    color: GCApp.surface,
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(color: Colors.white.withValues(alpha: .06)),
                  ),
                  child: GCProfileNameText(
                    profile: _fontPreviewProfile,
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
                const Text(
                  'Browse styles',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 9),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final category in GCNameFonts.categories.keys)
                        Padding(
                          padding: const EdgeInsets.only(right: 7),
                          child: ChoiceChip(
                            label: Text(category),
                            selected: selectedNameFontCategory == category,
                            onSelected: busy
                                ? null
                                : (selected) {
                                    if (selected) {
                                      setState(() => selectedNameFontCategory = category);
                                    }
                                  },
                            selectedColor: const Color(0xFF6C3EC6),
                            backgroundColor: const Color(0xFF242033),
                            labelStyle: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                            ),
                            side: BorderSide(
                              color: selectedNameFontCategory == category
                                  ? GCApp.lilac
                                  : Colors.white12,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ChoiceChip(
                      label: const Text('GC Default'),
                      selected: selectedNameFont == 'default',
                      onSelected: busy
                          ? null
                          : (selected) {
                              if (!selected) return;
                              setState(() {
                                selectedNameFont = 'default';
                                selectedNameFontBytes = null;
                                selectedNameFontExtension = null;
                                selectedNameFontFileName = null;
                              });
                            },
                      selectedColor: const Color(0xFF6C3EC6),
                      backgroundColor: const Color(0xFF242033),
                      labelStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
                      side: BorderSide(
                        color: selectedNameFont == 'default' ? GCApp.lilac : Colors.white12,
                      ),
                    ),
                    for (final key in GCNameFonts.categories[selectedNameFontCategory] ?? const <String>[])
                      ChoiceChip(
                        label: Text(GCNameFonts.labels[key] ?? key),
                        selected: selectedNameFont == key,
                        onSelected: busy
                            ? null
                            : (selected) {
                                if (!selected) return;
                                setState(() {
                                  selectedNameFont = key;
                                  selectedNameFontBytes = null;
                                  selectedNameFontExtension = null;
                                  selectedNameFontFileName = null;
                                });
                              },
                        selectedColor: const Color(0xFF6C3EC6),
                        backgroundColor: const Color(0xFF242033),
                        labelStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
                        side: BorderSide(
                          color: selectedNameFont == key ? GCApp.lilac : Colors.white12,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  selectedNameFont == 'default'
                      ? 'GC Default'
                      : (GCNameFonts.labels[selectedNameFont] ?? 'Custom font'),
                  style: const TextStyle(
                    color: GCApp.lilac,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: busy ? null : pickNameFont,
                    icon: const Icon(Icons.upload_file_rounded, size: 18),
                    label: Text(
                      selectedNameFont == 'custom'
                          ? 'Replace custom font'
                          : 'Use your own font',
                    ),
                  ),
                ),
                if (selectedNameFont == 'custom') ...[
                  const SizedBox(height: 5),
                  Text(
                    selectedNameFontFileName ??
                        (widget.profile.nameFontUrl == null
                            ? 'Choose a .ttf or .otf file.'
                            : 'Your current custom font will be kept.'),
                    style: const TextStyle(color: Colors.white38, fontSize: 11),
                  ),
                ],
                if (errorText != null) ...[
                  const SizedBox(height: 12),
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      errorText!,
                      style: const TextStyle(
                        color: _gcErrorColor,
                        fontSize: 12.5,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 18),
              ],
            ),
          ),
        ),
        bottomNavigationBar: SafeArea(
          top: false,
          child: Container(
            padding: const EdgeInsets.fromLTRB(22, 10, 22, 12),
            decoration: BoxDecoration(
              color: GCApp.background,
              border: Border(
                top: BorderSide(color: Colors.white.withValues(alpha: .08)),
              ),
            ),
            child: SizedBox(
              width: double.infinity,
              height: 54,
              child: FilledButton(
                onPressed: busy ? null : save,
                style: FilledButton.styleFrom(
                  backgroundColor: GCApp.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                ),
                child: busy
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: GCLoadingMark(size: 20, color: Colors.white),
                      )
                    : const Text(
                        'Save changes',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class PlaceholderPage extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;

  const PlaceholderPage({
    super.key,
    required this.icon,
    required this.title,
    required this.description,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 58,
              color: GCApp.lilac,
            ),
            const SizedBox(height: 18),
            Text(
              title,
              style: const TextStyle(
                fontSize: 23,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              description,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white54,
                fontSize: 15,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
