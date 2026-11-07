import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:so_giao_hang_admin/features/catalog/data/catalog_repository.dart';
import 'package:so_giao_hang_admin/features/catalog/presentation/screens/catalog_page.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

class FakeCatalog implements CatalogRepository {
  List<CatalogPackage> packages = const [
    CatalogPackage(id: 'p1', name: 'Gói 1', priceVnd: 999000, isActive: true),
    CatalogPackage(id: 'p2', name: 'Gói Xe', priceVnd: 790000, isActive: false),
  ];
  List<CatalogTemplate> templates = const [
    CatalogTemplate(
      id: 't1',
      name: 'Nhà mới',
      isActive: true,
      items: [
        CatalogItem(name: 'Gà luộc', unit: 'con', quantity: 1),
        CatalogItem(name: 'Xôi', unit: 'dĩa', quantity: 1),
      ],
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

  @override
  Future<void> createPackage(String name, int priceVnd) async => calls.add('create $name $priceVnd');

  @override
  Future<void> updatePackage(String id, {String? name, int? priceVnd, bool? isActive}) async =>
      calls.add('update $id $name $priceVnd $isActive');

  @override
  Future<void> createTemplate(String name, List<CatalogItem> items) async =>
      calls.add('createTemplate $name ${items.length}');

  @override
  Future<void> updateTemplate(String id, {String? name, bool? isActive, List<CatalogItem>? items}) async =>
      calls.add('updateTemplate $id ${items?.map((item) => '${item.name}x${item.quantity}').join(',')}');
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
    expect(find.text('2 món'), findsOneWidget);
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
    expect(catalog.calls, ['create Gói Mới 1290000']);
  });

  testWidgets('sửa giá và ngừng dùng một gói', (tester) async {
    await show(tester);
    await tester.tap(find.byTooltip('Sửa Gói 1'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('package-price')), '1000000');
    await tester.tap(find.byKey(const Key('package-active')));
    await tester.tap(find.byKey(const Key('package-save')));
    await tester.pumpAndSettle();
    expect(catalog.calls, ['update p1 Gói 1 1000000 false']);
  });

  testWidgets('sửa hàng hóa của mẫu: thêm dòng rồi lưu', (tester) async {
    await show(tester);
    await tester.tap(find.byTooltip('Sửa Nhà mới'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('item-add')));
    await tester.pump();
    final names = find.byKey(const Key('item-name'));
    await tester.enterText(names.last, 'Trái cây');
    await tester.enterText(find.byKey(const Key('item-unit')).last, 'mâm');
    await tester.enterText(find.byKey(const Key('item-quantity')).last, '2');
    await tester.tap(find.byKey(const Key('template-save')));
    await tester.pumpAndSettle();
    expect(catalog.calls, ['updateTemplate t1 Gà luộcx1,Xôix1,Trái câyx2']);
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
}
