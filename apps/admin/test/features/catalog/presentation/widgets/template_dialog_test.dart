import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:so_giao_hang_admin/features/catalog/data/catalog_repository.dart';
import 'package:so_giao_hang_admin/features/catalog/presentation/widgets/template_dialog.dart';

import '../../../../support/fake_catalog.dart';

// Hộp sửa mẫu: tên, ảnh, cách bày (specs/013 US2, contracts/ui.md).
const _template = CatalogTemplate(
  id: 't1',
  name: 'Cúng xe mới',
  isActive: true,
  steps: ['Trải khăn đỏ', 'Mâm trái cây ở giữa'],
  photos: [TemplatePhotoInfo(id: 'ph0', contentType: 'image/jpeg', sizeBytes: 1000)],
);

void main() {
  late FakeCatalogRepository catalog;
  bool? result;

  Future<void> show(WidgetTester tester, {CatalogTemplate? template, double textScale = 1}) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    result = null;
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: FilledButton(
                onPressed: () async => result = await showDialog<bool>(
                  context: context,
                  builder: (_) => TemplateDialog(repository: catalog, template: template),
                ),
                child: const Text('Mở'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Mở'));
    await tester.pumpAndSettle();
  }

  setUp(() => catalog = FakeCatalogRepository());

  /// Hộp thoại cuộn được: cuộn tới phần tử rồi mới chạm.
  Future<void> tap(WidgetTester tester, String key) async {
    final target = find.byKey(Key(key));
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
    await tester.tap(target);
    // Bước mới nhận con trỏ thì hộp thoại tự cuộn tới; chờ cuộn xong.
    await tester.pumpAndSettle();
  }

  testWidgets('sửa mẫu: thêm, xóa, kéo đổi thứ tự bước rồi lưu', (tester) async {
    await show(tester, template: _template);
    expect(find.text('Cách bày (2/20 bước)'), findsOneWidget);
    expect(find.byKey(const Key('template-photos')), findsOneWidget);

    await tap(tester, 'template-step-add');
    await tester.enterText(find.byKey(const Key('template-step-2')), 'Thắp nhang');
    expect(find.text('Cách bày (3/20 bước)'), findsOneWidget);

    await tap(tester, 'template-step-delete-0');
    expect(find.text('Cách bày (2/20 bước)'), findsOneWidget);

    // Kéo "Thắp nhang" (bước 2) lên đầu.
    await tester.ensureVisible(find.byKey(const Key('template-step-drag-1')));
    await tester.pumpAndSettle();
    await tester.drag(find.byKey(const Key('template-step-drag-1')), const Offset(0, -120));
    await tester.pumpAndSettle();

    await tap(tester, 'template-save');
    await tester.pumpAndSettle();
    expect(catalog.calls, ['updateTemplate t1 name=Cúng xe mới steps=Thắp nhang|Mâm trái cây ở giữa']);
    expect(result, isTrue);
  });

  testWidgets('bấm Thêm bước thì con trỏ vào ô mới; Enter ở bước cuối thêm bước kế tiếp', (tester) async {
    await show(tester, template: _template);
    expect(find.text('Mẫu chỉ còn ảnh và cách bày.'), findsOneWidget);
    await tap(tester, 'template-step-add');
    await tester.pumpAndSettle();
    final added = tester.widget<EditableText>(
      find.descendant(of: find.byKey(const Key('template-step-2')), matching: find.byType(EditableText)),
    );
    expect(added.focusNode.hasFocus, isTrue);
    await tester.enterText(find.byKey(const Key('template-step-2')), 'Thắp nhang');
    await tester.testTextInput.receiveAction(TextInputAction.next);
    await tester.pumpAndSettle();
    expect(find.text('Cách bày (4/20 bước)'), findsOneWidget);
    final next = tester.widget<EditableText>(
      find.descendant(of: find.byKey(const Key('template-step-3')), matching: find.byType(EditableText)),
    );
    expect(next.focusNode.hasFocus, isTrue);
  });

  testWidgets('bước trống bị bỏ khi lưu; đủ 20 bước thì tắt nút thêm', (tester) async {
    await show(tester, template: _template);
    for (var i = 0; i < 18; i++) {
      await tap(tester, 'template-step-add');
    }
    expect(find.text('Cách bày (20/20 bước)'), findsOneWidget);
    expect(tester.widget<OutlinedButton>(find.byKey(const Key('template-step-add'))).onPressed, isNull);
    await tap(tester, 'template-save');
    await tester.pumpAndSettle();
    expect(catalog.calls, ['updateTemplate t1 name=Cúng xe mới steps=Trải khăn đỏ|Mâm trái cây ở giữa']);
  });

  testWidgets('thêm mẫu mới gửi các bước; ảnh thêm sau khi đã lưu mẫu', (tester) async {
    await show(tester);
    expect(find.byKey(const Key('template-photos')), findsNothing);
    expect(find.text('Lưu mẫu rồi mở lại để thêm ảnh.'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('template-name')), 'Mẫu Mới');
    await tap(tester, 'template-step-add');
    await tester.enterText(find.byKey(const Key('template-step-0')), 'Bước một');
    await tap(tester, 'template-save');
    await tester.pumpAndSettle();
    expect(catalog.calls, ['createTemplate Mẫu Mới Bước một']);
  });

  testWidgets('đã đổi ảnh rồi bấm Hủy vẫn báo trang tải lại', (tester) async {
    await show(tester, template: _template);
    await tap(tester, 'template-photo-delete-0');
    await tester.pumpAndSettle();
    await tap(tester, 'template-photo-delete-confirm');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hủy'));
    await tester.pumpAndSettle();
    expect(result, isTrue);
  });

  testWidgets('không tràn ở 1280×800, kể cả chữ 1,5 lần', (tester) async {
    for (final scale in [1.0, 1.5]) {
      await show(tester, template: _template, textScale: scale);
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Hủy'));
      await tester.pumpAndSettle();
    }
  });
}
