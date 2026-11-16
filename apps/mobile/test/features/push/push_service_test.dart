import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:so_giao_hang/features/push/push_service.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

class FakeMessaging implements MessagingGateway {
  bool failInit = false;
  bool granted = true;
  String? currentToken = 'device-token';
  PushMessage? initial;
  final refreshes = StreamController<String>.broadcast();
  final foreground = StreamController<PushMessage>.broadcast();
  final opened = StreamController<PushMessage>.broadcast();
  @override
  Future<void> initialize() async {
    if (failInit) throw StateError('no config');
  }

  @override
  Future<bool> requestPermission() async => granted;
  @override
  Future<String?> getToken() async => currentToken;
  @override
  Future<PushMessage?> getInitialMessage() async => initial;
  @override
  Stream<String> get onTokenRefresh => refreshes.stream;
  @override
  Stream<PushMessage> get onMessage => foreground.stream;
  @override
  Stream<PushMessage> get onMessageOpenedApp => opened.stream;
}

class DeviceApi implements ApiClient {
  @override
  void Function()? onUnauthorized;
  final calls = <String>[];
  final bodies = <Object?>[];
  @override
  Future<dynamic> request(String method, String path, {String? token, Object? body}) async {
    calls.add('$method $path $token');
    bodies.add(body);
    return null;
  }
}

void main() {
  late Directory directory;
  late Box<dynamic> prefs;
  late FakeMessaging messaging;
  late DeviceApi api;
  late PushService service;
  final routes = <String>[];
  final banners = <String>[];
  var reloads = 0;
  setUp(() async {
    directory = await Directory.systemTemp.createTemp('push_test');
    Hive.init(directory.path);
    prefs = await Hive.openBox<dynamic>('push_preferences');
    messaging = FakeMessaging();
    api = DeviceApi();
    routes.clear();
    banners.clear();
    reloads = 0;
    service = PushService(
      gateway: messaging,
      api: api,
      prefs: prefs,
      sessionToken: () => 'session-token',
      platform: 'ANDROID',
      onRoute: routes.add,
      onBanner: banners.add,
      onReload: () => reloads++,
    );
  });
  tearDown(() async {
    await service.dispose();
    await messaging.refreshes.close();
    await messaging.foreground.close();
    await messaging.opened.close();
    await Hive.close();
    await directory.delete(recursive: true);
  });

  test('thiếu Firebase vẫn dùng app và không đăng ký máy', () async {
    messaging.failInit = true;
    await service.start();
    await service.signedIn();
    expect(api.calls, isEmpty);
  });

  test('đăng nhập đăng ký, token mới gửi lại, đăng xuất hủy đăng ký', () async {
    await service.start();
    await service.signedIn();
    expect(api.calls.first, 'POST /me/devices session-token');
    expect(api.bodies.first, {'token': 'device-token', 'platform': 'ANDROID'});
    messaging.refreshes.add('new-token');
    await Future<void>.delayed(Duration.zero);
    expect(api.bodies.last, {'token': 'new-token', 'platform': 'ANDROID'});
    await service.beforeLogout();
    expect(api.calls.last, 'DELETE /me/devices/new-token session-token');
    messaging.refreshes.add('after-logout');
    await Future<void>.delayed(Duration.zero);
    expect(api.calls.last, 'DELETE /me/devices/new-token session-token');
  });

  test('từ chối quyền chỉ nhắc một lần', () async {
    messaging.granted = false;
    await service.start();
    await service.signedIn();
    await service.signedIn();
    expect(banners.where((text) => text.contains('không nhận được thông báo')).length, 1);
  });

  test('thông báo mở app hiện băng và tải lại; bấm mở route', () async {
    messaging.initial = const PushMessage(title: 'Đơn mới', route: 'orders?date=2026-11-12');
    await service.start();
    expect(routes, ['orders?date=2026-11-12']);
    messaging.foreground.add(const PushMessage(title: 'Có đơn mới', route: 'orders'));
    messaging.opened.add(const PushMessage(title: 'Đơn đổi', route: 'order/a'));
    await Future<void>.delayed(Duration.zero);
    expect(banners, contains('Có đơn mới'));
    expect(reloads, 1);
    expect(routes.last, 'order/a');
  });

  test('thông báo công ty mở route announcement/<uuid>; route lạ bị bỏ (specs/013 US3)', () async {
    await service.start();
    messaging.opened.add(
      const PushMessage(title: 'Thông báo mới', route: 'announcement/3f2a1c9e-0b7d-4e55-9a10-2c7d6e8f9a01'),
    );
    messaging.opened.add(const PushMessage(title: 'Lạ', route: 'announcement/../../x'));
    messaging.opened.add(const PushMessage(title: 'Lạ', route: 'announcement/'));
    await Future<void>.delayed(Duration.zero);
    expect(routes, ['announcement/3f2a1c9e-0b7d-4e55-9a10-2c7d6e8f9a01']);
  });

  test('nhắc và đổi lịch mở route schedule?week=<thứ Hai>; route lạ bị bỏ (specs/014 US4)', () async {
    await service.start();
    messaging.opened.add(const PushMessage(title: 'Đăng ký lịch tuần sau', route: 'schedule?week=2026-11-16'));
    messaging.opened.add(const PushMessage(title: 'Lạ', route: 'schedule?week=16/11'));
    messaging.opened.add(const PushMessage(title: 'Lạ', route: 'schedule?week=2026-11-16&x=1'));
    await Future<void>.delayed(Duration.zero);
    expect(routes, ['schedule?week=2026-11-16']);
  });
}
