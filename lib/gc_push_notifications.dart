import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Registers this installation for private, account-scoped GC push messages.
/// Firebase delivers notification payloads while the app is backgrounded;
/// Supabase remains the source of truth for the in-app notification history.
class GCPushNotifications {
  GCPushNotifications._();

  static StreamSubscription<AuthState>? _authSubscription;
  static StreamSubscription<String>? _tokenSubscription;
  static bool _initialized = false;

  static SupabaseClient get _client => Supabase.instance.client;

  static Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;

    final messaging = FirebaseMessaging.instance;
    await messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    await _registerCurrentToken();
    _tokenSubscription = messaging.onTokenRefresh.listen((_) {
      unawaited(_registerCurrentToken());
    });

    _authSubscription = _client.auth.onAuthStateChange.listen((event) {
      if (event.session != null) {
        unawaited(_registerCurrentToken());
      } else {
        unawaited(_removeCurrentInstallationToken());
      }
    });

    FirebaseMessaging.onMessage.listen((message) {
      // Realtime Supabase subscriptions update the in-app notification UI
      // while foregrounded. Background notification payloads are OS-rendered.
      debugPrint('GC foreground push: ${message.messageId ?? 'message'}');
    });
  }

  static Future<void> notifyNewMessage(String messageId) async {
    try {
      await _client.functions.invoke(
        'gc-send-push',
        body: {'message_id': messageId},
      );
    } catch (error) {
      // Push delivery is best-effort; sending a DM must not fail because
      // the notification service is temporarily unavailable.
      debugPrint('GC message push was not delivered: $error');
    }
  }

  static Future<void> _registerCurrentToken() async {
    final user = _client.auth.currentUser;
    if (user == null) return;
    final token = await FirebaseMessaging.instance.getToken();
    if (token == null || token.isEmpty) return;
    await _client.from('gc_device_tokens').upsert({
      'user_id': user.id,
      'token': token,
      'platform': defaultTargetPlatform.name,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    }, onConflict: 'token');
  }

  static Future<void> _removeCurrentInstallationToken() async {
    final token = await FirebaseMessaging.instance.getToken();
    if (token == null) return;
    await _client.from('gc_device_tokens').delete().eq('token', token);
  }

  static Future<void> dispose() async {
    await _authSubscription?.cancel();
    await _tokenSubscription?.cancel();
    _authSubscription = null;
    _tokenSubscription = null;
    _initialized = false;
  }
}
