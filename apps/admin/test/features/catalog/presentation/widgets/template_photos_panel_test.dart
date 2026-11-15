import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:so_giao_hang_admin/features/catalog/data/catalog_repository.dart';
import 'package:so_giao_hang_admin/features/catalog/presentation/widgets/template_photos_panel.dart';

import '../../../../support/fake_catalog.dart';

// Khung "Ảnh mẫu (N/6)" trong hộp sửa mẫu (specs/013 US2, contracts/ui.md).
const _photo = TemplatePhotoInfo(id: 'ph0', contentType: 'image/jpeg', sizeBytes: 1000);

List<TemplatePhotoInfo> _photos(int count) => [
  for (var i = 0; i < count; i++) TemplatePhotoInfo(id: 'ph$i', contentType: 'image/jpeg', sizeBytes: 1000),
];

void main() {
  late FakeCatalogRepository catalog;
  PickedPhoto? next;
  var changes = 0;

  Future<void> show(WidgetTester tester, List<TemplatePhotoInfo> photos) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 680,
            child: TemplatePhotosPanel(
              repository: catalog,
              templateId: 't1',
              photos: photos,
              pickPhoto: () async => next,
              onChanged: () => changes++,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  setUp(() {
    catalog = FakeCatalogRepository();
    next = null;
    changes = 0;
  });

  testWidgets('hiện số ảnh và thêm ảnh PNG từ máy tính', (tester) async {
    await show(tester, [_photo]);
    expect(find.text('Ảnh mẫu (1/6)'), findsOneWidget);
    expect(find.text('JPEG, PNG · tối đa 3 MB/ảnh'), findsOneWidget);
    expect(find.byKey(const Key('template-photo-0')), findsOneWidget);

    next = (name: 'mau.PNG', bytes: Uint8List(2048));
    await tester.tap(find.byKey(const Key('template-photo-add')));
    await tester.pumpAndSettle();
    expect(catalog.calls, ['upload t1 2048 image/png']);
    expect(find.text('Ảnh mẫu (2/6)'), findsOneWidget);
    expect(changes, 1);
  });

  testWidgets('ảnh quá 3 MB báo lỗi, không gửi', (tester) async {
    await show(tester, const []);
    next = (name: 'to.jpg', bytes: Uint8List(3 * 1024 * 1024 + 1));
    await tester.tap(find.byKey(const Key('template-photo-add')));
    await tester.pumpAndSettle();
    expect(catalog.calls, isEmpty);
    expect(find.text('Ảnh quá 3 MB, chọn ảnh nhỏ hơn'), findsOneWidget);
  });

  testWidgets('file không phải JPEG hay PNG báo lỗi, không gửi', (tester) async {
    await show(tester, const []);
    next = (name: 'mau.gif', bytes: Uint8List(10));
    await tester.tap(find.byKey(const Key('template-photo-add')));
    await tester.pumpAndSettle();
    expect(catalog.calls, isEmpty);
    expect(find.text('Chỉ nhận ảnh JPEG hoặc PNG'), findsOneWidget);
  });

  testWidgets('đủ 6 ảnh thì tắt nút thêm', (tester) async {
    await show(tester, _photos(6));
    expect(find.text('Ảnh mẫu (6/6)'), findsOneWidget);
    final add = tester.widget<OutlinedButton>(find.byKey(const Key('template-photo-add')));
    expect(add.onPressed, isNull);
  });

  testWidgets('xóa ảnh phải hỏi lại', (tester) async {
    await show(tester, _photos(2));
    await tester.tap(find.byKey(const Key('template-photo-delete-1')));
    await tester.pumpAndSettle();
    expect(find.text('Xóa ảnh này khỏi mẫu?'), findsOneWidget);
    await tester.tap(find.text('Hủy'));
    await tester.pumpAndSettle();
    expect(catalog.calls, isEmpty);

    await tester.tap(find.byKey(const Key('template-photo-delete-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('template-photo-delete-confirm')));
    await tester.pumpAndSettle();
    expect(catalog.calls, ['deletePhoto t1 ph1']);
    expect(find.text('Ảnh mẫu (1/6)'), findsOneWidget);
  });

  testWidgets('kéo ảnh để đổi thứ tự thì lưu thứ tự mới', (tester) async {
    await show(tester, _photos(3));
    final handle = find.byKey(const Key('template-photo-drag-2'));
    await tester.drag(handle, const Offset(-700, 0));
    await tester.pumpAndSettle();
    expect(catalog.calls, ['updateTemplate t1 order=ph2,ph0,ph1']);
  });
}
