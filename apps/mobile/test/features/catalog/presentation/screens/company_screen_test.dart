import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:so_giao_hang/features/catalog/data/catalog_cache.dart';
import 'package:so_giao_hang/features/catalog/data/catalog_repository.dart';
import 'package:so_giao_hang/features/catalog/presentation/controllers/catalog_controller.dart';
import 'package:so_giao_hang/features/catalog/presentation/screens/company_screen.dart';

import '../../../../support/test_app.dart';
import '../../data/catalog_models_test.dart' show catalogJson;
import '../../data/catalog_repository_test.dart' show CatalogApi;

void main() {
  late Box<dynamic> box;
  late CatalogApi api;
  late CatalogController controller;
  final opened = <Uri>[];

  setUp(() async {
    box = await Hive.openBox<dynamic>('company_screen_test', bytes: Uint8List(0));
    api = CatalogApi();
    opened.clear();
    controller = CatalogController(CatalogRepository(api: api, token: () => 't', cache: CatalogCache(box)));
  });
  tearDown(() async {
    controller.dispose();
    await box.close();
  });

  Future<bool> launch(Uri uri) async {
    opened.add(uri);
    return true;
  }

  testWidgets('ba dòng thông tin; Gọi mở tel:, Chỉ đường mở Google Maps', (tester) async {
    await pumpScreen(tester, CompanyScreen(controller: controller, launch: launch));
    expect(find.text('Công ty Mẫu'), findsOneWidget);
    expect(find.text('1 Đường Mẫu, Quận 1'), findsOneWidget);
    expect(find.text('0900 000 100'), findsOneWidget);
    await tester.tap(find.byKey(const Key('company-call')));
    await tester.tap(find.byKey(const Key('company-directions')));
    expect(opened.first, Uri(scheme: 'tel', path: '0900000100'));
    expect(opened.last.host, 'www.google.com');
    expect(opened.last.queryParameters['query'], '1 Đường Mẫu, Quận 1');
  });

  testWidgets('chưa có số thì ghi "Chưa có" và nút Gọi tắt', (tester) async {
    api.catalog = catalogJson(phone: '');
    await pumpScreen(tester, CompanyScreen(controller: controller, launch: launch));
    expect(find.text('Chưa có'), findsOneWidget);
    expect(tester.widget<FilledButton>(find.byKey(const Key('company-call'))).onPressed, isNull);
  });

  testWidgets('màn 320 điểm, chữ 1,5 lần không tràn', (tester) async {
    await pumpScreen(
      tester,
      CompanyScreen(controller: controller, launch: launch),
      size: const Size(320, 640),
      textScale: 1.5,
    );
    expect(tester.takeException(), isNull);
  });
}
