import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:so_giao_hang_admin/features/catalog/data/catalog_repository.dart';
import 'package:so_giao_hang_admin/features/catalog/presentation/screens/catalog_page.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

class FakeCatalog implements CatalogRepository {
  List<CatalogPackage> packages = const [
    CatalogPackage(
      id: 'p1',
      name: 'Gói 1',
      priceVnd: 999000,
      isActive: true,
      items: [
        CatalogItem(name: 'Gà luộc', unit: 'con', quantity: 1),
        CatalogItem(name: 'Xôi', unit: 'dĩa', quantity: 1),
      ],
    ),
    CatalogPackage(id: 'p2', name: 'Gói Xe', priceVnd: 790000, isActive: false),
  ];
  List<CatalogTemplate> templates = const [
    CatalogTemplate(id: 't1', name: 'Nhà mới', isActive: true),
    CatalogTemplate(
      id: 't2',
      name: 'Cúng xe mới',
      isActive: true,
      steps: ['Trải khăn', 'Bày mâm'],
      photos: [TemplatePhotoInfo(id: 'ph1', contentType: 'image/jpeg', sizeBytes: 10)],
    ),
  ];
  Object? failure;
  final calls = <String>[];

  @override
  Future<List<CatalogPackage>> packagesList() async {
    if (failure != null) throw failure!;
    return packages;
  }

  @override
  Future<List<CatalogTemplate>> templatesList() async => templates;

  String _items(List<CatalogItem>? items) => items?.map((item) => '${item.name}x${item.quantity}').join(',') ?? '-';

  @override
  Future<void> createPackage(String name, int priceVnd, {List<CatalogItem> items = const []}) async =>
      calls.add('create $name $priceVnd ${_items(items)}');

  @override
  Future<void> updatePackage(
    String id, {
    String? name,
    int? priceVnd,
    bool? isActive,
    List<CatalogItem>? items,
  }) async => calls.add('update $id $name $priceVnd $isActive ${_items(items)}');

  @override
  Future<void> createTemplate(String name, {List<String> steps = const []}) async => calls.add('createTemplate $name');

  @override
  Future<void> updateTemplate(
    String id, {
    String? name,
    bool? isActive,
    List<String>? steps,
    List<String>? photoOrder,
  }) async => calls.add('updateTemplate $id $name');

  @override
  Future<TemplatePhotoInfo> uploadPhoto(String templateId, Uint8List bytes, String contentType) =>
      throw UnimplementedError();

  @override
  Future<void> deletePhoto(String templateId, String photoId) => throw UnimplementedError();

  @override
  Future<Uint8List> photoBytes(String photoId) => throw UnimplementedError();
}

void main() {
  late FakeCatalog catalog;

  Future<void> show(WidgetTester tester, {Size size = const Size(1280, 900), double textScale = 1}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
            child: Scaffold(body: CatalogPage(repository: catalog)),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  setUp(() => catalog = FakeCatalog());

  testWidgets('hiện gói với giá định dạng và gói ngừng dùng có nhãn', (tester) async {
    await show(tester);
    expect(find.text('Gói 1'), findsOneWidget);
    expect(find.text('999.000đ'), findsOneWidget);
    expect(find.text('Ngừng dùng'), findsOneWidget);
    expect(find.text('Nhà mới'), findsOneWidget);
    expect(find.text('2 món chuẩn'), findsOneWidget);
    expect(find.text('Chưa có ảnh hay hướng dẫn'), findsOneWidget);
    expect(find.text('1 ảnh · 2 bước'), findsOneWidget);
  });

  testWidgets('thêm gói kiểm tra tên và giá rồi gọi lưu', (tester) async {
    await show(tester);
    await tester.tap(find.byKey(const Key('add-package')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('package-save')));
    await tester.pumpAndSettle();
    expect(find.text('Nhập tên gói'), findsOneWidget);
    expect(find.text('Giá không hợp lệ'), findsOneWidget);
    expect(catalog.calls, isEmpty);

    await tester.enterText(find.byKey(const Key('package-name')), 'Gói Mới');
    await tester.enterText(find.byKey(const Key('package-price')), '1.290.000');
    await tester.tap(find.byKey(const Key('package-save')));
    await tester.pumpAndSettle();
    expect(catalog.calls, ['create Gói Mới 1290000 ']);
  });

  testWidgets('sửa giá và ngừng dùng một gói', (tester) async {
    await show(tester);
    await tester.tap(find.byTooltip('Sửa Gói 1'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('package-price')), '1000000');
    await tester.tap(find.byKey(const Key('package-active')));
    await tester.tap(find.byKey(const Key('package-save')));
    await tester.pumpAndSettle();
    expect(catalog.calls, ['update p1 Gói 1 1000000 false Gà luộcx1,Xôix1']);
  });

  testWidgets('sửa hàng chuẩn của gói: thêm, xóa, kéo đổi thứ tự rồi lưu (specs/013 FR-001)', (tester) async {
    await show(tester);
    await tester.tap(find.byTooltip('Sửa Gói 1'));
    await tester.pumpAndSettle();
    expect(find.text('Hàng chuẩn (2/40)'), findsOneWidget);
    await tester.tap(find.byKey(const Key('item-add')));
    await tester.pump();
    await tester.enterText(find.byKey(const Key('item-name')).last, 'Trái cây');
    await tester.enterText(find.byKey(const Key('item-unit')).last, 'mâm');
    await tester.enterText(find.byKey(const Key('item-quantity')).last, '2');
    await tester.tap(find.byTooltip('Xóa dòng 2'));
    await tester.pump();
    // Kéo "Trái cây" (dòng 2) lên đầu.
    final handle = find.byKey(const Key('item-drag')).last;
    await tester.drag(handle, const Offset(0, -200));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('package-save')));
    await tester.pumpAndSettle();
    expect(catalog.calls, ['update p1 Gói 1 999000 true Trái câyx2,Gà luộcx1']);
  });

  testWidgets('hộp sửa mẫu không còn bảng hàng, có dòng báo hàng đã chuyển sang gói', (tester) async {
    await show(tester);
    await tester.tap(find.byTooltip('Sửa Nhà mới'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('item-add')), findsNothing);
    expect(find.text('Danh sách hàng hóa của mẫu đã chuyển sang hàng chuẩn của gói'), findsOneWidget);
    await tester.tap(find.byKey(const Key('template-save')));
    await tester.pumpAndSettle();
    expect(catalog.calls, ['updateTemplate t1 Nhà mới']);
  });

  testWidgets('tải lỗi thì có lời báo và thử lại', (tester) async {
    catalog.failure = const ApiException('NETWORK', 'Mất mạng', 0);
    await show(tester);
    expect(find.text('Mất mạng'), findsOneWidget);
    catalog.failure = null;
    await tester.tap(find.text('Thử lại'));
    await tester.pumpAndSettle();
    expect(find.text('Gói 1'), findsOneWidget);
  });

  testWidgets('màn hẹp và chữ 1,5 lần không tràn', (tester) async {
    await show(tester, size: const Size(390, 844), textScale: 1.5);
    expect(tester.takeException(), isNull);
  });

  testWidgets('hộp sửa gói không tràn ở cửa sổ 1280×800', (tester) async {
    await show(tester, size: const Size(1280, 800));
    await tester.tap(find.byTooltip('Sửa Gói 1'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
