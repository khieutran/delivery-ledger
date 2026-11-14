import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:so_giao_hang/features/catalog/data/catalog_cache.dart';
import 'package:so_giao_hang/features/catalog/data/catalog_repository.dart';
import 'package:so_giao_hang/features/catalog/presentation/screens/template_screen.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import '../../../../support/test_app.dart';
import '../../data/catalog_models_test.dart' show templateJson;
import '../../data/catalog_repository_test.dart' show CatalogApi;

/// Ảnh PNG 1×1 thật để `Image.memory` vẽ được.
final _png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=',
);

class _PhotoApi extends CatalogApi {
  @override
  Future<Uint8List> bytes(String path, {String? token}) async {
    if (offline) throw const ConnectionException();
    paths.add(path);
    return _png;
  }
}

void main() {
  late Box<dynamic> box;
  late _PhotoApi api;
  late CatalogCache cache;
  late CatalogRepository repository;

  setUp(() async {
    box = await Hive.openBox<dynamic>('template_screen_test', bytes: Uint8List(0));
    api = _PhotoApi();
    // 09:05 giờ Việt Nam.
    cache = CatalogCache(box, now: () => DateTime.utc(2026, 11, 14, 2, 5));
    repository = CatalogRepository(api: api, token: () => 't', cache: cache);
  });
  tearDown(() => box.close());

  Future<void> show(WidgetTester tester, {Size size = const Size(390, 844), double textScale = 1}) => pumpScreen(
    tester,
    TemplateScreen(repository: repository, templateId: 't1', title: 'Cúng xe mới'),
    size: size,
    textScale: textScale,
  );

  testWidgets('ảnh lướt được có số 1/3 và ảnh nhỏ; các bước đánh số', (tester) async {
    await show(tester);
    expect(find.text('Mẫu bày trí · 3 ảnh · 3 bước'), findsOneWidget);
    expect(find.byKey(const Key('template-gallery')), findsOneWidget);
    expect(find.text('1/3'), findsOneWidget);
    expect(find.byKey(const Key('template-thumb-2')), findsOneWidget);

    await tester.tap(find.byKey(const Key('template-thumb-2')));
    await settle(tester);
    expect(find.text('3/3'), findsOneWidget);

    final steps = find.byKey(const Key('template-steps'));
    expect(find.descendant(of: steps, matching: find.text('Trải khăn đỏ lên bàn')), findsOneWidget);
    expect(find.descendant(of: steps, matching: find.text('3')), findsOneWidget);
    expect(find.text('Mẫu chỉ hướng dẫn cách bày. Hàng cần mang theo xem ở khung Hàng hóa của đơn.'), findsOneWidget);
    expect(find.byKey(const Key('info-offline')), findsNothing);
  });

  testWidgets('bấm ảnh mở xem toàn màn hình, có nút đóng', (tester) async {
    await show(tester);
    await tester.tap(find.byKey(const Key('template-photo-0')));
    await settle(tester);
    expect(find.byKey(const Key('template-photo-full')), findsOneWidget);
    expect(find.byType(InteractiveViewer), findsOneWidget);
    await tester.tap(find.byKey(const Key('template-photo-close')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('template-photo-full')), findsNothing);
  });

  testWidgets('mẫu chưa có ảnh và bước nào', (tester) async {
    api.template = templateJson(steps: const [], photoIds: const []);
    await show(tester);
    expect(find.text('Chưa có ảnh hay hướng dẫn cho mẫu này'), findsOneWidget);
    expect(find.byKey(const Key('template-gallery')), findsNothing);
    expect(find.byKey(const Key('template-steps')), findsNothing);
  });

  testWidgets('mất mạng có bản lưu: hiện bản lưu, giờ lưu theo giờ Việt Nam; ảnh chưa lưu ghi "Ảnh chưa tải"', (
    tester,
  ) async {
    await cache.putTemplate(templateJson());
    await cache.putPhoto('ph1', _png);
    api.offline = true;
    await show(tester);
    expect(find.text('Chưa có mạng · số liệu lúc 09:05'), findsOneWidget);
    expect(find.byKey(const Key('info-offline')), findsOneWidget);
    expect(find.text('Ảnh chưa tải'), findsNothing);
    await tester.tap(find.byKey(const Key('template-thumb-1')));
    await tester.pumpAndSettle();
    expect(find.text('Ảnh chưa tải'), findsWidgets);
  });

  testWidgets('mất mạng và chưa từng tải', (tester) async {
    api.offline = true;
    await show(tester);
    expect(find.text('Chưa có mạng. Cần có mạng để xem lần đầu.'), findsOneWidget);
    api.offline = false;
    await tester.tap(find.text('Thử lại'));
    await settle(tester);
    expect(find.text('1/3'), findsOneWidget);
  });

  testWidgets('màn 320 điểm, chữ 1,5 lần không tràn', (tester) async {
    await show(tester, size: const Size(320, 640), textScale: 1.5);
    expect(tester.takeException(), isNull);
    await tester.drag(find.byType(ListView).first, const Offset(0, -900));
    await settle(tester);
    expect(tester.takeException(), isNull);
  });
}
