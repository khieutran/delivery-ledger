import 'package:flutter/foundation.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import '../../../../shared/widgets/admin_panel.dart';
import '../../../catalog/data/catalog_repository.dart';
import '../../data/order_input.dart';
import '../../data/orders_repository.dart';
import '../../data/xlsx_reader.dart';

typedef PickedFile = ({String name, Uint8List bytes});

/// Một dòng trong bảng xem trước.
class ImportRow {
  ImportRow({required this.check, required this.selected});

  OrderTableRow check;
  bool inFileDuplicate = false;
  bool serverDuplicate = false;
  bool selected;

  bool get isDuplicate => inFileDuplicate || serverDuplicate;
}

/// Đọc file, kiểm tra từng dòng, đánh dấu trùng, sửa dòng và lưu các dòng được chọn.
class ImportController extends ChangeNotifier {
  ImportController({required this.orders, required this.catalog, DateTime? today}) : _today = today;

  final OrdersRepository orders;
  final CatalogRepository catalog;
  final DateTime? _today;

  String? fileName;
  String? error;
  bool busy = false;
  List<ImportRow> rows = [];
  CatalogSnapshot? snapshot;
  OrderTableRowParser? _parser;

  int get selectedCount => rows.where((row) => row.selected).length;
  int get errorCount => rows.where((row) => !row.check.isValid).length;
  int get duplicateCount => rows.where((row) => row.isDuplicate).length;

  Future<void> open(PickedFile file) async {
    busy = true;
    error = null;
    fileName = file.name;
    rows = [];
    notifyListeners();
    try {
      final read = XlsxReader.read(file.bytes);
      final packages = await catalog.packagesList();
      final templates = await catalog.templatesList();
      final current = CatalogSnapshot(packages: packages, templates: templates);
      snapshot = current;
      final parser = OrderTableRowParser(
        packagePrices: current.packagePrices,
        templateNames: current.templateNames,
        now: _today,
      );
      _parser = parser;
      rows = [
        for (final row in read) ImportRow(check: parser.parse(row.cells, rowNumber: row.rowNumber), selected: false),
      ];
      await _markDuplicates(resetSelection: true);
    } on XlsxReadException catch (exception) {
      error = exception.message;
    } on Exception catch (exception) {
      error = errorMessage(exception);
    }
    busy = false;
    notifyListeners();
  }

  /// Trùng trong file: dòng sau trùng số chính và ngày với dòng trước. Trùng máy chủ: hỏi máy chủ.
  Future<void> _markDuplicates({required bool resetSelection}) async {
    final seen = <String>{};
    final lookup = <({String phone, DateTime date})>[];
    final lookupRows = <ImportRow>[];
    for (final row in rows) {
      final draft = row.check.draft;
      row.inFileDuplicate = false;
      row.serverDuplicate = false;
      if (draft.phones.isEmpty || draft.ceremonyDate == null) continue;
      row.inFileDuplicate = !seen.add('${draft.phones.first}|${draft.ceremonyDate}');
      lookup.add((phone: draft.phones.first, date: draft.ceremonyDate!));
      lookupRows.add(row);
    }
    if (lookup.isNotEmpty) {
      for (final index in await orders.checkDuplicates(lookup)) {
        lookupRows[index].serverDuplicate = true;
      }
    }
    for (final row in rows) {
      if (!row.check.isValid) {
        row.selected = false;
      } else if (resetSelection) {
        row.selected = !row.isDuplicate;
      }
    }
  }

  void toggle(ImportRow row) {
    if (!row.check.isValid) return;
    row.selected = !row.selected;
    notifyListeners();
  }

  Future<void> update(ImportRow row, OrderDraft draft) async {
    row.check = _parser!.evaluate(draft, rowNumber: row.check.rowNumber);
    if (row.check.isValid) row.selected = true;
    try {
      await _markDuplicates(resetSelection: false);
      if (row.isDuplicate) row.selected = false;
    } on Exception catch (exception) {
      error = errorMessage(exception);
    }
    notifyListeners();
  }

  /// Trả về số đơn đã lưu, hoặc null nếu lỗi.
  Future<int?> save() async {
    busy = true;
    error = null;
    notifyListeners();
    try {
      final selected = rows.where((row) => row.selected).toList();
      final saved = await orders.importOrders(
        fileName: fileName!,
        rowCount: rows.length,
        rows: [for (final row in selected) draftToInput(row.check.draft, snapshot!, source: 'EXCEL')],
      );
      busy = false;
      notifyListeners();
      return saved;
    } on Exception catch (exception) {
      error = errorMessage(exception);
      busy = false;
      notifyListeners();
      return null;
    }
  }
}
