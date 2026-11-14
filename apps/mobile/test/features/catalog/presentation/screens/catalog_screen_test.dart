import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:so_giao_hang/features/catalog/data/catalog_cache.dart';
import 'package:so_giao_hang/features/catalog/data/catalog_repository.dart';
import 'package:so_giao_hang/features/catalog/presentation/controllers/catalog_controller.dart';
import 'package:so_giao_hang/features/catalog/presentation/screens/catalog_screen.dart';
import 'package:so_giao_hang/features/catalog/presentation/screens/package_screen.dart';
import 'package:so_giao_hang/features/catalog/presentation/screens/template_screen.dart';

import '../../../../support/test_app.dart';
import '../../data/catalog_models_test.dart' show catalogJson;
import '../../data/catalog_repository_test.dart' show CatalogApi;

void main() {
  late Box<dynamic> box;
  late CatalogApi api;
  late CatalogController controller;

  setUp(() async {
    box = await Hive.openBox<dynamic>('catalog_screen_test', bytes: Uint8List(0));
    api = CatalogApi();
    controller = CatalogController(
      CatalogRepository(
        api: api,
        token: () => 't',
        cache: CatalogCache(box, now: () => DateTime.utc(2026, 11, 14, 2, 5)),
      ),
    );
  });
  tearDown(() async {
    controller.dispose();
    await box.close();
  });

  testWidgets('hai tab con có số lượng; gói ghi số món chuẩn và giá', (tester) async {
    await pumpScreen(tester, CatalogScreen(controller: controller));
    expect(find.text('Gói (3)'), findsOneWidget);
    expect(find.text('Mẫu bày trí (3)'), findsOneWidget);
    expect(find.text('2 món chuẩn'), findsOneWidget);
    expect(find.text('1.000.000đ'), findsOneWidget);
    await tester.tap(find.byKey(const Key('catalog-package-p1')));
    await settle(tester);
    expect(find.byType(PackageScreen), findsOneWidget);
  });

  testWidgets('tìm không dấu: "xe" chỉ còn mẫu có "xe"; "day thang" ra "Đầy tháng"; không có thì báo', (tester) async {
    await pumpScreen(tester, CatalogScreen(controller: controller));
    await tester.tap(find.byKey(const Key('catalog-templates')));
    await settle(tester);
    expect(find.text('1 ảnh · 2 bước'), findsOneWidget);
    expect(find.text('Chưa có ảnh hay hướng dẫn'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('catalog-search')), 'xe');
    await settle(tester);
    expect(find.byKey(const Key('catalog-template-t1')), findsOneWidget);
    expect(find.byKey(const Key('catalog-template-t3')), findsNothing);
    await tester.enterText(find.byKey(const Key('catalog-search')), 'DAY THANG');
    await settle(tester);
    expect(find.text('Đầy tháng bé gái'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('catalog-search')), 'zzz');
    await settle(tester);
    expect(find.text('Không có mẫu nào khớp'), findsOneWidget);
    await tester.tap(find.byKey(const Key('catalog-packages')));
    await settle(tester);
    expect(find.text('Không có gói nào khớp'), findsOneWidget);
  });

  testWidgets('bấm mẫu mở màn mẫu', (tester) async {
    await pumpScreen(tester, CatalogScreen(controller: controller));
    await tester.tap(find.byKey(const Key('catalog-templates')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('catalog-template-t3')));
    await settle(tester);
    expect(find.byType(TemplateScreen), findsOneWidget);
  });

  testWidgets('mất mạng và chưa có bản lưu thì báo', (tester) async {
    api.offline = true;
    await pumpScreen(tester, CatalogScreen(controller: controller));
    expect(find.text('Chưa có mạng. Cần có mạng để xem lần đầu.'), findsOneWidget);
  });

  testWidgets('mất mạng có bản lưu thì hiện kèm giờ Việt Nam', (tester) async {
    await CatalogCache(box, now: () => DateTime.utc(2026, 11, 14, 2, 5)).putCatalog(catalogJson());
    api.offline = true;
    await pumpScreen(tester, CatalogScreen(controller: controller));
    expect(find.text('Chưa có mạng · số liệu lúc 09:05'), findsOneWidget);
    expect(find.text('Gói (3)'), findsOneWidget);
  });

  testWidgets('màn 320 điểm, chữ 1,5 lần không tràn', (tester) async {
    await pumpScreen(tester, CatalogScreen(controller: controller), size: const Size(320, 640), textScale: 1.5);
    expect(tester.takeException(), isNull);
    await tester.tap(find.byKey(const Key('catalog-templates')));
    await settle(tester);
    expect(tester.takeException(), isNull);
  });
}
