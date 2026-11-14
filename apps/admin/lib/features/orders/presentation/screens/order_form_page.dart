import 'package:flutter/material.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import '../../../../shared/widgets/admin_panel.dart';
import '../../../../shared/widgets/men_lam.dart';
import '../../../../shared/widgets/items_editor.dart';
import '../../../catalog/data/catalog_repository.dart';
import '../../data/order_input.dart';
import '../../data/order_models.dart';
import '../../data/orders_repository.dart';
import '../widgets/message_panel.dart';
import '../widgets/completion_section.dart';
import '../widgets/order_history.dart';
import '../widgets/order_labels.dart';

const _fieldWidth = 300.0;

/// Tạo đơn bằng tay hoặc dán tin nhắn; sửa và hủy đơn chưa hủy, xem lịch sử. Trả về true khi đã lưu hoặc hủy.
class OrderFormPage extends StatefulWidget {
  const OrderFormPage({super.key, required this.orders, required this.catalog, this.order});

  final OrdersRepository orders;
  final CatalogRepository catalog;
  final OrderSummary? order;

  @override
  State<OrderFormPage> createState() => _OrderFormPageState();
}

class _OrderFormPageState extends State<OrderFormPage> {
  final _form = GlobalKey<FormState>();
  final _message = TextEditingController();
  final _name = TextEditingController();
  final _phones = TextEditingController();
  final _address = TextEditingController();
  final _time = TextEditingController();
  final _price = TextEditingController();
  final _deposit = TextEditingController(text: '0');
  final _gifts = TextEditingController();
  final _note = TextEditingController();
  final List<ItemRow> _items = [];
  String _district = 'Chưa rõ';
  String? _package;
  String? _template;
  DateTime? _date;
  bool _dateMissing = false;
  bool _fromMessage = false;
  bool _itemsTouched = false;
  bool _saving = false;
  String? _error;
  CatalogSnapshot? _catalog;

  /// Lịch sử của đơn đang sửa, đọc lại từ máy chủ.
  List<OrderEvent> _events = const [];

  OrderSummary? get _order => widget.order;

  /// Đơn đã hủy hoặc đã hoàn thành (đã tính tiền) không sửa được; máy chủ cũng từ chối.
  bool get _readOnly => (_order?.isCancelled ?? false) || _order?.status == 'COMPLETED';

