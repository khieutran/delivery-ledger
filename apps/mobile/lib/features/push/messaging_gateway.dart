import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

class PushMessage {
  const PushMessage({required this.title, required this.route});
  final String title;
  final String route;
  factory PushMessage.fromRemote(RemoteMessage message) =>
      PushMessage(title: message.notification?.title ?? 'Thông báo đơn hàng', route: message.data['route'] ?? 'orders');
}

abstract class MessagingGateway {
  Future<void> initialize();
  Future<bool> requestPermission();
  Future<String?> getToken();
  Future<PushMessage?> getInitialMessage();
  Stream<String> get onTokenRefresh;
  Stream<PushMessage> get onMessage;
  Stream<PushMessage> get onMessageOpenedApp;
}

class FirebaseMessagingGateway implements MessagingGateway {
  @override
  Future<void> initialize() => Firebase.initializeApp().then((_) {});
  @override
  Future<bool> requestPermission() async {
    final settings = await FirebaseMessaging.instance.requestPermission();
    return settings.authorizationStatus == AuthorizationStatus.authorized ||
        settings.authorizationStatus == AuthorizationStatus.provisional;
  }

  // Backend gửi qua FCM HTTP v1 bằng `message.token`, nên cần mã đăng ký FCM kiểu cũ.
  // `register()`/`onRegistered` mới trả FID, chưa dùng tới cho tới khi backend đổi cách gửi.
  @override
  // ignore: deprecated_member_use
  Future<String?> getToken() => FirebaseMessaging.instance.getToken();
  @override
  Future<PushMessage?> getInitialMessage() async {
    final message = await FirebaseMessaging.instance.getInitialMessage();
    return message == null ? null : PushMessage.fromRemote(message);
  }

  @override
  // ignore: deprecated_member_use
  Stream<String> get onTokenRefresh => FirebaseMessaging.instance.onTokenRefresh;
  @override
  Stream<PushMessage> get onMessage => FirebaseMessaging.onMessage.map(PushMessage.fromRemote);
  @override
  Stream<PushMessage> get onMessageOpenedApp => FirebaseMessaging.onMessageOpenedApp.map(PushMessage.fromRemote);
}
