import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class AuthUser {
  const AuthUser({
    required this.id,
    required this.fullName,
    required this.phone,
    required this.role,
    required this.mustChangePassword,
  });

  factory AuthUser.fromJson(Map<String, dynamic> json) => AuthUser(
        id: json['id'] as String,
        fullName: json['fullName'] as String,
        phone: json['phone'] as String,
        role: json['role'] as String,
        mustChangePassword: json['mustChangePassword'] as bool,
      );

  final String id;
  final String fullName;
  final String phone;
  final String role;
  final bool mustChangePassword;

  Map<String, dynamic> toJson() => {
        'id': id,
        'fullName': fullName,
        'phone': phone,
        'role': role,
        'mustChangePassword': mustChangePassword,
      };
}

class StoredSession {
  const StoredSession({required this.token, required this.user});

  final String token;
  final AuthUser user;
}

abstract class SessionStore {
  Future<StoredSession?> read();
  Future<void> write(StoredSession session);
  Future<void> clear();
}

/// Lưu phiên vào vùng an toàn của nền tảng. Dữ liệu hỏng được coi như chưa đăng nhập.
class SecureSessionStore implements SessionStore {
  SecureSessionStore({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  static const _key = 'session';

  final FlutterSecureStorage _storage;

  @override
  Future<StoredSession?> read() async {
    final raw = await _storage.read(key: _key);
    if (raw == null) return null;
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return StoredSession(
        token: decoded['token'] as String,
        user: AuthUser.fromJson(decoded['user'] as Map<String, dynamic>),
      );
    } on Object {
      return null;
    }
  }

  @override
  Future<void> write(StoredSession session) {
    return _storage.write(
      key: _key,
      value: jsonEncode({'token': session.token, 'user': session.user.toJson()}),
    );
  }

  @override
  Future<void> clear() => _storage.delete(key: _key);
}
