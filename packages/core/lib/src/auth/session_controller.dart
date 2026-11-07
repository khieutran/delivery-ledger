import 'package:flutter/foundation.dart';

import '../network/api_client.dart';
import 'session_store.dart';

enum SessionStatus { unknown, signedOut, mustChangePassword, signedIn }

enum SignedOutReason { none, sessionExpired }

/// Giữ trạng thái đăng nhập của một ứng dụng.
class SessionController extends ChangeNotifier {
  SessionController({
    required ApiClient api,
    required SessionStore store,
    required this.app,
  })  : _api = api,
        _store = store {
    _api.onUnauthorized = _expire;
  }

  final ApiClient _api;
  final SessionStore _store;

  /// `ADMIN_WEB` hoặc `COURIER_APP`.
  final String app;

  SessionStatus _status = SessionStatus.unknown;
  SignedOutReason _signedOutReason = SignedOutReason.none;
  String? _token;
  AuthUser? _user;

  SessionStatus get status => _status;
  SignedOutReason get signedOutReason => _signedOutReason;
  AuthUser? get user => _user;
  String? get token => _token;

  Future<void> start() async {
    final stored = await _store.read();
    if (stored == null) {
      _setSignedOut(SignedOutReason.none);
      return;
    }
    _token = stored.token;
    _setUser(stored.user);
    await refresh();
  }

  /// Ném [ApiException] hoặc [ConnectionException] để màn hình hiện lỗi.
  Future<void> login(String phone, String password) async {
    final result = await _api.request(
      'POST',
      '/auth/login',
      body: {'phone': phone, 'password': password, 'app': app},
    ) as Map<String, dynamic>;

    final user = AuthUser.fromJson(result['user'] as Map<String, dynamic>);
    _token = result['token'] as String;
    await _store.write(StoredSession(token: _token!, user: user));
    _setUser(user);
  }

  Future<void> logout() async {
    final token = _token;
    try {
      if (token != null) await _api.request('POST', '/auth/logout', token: token);
    } on Exception {
      // Vẫn đăng xuất trên máy khi không gọi được backend.
    }
    await _clear(SignedOutReason.none);
  }

  /// Ném [ApiException] hoặc [ConnectionException] để màn hình hiện lỗi.
  Future<void> changePassword(String currentPassword, String newPassword) async {
    final token = _token;
    final user = _user;
    if (token == null || user == null) return;

    await _api.request(
      'POST',
      '/me/password',
      token: token,
      body: {'currentPassword': currentPassword, 'newPassword': newPassword},
    );

    final updated = AuthUser(
      id: user.id,
      fullName: user.fullName,
      phone: user.phone,
      role: user.role,
      mustChangePassword: false,
    );
    await _store.write(StoredSession(token: token, user: updated));
    _setUser(updated);
  }

  /// Lỗi mạng giữ nguyên phiên; 401 đưa về màn hình đăng nhập.
  Future<void> refresh() async {
    final token = _token;
    if (token == null) return;
    try {
      final result = await _api.request('GET', '/me', token: token) as Map<String, dynamic>;
      final user = AuthUser.fromJson(result);
      await _store.write(StoredSession(token: token, user: user));
      _setUser(user);
    } on ConnectionException {
      return;
    } on ApiException catch (error) {
      if (error.statusCode == 401) await _clear(SignedOutReason.sessionExpired);
    }
  }

  void _expire() {
    if (_token != null) _clear(SignedOutReason.sessionExpired);
  }

  Future<void> _clear(SignedOutReason reason) async {
    _token = null;
    await _store.clear();
    _setSignedOut(reason);
  }

  void _setUser(AuthUser user) {
    _user = user;
    _signedOutReason = SignedOutReason.none;
    _status = user.mustChangePassword ? SessionStatus.mustChangePassword : SessionStatus.signedIn;
    notifyListeners();
  }

  void _setSignedOut(SignedOutReason reason) {
    _user = null;
    _signedOutReason = reason;
    _status = SessionStatus.signedOut;
    notifyListeners();
  }
}
