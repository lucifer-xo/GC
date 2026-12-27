import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Registers signed-in installations for GC push delivery using Firebase
/// Installation IDs (the current firebase_messaging registration API).
class GCPushNotifications {
  GCPushNotifications._();

  static StreamSubscription<AuthState>? _authSubscription;
  static StreamSubscription<String>? _registrationSubscription;
  static String? _installationId;
  static bool _initialized = false;

  static SupabaseClient get _client => Supabase.instance.client;

  static Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;

    final messaging = FirebaseMessaging.instance;
    await messaging.requestPermission(alert: true, badge: true, sound: true);

    // Listen before register(): Firebase emits the current FID asynchronously.
    _registrationSubscription = messaging.onRegistered.listen((fid) {
      _installationId = fid;
      unawaited(_saveInstallationForCurrentUser());
    });

    _authSubscription = _client.auth.onAuthStateChange.listen((event) {
      if (event.session != null) {
        unawaited(_registerInstallation());
      } else {
        unawaited(_removeCurrentUserAssociation());
      }
    });

    await _registerInstallation();
    FirebaseMessaging.onMessage.listen((message) {
      // Supabase realtime keeps the in-app notification history current while
      // foregrounded. FCM notification payloads are displayed by Android
      // when the app is backgrounded or terminated.
      debugPrint('GC foreground push: ${message.messageId ?? 'message'}');
    });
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
    await _client.from('gc_device_tokens').upsert({
      'user_id': user.id,
      'fid': fid,
      'platform': defaultTargetPlatform.name,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    }, onConflict: 'fid');
  }

  static Future<void> _removeCurrentUserAssociation() async {
    final userId = _client.auth.currentUser?.id;
    final fid = _installationId;
    if (userId == null || fid == null) return;
    await _client.from('gc_device_tokens').delete()
        .eq('user_id', userId)
        .eq('fid', fid);
  }

  static Future<void> notifyContentNotification(String notificationId) async {
    try {
      await _client.functions.invoke(
        'gc-send-push',
        body: {'content_notification_id': notificationId},
      );
    } catch (error) {
      debugPrint('GC content push was not delivered: $error');
    }
  }

  static Future<void> notifyNewMessage(String messageId) async {
    try {
      await _client.functions.invoke(
        'gc-send-push',
        body: {'message_id': messageId},
      );
    } catch (error) {
      debugPrint('GC message push was not delivered: $error');
    }
  }

  static Future<void> dispose() async {
    await _authSubscription?.cancel();
    await _registrationSubscription?.cancel();
    _authSubscription = null;
    _registrationSubscription = null;
    _initialized = false;
  }
}
