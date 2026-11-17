import 'dart:async';

import 'package:hive/hive.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import 'messaging_gateway.dart';

export 'messaging_gateway.dart' show MessagingGateway, PushMessage, FirebaseMessagingGateway;

class PushService {
  PushService({
    required this.gateway,
    required this.api,
    required this.prefs,
    required this.sessionToken,
    required this.platform,
    required this.onRoute,
    required this.onBanner,
    required this.onReload,
  });
  final MessagingGateway gateway;
  final ApiClient api;
  final Box<dynamic> prefs;
  final String? Function() sessionToken;
  final String platform;
  void Function(String) onRoute;
  void Function(String) onBanner;
  void Function() onReload;
  StreamSubscription<String>? _tokenSubscription;
  StreamSubscription<PushMessage>? _messageSubscription, _openedSubscription;
  String? _deviceToken;
  bool _available = false;
  bool _started = false;
  bool _active = false;

  Future<void> start() async {
    if (_started) return;
    _started = true;
    try {
      await gateway.initialize();
      _available = true;
      _tokenSubscription = gateway.onTokenRefresh.listen((token) => _register(token));
      _messageSubscription = gateway.onMessage.listen((message) {
        onBanner(message.title);
        onReload();
      });
      _openedSubscription = gateway.onMessageOpenedApp.listen((message) => _route(message.route));
      final initial = await gateway.getInitialMessage();
      if (initial != null) _route(initial.route);
    } catch (_) {
      // Thiếu cấu hình Firebase (máy khác, CI) có thể ném cả Error: app vẫn chạy, chỉ không có thông báo đẩy.
      _available = false;
    }
  }

  Future<void> signedIn() async {
    if (!_available || sessionToken() == null) return;
    _active = true;
    try {
      if (!await gateway.requestPermission()) {
        if (prefs.get('denied_reminded') != true) {
          await prefs.put('denied_reminded', true);
          onBanner('Bạn sẽ không nhận được thông báo khi tắt quyền thông báo.');
        }
        return;
      }
      final token = await gateway.getToken();
      if (token != null) await _register(token);
    } on Exception {
      // Firebase không cấu hình hoặc mất mạng: chức năng đơn hàng vẫn hoạt động.
    }
  }

  Future<void> _register(String token) async {
    final session = sessionToken();
    if (!_active || session == null || token.isEmpty || token == _deviceToken) return;
    try {
      if (_deviceToken != null) {
        await api.request('DELETE', '/me/devices/${Uri.encodeComponent(_deviceToken!)}', token: session);
      }
      await api.request('POST', '/me/devices', token: session, body: {'token': token, 'platform': platform});
      _deviceToken = token;
    } on Exception {
      // Lần đăng nhập tiếp theo hoặc token mới sẽ thử lại.
    }
  }

  Future<void> beforeLogout() async {
    _active = false;
    final token = _deviceToken;
    final session = sessionToken();
    _deviceToken = null;
    if (token == null || session == null) return;
    try {
      await api.request('DELETE', '/me/devices/${Uri.encodeComponent(token)}', token: session);
    } on Exception {
      // Backend xóa thiết bị cùng phiên khi phiên hết hiệu lực.
    }
  }

  void _route(String route) {
    if (route == 'orders' ||
        RegExp(r'^orders\?date=\d{4}-\d{2}-\d{2}$').hasMatch(route) ||
        (route.startsWith('order/') && route.length > 6) ||
        // Thông báo công ty (specs/013 US3): chỉ nhận id gọn, bỏ route lạ.
        RegExp(r'^announcement/[0-9A-Za-z-]{1,64}$').hasMatch(route) ||
        // Nhắc và đổi lịch làm việc (specs/014 US4): mở đúng tuần.
        RegExp(r'^schedule\?week=\d{4}-\d{2}-\d{2}$').hasMatch(route)) {
      onRoute(route);
    }
  }

  Future<void> dispose() async {
    await _tokenSubscription?.cancel();
    await _messageSubscription?.cancel();
    await _openedSubscription?.cancel();
  }
}
