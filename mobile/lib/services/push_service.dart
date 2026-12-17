import 'dart:io' show Platform;
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'auth_service.dart';

/// Push notifications from Friday (briefing, reminders, job emails, weekly report) through Firebase.
/// If Firebase isn't set up yet (no google-services.json), the app still works; it just gets no pushes.
class PushService extends GetxService {
  final unread = 0.obs;
  /// Bumped when a push arrives while the app is open, so lists can refresh.
  final received = 0.obs;
  /// Set when the user opens the app by tapping a notification.
  final opened = Rxn<RemoteMessage>();
  bool _ready = false;
  String? _token;

  Future<PushService> init() async {
    try {
      await Firebase.initializeApp();
      _ready = true;
      FirebaseMessaging.onMessage.listen((m) {
        received.value++;
        unread.value++;
        final n = m.notification;
        if (n != null) {
          Get.snackbar(n.title ?? 'Friday', n.body ?? '', snackPosition: SnackPosition.TOP, duration: const Duration(seconds: 5));
        }
      });
      FirebaseMessaging.onMessageOpenedApp.listen((m) => opened.value = m);
      final initial = await FirebaseMessaging.instance.getInitialMessage();
      if (initial != null) opened.value = initial;
      FirebaseMessaging.instance.onTokenRefresh.listen(_send);
    } catch (e) {
      debugPrint('Push notifications are off: $e');
    }
    return this;
  }

  /// Call after signing in: asks permission and tells Friday where to push.
  Future<void> register() async {
    if (!_ready) return;
    try {
      final settings = await FirebaseMessaging.instance.requestPermission();
      if (settings.authorizationStatus == AuthorizationStatus.denied) return;
      final token = await FirebaseMessaging.instance.getToken();
      if (token != null) await _send(token);
    } catch (e) {
      debugPrint('Could not register for push: $e');
    }
  }

  Future<void> _send(String token) async {
    final auth = Get.find<AuthService>();
    if (!auth.isLoggedIn) return;
    _token = token;
    await auth.friday.registerDevice(token, Platform.isIOS ? 'ios' : 'android');
  }

  /// Call before signing out, so the phone stops getting this account's notifications.
  Future<void> unregister() async {
    final token = _token;
    if (!_ready || token == null) return;
    _token = null; // first, so an expired session can't loop back here
    try {
      await Get.find<AuthService>().friday.unregisterDevice(token);
    } catch (_) {/* signing out anyway */}
  }
}
