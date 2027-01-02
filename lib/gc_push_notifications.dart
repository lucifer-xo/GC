import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Registers signed-in installations for GC push delivery using Firebase
/// Installation IDs (FIDs). Foreground messages are surfaced to the app UI.
class GCPushNotifications {
  GCPushNotifications._();

  static StreamSubscription<AuthState>? _authSubscription;
  static StreamSubscription<String>? _registrationSubscription;
  static StreamSubscription<RemoteMessage>? _foregroundSubscription;
  static final StreamController<Map<String, String>> _foregroundController =
      StreamController<Map<String, String>>.broadcast();

  static String? _installationId;
  static String? _associatedUserId;
  static bool _initialized = false;

  static SupabaseClient get _client => Supabase.instance.client;

  static Stream<Map<String, String>> get foregroundMessages =>
      _foregroundController.stream;

  static Future<void> initialize() async {
    if (_initialized) return;

    final messaging = FirebaseMessaging.instance;
    final permission = await messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    // Listen before register(): Firebase emits the current FID asynchronously.
    _registrationSubscription = messaging.onRegistered.listen(
      (fid) {
        _installationId = fid;
        unawaited(_saveInstallationForCurrentUser());
      },
      onError: (Object error) {
        debugPrint('GC Firebase FID registration callback failed: $error');
      },
    );

    _foregroundSubscription = FirebaseMessaging.onMessage.listen(
      (message) {
        final title = message.notification?.title ??
            message.data['title']?.toString() ??
            'GC';
        final body = message.notification?.body ??
            message.data['body']?.toString() ??
            'You have a new notification.';
        _foregroundController.add({'title': title, 'body': body});
      },
      onError: (Object error) {
        debugPrint('GC foreground push stream failed: $error');
      },
    );

    _authSubscription = _client.auth.onAuthStateChange.listen(
      (event) {
        final userId = event.session?.user.id;
        if (userId != null) {
          unawaited(_registerInstallation());
        } else {
          unawaited(_removeCurrentUserAssociation());
        }
      },
      onError: (Object error) {
        debugPrint('GC push auth listener failed: $error');
      },
    );

    _initialized = true;

    if (permission.authorizationStatus == AuthorizationStatus.denied) {
      debugPrint('GC push permission is denied on this device.');
      return;
    }

    // register() emits onRegistered even when the FID already exists. This
    // also repairs the case where FCM registered before a user signed in.
    await _registerInstallation();
  }

  static Future<void> _registerInstallation() async {
    try {
      await FirebaseMessaging.instance.register();
    } catch (error) {
      debugPrint('GC Firebase installation registration failed: $error');
    }
  }

  static Future<void> _saveInstallationForCurrentUser() async {
    final user = _client.auth.currentUser;
    final fid = _installationId;
    if (user == null || fid == null || fid.isEmpty) return;

    try {
      await _client.from('gc_device_tokens').upsert({
        'user_id': user.id,
        'fid': fid,
        'platform': defaultTargetPlatform.name,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      }, onConflict: 'fid');
      _associatedUserId = user.id;
      debugPrint('GC push installation registered for signed-in account.');
    } catch (error) {
      debugPrint('GC could not save push installation in Supabase: $error');
    }
  }

  static Future<void> _removeCurrentUserAssociation() async {
    final userId = _associatedUserId;
    final fid = _installationId;
    if (userId == null || fid == null) return;

    try {
      await _client.from('gc_device_tokens').delete()
          .eq('user_id', userId)
          .eq('fid', fid);
    } catch (error) {
      debugPrint('GC could not unlink the signed-out push installation: $error');
    } finally {
      _associatedUserId = null;
    }
  }

  static Future<void> notifyContentNotification(String notificationId) =>
      _invokePush({'content_notification_id': notificationId}, 'content');

  static Future<void> notifyContentEvent(String postId, String eventType) =>
      _invokePush({
        'post_id': postId,
        'event_type': eventType,
      }, 'content');

  static Future<void> notifyGeneralNotification(String notificationId) =>
      _invokePush({'notification_id': notificationId}, 'social');

  static Future<void> notifyGeneralEvent(String referenceId, String eventType) =>
      _invokePush({
        'reference_id': referenceId,
        'event_type': eventType,
      }, 'social');

  static Future<void> notifyNewMessage(String messageId) =>
      _invokePush({'message_id': messageId}, 'message');

  static Future<void> _invokePush(
    Map<String, String> body,
    String category,
  ) async {
    try {
      final response = await _client.functions.invoke(
        'gc-send-push',
        body: body,
      );
      final result = response.data;
      if (response.status < 200 || response.status >= 300) {
        debugPrint('GC $category push request failed with status ${response.status}.');
        return;
      }
      if (result is Map) {
        final sent = result['sent'];
        final reason = result['reason'];
        final failed = result['failed'];
        debugPrint(
          'GC $category push result: sent=${sent ?? 0}, '
          'failed=${failed ?? 0}, reason=${reason ?? 'none'}.',
        );
      }
    } on FunctionException catch (error) {
      debugPrint('GC $category push Edge Function failed: ${error.status} ${error.details}');
    } catch (error) {
      debugPrint('GC $category push request failed: $error');
    }
  }

  static Future<void> dispose() async {
    await _authSubscription?.cancel();
    await _registrationSubscription?.cancel();
    await _foregroundSubscription?.cancel();
    _authSubscription = null;
    _registrationSubscription = null;
    _foregroundSubscription = null;
    _initialized = false;
  }
}