  /// Chi tiết đơn vừa tải (có bản hoàn thành từ Phase 6).
  OrderSummary? _detail;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    for (final controller in [_message, _name, _phones, _address, _time, _price, _deposit, _gifts, _note]) {
      controller.dispose();
    }
    for (final row in _items) {
      row.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final packages = await widget.catalog.packagesList();
      final templates = await widget.catalog.templatesList();
      final existing = _order == null ? null : await widget.orders.get(_order!.id);
      if (!mounted) return;
      setState(() {
        _catalog = CatalogSnapshot(packages: packages, templates: templates);
        if (existing != null) {
          _fill(existing);
          _events = existing.events;
          _detail = existing;
        }
      });
    } on Exception catch (error) {
      if (mounted) setState(() => _error = errorMessage(error));
    }
  }

  void _fill(OrderSummary order) {
    _name.text = order.customerName;
    _phones.text = order.phones.join(' - ');
    _district = order.district;
    _address.text = order.address;
    _date = order.ceremonyDate;
    _time.text = order.ceremonyTime ?? '';
    _package = order.packageName.isEmpty ? null : order.packageName;
    _template = order.templateName.isEmpty ? null : order.templateName;
    _price.text = _money(order.priceVnd);
    _deposit.text = _money(order.depositVnd);
    _gifts.text = order.gifts;
    _note.text = order.note;
    _replaceItems(order.items.map((item) => item.toJson()));
    _itemsTouched = false;
  }

  static String _money(int value) => Vnd.format(value).replaceAll('đ', '');

  void _replaceItems(Iterable<Map<String, dynamic>> items) {
    for (final row in _items) {
      row.dispose();
    }
    _items
      ..clear()
      ..addAll(items.map(ItemRow.fromJson));
    for (final row in _items) {
      for (final controller in [row.name, row.unit, row.quantity, row.note]) {
        controller.addListener(_touchItems);
      }
    }
  }

  /// Bảng hàng đã khác bản máy chủ so sánh: ẩn nhãn cũ cho tới khi lưu.
  void _touchItems() {
    if (!_itemsTouched && mounted) setState(() => _itemsTouched = true);
  }

  void _readMessage() {
    final result = OrderTextParser.parse(_message.text);
    final parsed = result.data;
    if (!result.success || parsed == null) {
      setState(() => _error = result.errorMessage ?? 'Không đọc được tin nhắn');
      return;
    }
    final catalog = _catalog!;
    setState(() {
      _error = null;
      _fromMessage = true;
      _name.text = parsed.customerName;
      _phones.text = parsed.phoneNumber;
      _address.text = parsed.ceremonyAddress;
      _date = parsed.ceremonyDate;
      _time.text = OrderTextParser.parseTime(parsed.ceremonyTime ?? '') ?? '';
      _price.text = _money(parsed.totalPrice);
      _deposit.text = _money(parsed.deposit);
      _gifts.text = parsed.gifts ?? '';
      _note.text = parsed.notes ?? '';
      final package = catalog.packageNamed(parsed.packageName);
      _package = package?.name ?? parsed.packageName;
      final template = catalog.templateNamed(parsed.ceremonyType);
      _template = template?.name ?? (parsed.ceremonyType.isEmpty ? null : parsed.ceremonyType);
      // Hàng hóa lấy từ hàng chuẩn của gói (specs/013 FR-002).
      if (package != null) _replaceItems(package.items.map((item) => item.toJson()));
      _itemsTouched = false;
    });
  }

  /// Chọn gói thì điền giá và hàng chuẩn của gói; bảng hàng đã sửa thì hỏi trước khi thay (specs/013 FR-002).
  Future<void> _choosePackage(String? name) async {
    final package = _catalog?.packageNamed(name);
    var replace = package != null;
    if (package != null && _itemsTouched && _items.isNotEmpty) {
      replace =
          await showDialog<bool>(
            context: context,
            builder: (context) => AlertDialog(
              title: const Text('Thay hàng hóa?'),
              content: Text('Bảng hàng hóa đã sửa sẽ được thay bằng hàng chuẩn của ${package.name}.'),
              actions: [
                TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Giữ hàng hóa')),
                FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Thay')),
              ],
            ),
          ) ==
          true;
    }
    if (!mounted) return;
    setState(() {
      _package = name;
      if (package != null) _price.text = _money(package.priceVnd);
      if (replace) {
        _replaceItems(package!.items.map((item) => item.toJson()));
        _itemsTouched = true;
      }
    });
  }

  /// Mẫu chỉ là cách bày, không đổi hàng hóa (specs/013 R1).
  void _chooseTemplate(String? name) => setState(() => _template = name);

  /// Hàng chuẩn để "Về đúng chuẩn gói": bản chụp trong đơn, hoặc hàng chuẩn hiện tại của gói đang chọn.
  List<OrderLine>? get _standard =>
      _detail?.itemDiff?.standardItems ??
      _catalog
          ?.packageNamed(_package)
          ?.items
          .map((item) => OrderLine(name: item.name, unit: item.unit, quantity: item.quantity, note: item.note))
          .toList();

  void _resetToStandard() => setState(() {
    _replaceItems(_standard!.map((item) => item.toJson()));
    _itemsTouched = true;
  });

  void _restoreRemoved(OrderLine item) => setState(() {
    final row = ItemRow.fromJson(item.toJson());
    for (final controller in [row.name, row.unit, row.quantity, row.note]) {
      controller.addListener(_touchItems);
    }
    _items.add(row);
    _itemsTouched = true;
  });

  /// Nhãn so sánh đọc từ máy chủ, chỉ đúng khi bảng hàng chưa sửa.
  OrderItemDiff? get _freshDiff => _itemsTouched ? null : _detail?.itemDiff;

  Widget _itemsPanelBody() {
    final diff = _freshDiff;
    final lines = _detail?.items ?? const <OrderLine>[];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (diff != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text(
              diff.summary,
              key: const Key('items-diff-summary'),
              style: const TextStyle(fontWeight: FontWeight.w600, color: AppPalette.muted),
            ),
          )
        else if (_itemsTouched && _detail?.itemDiff != null)
          const Padding(
            padding: EdgeInsets.only(bottom: 10),
            child: Text('Lưu để cập nhật nhãn so với gói', style: TextStyle(color: AppPalette.muted)),
          ),
        ItemsEditor(
          rows: _items,
          labels: [
            for (final line in lines)
              if (diff == null) null else _changeTag(line),
          ],
          onAdd: () => setState(() {
            _items.add(ItemRow());
            _itemsTouched = true;
          }),
          onRemove: (index) => setState(() {
            _items.removeAt(index).dispose();
            _itemsTouched = true;
          }),
        ),
        if (diff != null)
          for (final (index, item) in diff.removedItems.indexed)
            Padding(
              key: Key('item-removed-$index'),
              padding: const EdgeInsets.only(bottom: 6, left: 28),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '${item.name} · ${item.quantity} ${item.unit}',
                      style: const TextStyle(decoration: TextDecoration.lineThrough, color: AppPalette.muted),
                    ),
                  ),
                  const _Tag('bớt', Color(0xFFFDECEA), Color(0xFFC62828)),
                  const SizedBox(width: 8),
                  TextButton(
                    key: Key('item-restore-$index'),
                    onPressed: _readOnly ? null : () => _restoreRemoved(item),
                    child: const Text('Hoàn lại'),
                  ),
                ],
              ),
            ),
        if (_standard != null && !_readOnly)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              key: const Key('items-reset-standard'),
              onPressed: _resetToStandard,
              icon: const Icon(Icons.restart_alt),
              label: const Text('Về đúng chuẩn gói'),
            ),
          ),
      ],
    );
  }

  static Widget? _changeTag(OrderLine line) => switch (line.change) {
    ItemChange.added => const _Tag('thêm', Color(0xFFE3F6E5), Color(0xFF2E7D32)),
    ItemChange.changed => _Tag(
      line.fromUnit != null && line.fromUnit != line.unit
          ? 'đổi từ ${line.fromQuantity} ${line.fromUnit}'
          : 'đổi từ ${line.fromQuantity}',
      const Color(0xFFFFF3E0),
      const Color(0xFFB7791F),
    ),
    null => null,
  };

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Map<String, dynamic> _input() {
    final draft = OrderDraft(
      customerName: _name.text,
      phones: RegExp(
        r'0\d{9}',
      ).allMatches(_phones.text.replaceAll(RegExp(r'[\s.]'), '')).map((m) => m.group(0)!).toList(),
      district: _district,
      address: _address.text,
      templateName: _template ?? '',
      orderDate: null,
      ceremonyDate: _date,
      ceremonyTime: OrderTextParser.parseTime(_time.text),
      packageName: _package,
      priceVnd: Vnd.parse(_price.text),
      depositVnd: Vnd.parse(_deposit.text) ?? 0,
      note: _note.text.trim(),
      staffLabel: _order?.staffLabel ?? '',
    );
    return {
      ...draftToInput(draft, _catalog!, source: _order?.source ?? (_fromMessage ? 'MESSAGE' : 'MANUAL')),
      'gifts': _gifts.text.trim(),
      'items': _items.map((row) => row.toJson()).toList(),
    };
  }

  Future<void> _save() async {
    final valid = _form.currentState!.validate();
    setState(() => _dateMissing = _date == null);
    if (!valid || _date == null) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final input = _input();
      if (_order == null) {
        await widget.orders.create(input);
      } else {
        await widget.orders.update(_order!.id, input);
      }
      if (mounted) Navigator.of(context).pop(true);
    } on Exception catch (error) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = errorMessage(error);
        });
      }
    }
  }

  Future<void> _cancelOrder() async {
    final order = _order!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Hủy đơn ${order.code}?'),
        content: const Text('Đơn đã hủy vẫn xem được nhưng không sửa được nữa.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Không')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Xác nhận hủy')),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await widget.orders.cancel(order.id);
      if (mounted) Navigator.of(context).pop(true);
    } on Exception catch (error) {
      if (mounted) setState(() => _error = errorMessage(error));
    }
  }

  static String? _required(String? value, String message) => (value ?? '').trim().isEmpty ? message : null;

  Widget _box(Widget child) => SizedBox(width: _fieldWidth, child: child);

  Widget _text(
    String key,
    TextEditingController controller,
    String label, {
    String? Function(String?)? validator,
    String? suffix,
    String? hint,
    int maxLines = 1,
  }) {
    return TextFormField(
      key: Key(key),
      controller: controller,
      enabled: !_readOnly,
      maxLines: maxLines,
      validator: validator,
      decoration: InputDecoration(labelText: label, suffixText: suffix, hintText: hint),
    );
  }

  List<DropdownMenuItem<String>> _options(Iterable<String> names, String? current) {
    final all = {...names, ?current};
    return [
      for (final name in all)
        DropdownMenuItem(
          value: name,
          child: Text(name, overflow: TextOverflow.ellipsis),
        ),
    ];
  }

  Widget _fields(CatalogSnapshot catalog) {
    return Wrap(
      spacing: 16,
      runSpacing: 16,
      children: [
        _box(_text('order-name', _name, 'Tên khách', validator: (v) => _required(v, 'Nhập tên khách'))),
        _box(
          _text(
            'order-phones',
            _phones,
            'Số điện thoại',
            hint: 'Nhiều số cách nhau bằng dấu -',
            validator: (v) {
              return RegExp(r'0\d{9}').hasMatch((v ?? '').replaceAll(RegExp(r'[\s.]'), '')) ? null : 'Cần số 10 chữ số';
            },
          ),
        ),
        _box(
          DropdownButtonFormField<String>(
            key: const Key('order-district'),
            initialValue: _district,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Quận/huyện'),
            items: [for (final district in Districts.all) DropdownMenuItem(value: district, child: Text(district))],
            onChanged: _readOnly ? null : (value) => setState(() => _district = value ?? _district),
          ),
        ),
        SizedBox(
          width: _fieldWidth * 2 + 16,
          child: _text('order-address', _address, 'Địa chỉ', validator: (v) => _required(v, 'Nhập địa chỉ')),
        ),
        _box(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              OutlinedButton.icon(
                key: const Key('order-date'),
                onPressed: _readOnly ? null : _pickDate,
                icon: const Icon(Icons.event_outlined),
                label: Text(_date == null ? 'Chọn ngày cúng' : 'Ngày ${formatDay(_date!)}'),
              ),
              if (_dateMissing && _date == null)
                Text('Chọn ngày cúng', style: TextStyle(color: Theme.of(context).colorScheme.error, fontSize: 12)),
            ],
          ),
        ),
        _box(
          _text(
            'order-time',
            _time,
            'Giờ',
            hint: '9h, 2h chiều, 14:30',
            validator: (v) {
              final text = (v ?? '').trim();
              return text.isEmpty || OrderTextParser.parseTime(text) != null ? null : 'Giờ không đọc được';
            },
          ),
        ),
        _box(
          DropdownButtonFormField<String>(
            key: const Key('order-package'),
            initialValue: _package,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Gói'),
            items: _options(catalog.activePackages.map((item) => item.name), _package),
            onChanged: _readOnly ? null : _choosePackage,
          ),
        ),
        _box(
          _text(
            'order-price',
            _price,
            'Giá',
            suffix: 'đ',
            validator: (v) => Vnd.parse(v) == null ? 'Giá không hợp lệ' : null,
          ),
        ),
        _box(
          _text(
            'order-deposit',
            _deposit,
            'Tiền cọc',
            suffix: 'đ',
            validator: (v) {
              final deposit = Vnd.parse(v);
              if (deposit == null) return 'Tiền cọc không hợp lệ';
              final price = Vnd.parse(_price.text);
              return price != null && deposit > price ? 'Tiền cọc lớn hơn giá' : null;
            },
          ),
        ),
        _box(_text('order-gifts', _gifts, 'Quà tặng')),
        SizedBox(width: _fieldWidth * 2 + 16, child: _text('order-note', _note, 'Ghi chú', maxLines: 2)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final catalog = _catalog;
    final order = _order;
    return Scaffold(
      appBar: AppBar(title: Text(order == null ? 'Tạo đơn' : 'Sửa đơn ${order.code}')),
      body: MenLamBackground(
        child: catalog == null
            ? LoadView(error: _error, onRetry: _load)
            : Form(
                key: _form,
                child: ListView(
                  padding: const EdgeInsets.all(24),
                  children: [
                    if (_readOnly)
                      const Padding(
                        padding: EdgeInsets.only(bottom: 16),
                        child: Text(
                          'Đơn đã hủy, chỉ xem được.',
                          style: TextStyle(fontSize: 16, color: AppPalette.muted),
                        ),
                      ),
                    if (order == null) ...[
                      MessagePanel(controller: _message, onRead: _readMessage),
                      const SizedBox(height: 20),
                    ],
                    AdminPanel(title: 'Thông tin đơn', child: _fields(catalog)),
                    const SizedBox(height: 20),
                    AdminPanel(
                      title: 'Hàng hóa',
                      action: SizedBox(
                        width: _fieldWidth,
                        child: DropdownButtonFormField<String>(
                          key: const Key('order-template'),
                          initialValue: _template,
                          isExpanded: true,
                          decoration: const InputDecoration(labelText: 'Mẫu', isDense: true),
                          items: _options(catalog.activeTemplates.map((item) => item.name), _template),
                          onChanged: _readOnly ? null : _chooseTemplate,
                        ),
                      ),
                      child: _itemsPanelBody(),
                    ),
                    if (_detail?.completion case final completion?) ...[
                      const SizedBox(height: 20),
                      AdminPanel(
                        title: 'Hoàn thành',
                        child: CompletionSection(
                          completion: completion,
                          dueVnd: _detail!.dueVnd ?? 0,
                          wage: _detail!.wage,
                          loadPhoto: widget.orders.completionPhoto,
                          shiftClosedAt: _detail!.shiftClosedAt,
                          reconciliationNumber: _detail!.reconciliationNumber,
                        ),
                      ),
                    ],
                    if (order != null && _events.isNotEmpty) ...[
                      const SizedBox(height: 20),
                      AdminPanel(
                        title: 'Lịch sử',
                        child: OrderHistory(events: _events),
                      ),
                    ],
                    if (_error != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 16),
                        child: Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                      ),
                    if (!_readOnly)
                      Padding(
                        padding: const EdgeInsets.only(top: 20),
                        child: Wrap(
                          spacing: 12,
                          runSpacing: 12,
                          alignment: WrapAlignment.end,
                          children: [
                            if (order != null)
                              OutlinedButton.icon(
                                key: const Key('order-cancel'),
                                onPressed: _saving ? null : _cancelOrder,
                                icon: const Icon(Icons.block),
                                label: const Text('Hủy đơn'),
                              ),
                            FilledButton.icon(
                              key: const Key('order-save'),
                              onPressed: _saving ? null : _save,
                              icon: const Icon(Icons.save_outlined),
                              label: Text(order == null ? 'Tạo đơn' : 'Lưu thay đổi'),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
      ),
    );
  }
}

/// Nhãn nhỏ "thêm", "bớt", "đổi từ N" (bản mẫu specs/013).
class _Tag extends StatelessWidget {
  const _Tag(this.text, this.background, this.foreground);

  final String text;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
    decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(5)),
    child: Text(
      text,
      style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: foreground),
    ),
  );
}
