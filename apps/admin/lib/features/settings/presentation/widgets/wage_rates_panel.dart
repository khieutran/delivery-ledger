import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import '../../../../app/admin_theme.dart';
import '../../../../shared/widgets/admin_panel.dart';
import '../../../orders/presentation/widgets/order_labels.dart' show formatDay;
import '../../data/wage_rates_repository.dart';

/// Số km từ số mét: 15000 → "15", 15500 → "15,5".
String kmText(int meters) {
  final km = meters / 1000;
  return km == km.roundToDouble() ? '${km.round()}' : km.toStringAsFixed(1).replaceAll('.', ',');
}

/// Số mét từ số km gõ tay, tối đa một chữ số thập phân ("15", "15,5", "15.5"); sai thì null.
int? metersFromKm(String text) {
  final match = RegExp(r'^(\d{1,4})(?:[.,](\d))?$').firstMatch(text.trim());
  if (match == null) return null;
  return int.parse(match.group(1)!) * 1000 + int.parse(match.group(2) ?? '0') * 100;
}

/// Bảng giá công giao (specs/011 US5): mức đang áp dụng, bảng lịch sử, thêm mức mới qua hộp thoại.
class WageRatesPanel extends StatefulWidget {
  const WageRatesPanel({super.key, required this.repository, this.today});

  final WageRatesRepository repository;

  /// Hôm nay (giờ máy); test truyền vào để cố định.
  final DateTime? today;

  @override
  State<WageRatesPanel> createState() => _WageRatesPanelState();
}

class _WageRatesPanelState extends State<WageRatesPanel> {
  late final DateTime _today = _dateOnly(widget.today ?? DateTime.now());
  WageRates? _rates;
  String? _error;

  static DateTime _dateOnly(DateTime value) => DateTime(value.year, value.month, value.day);

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final rates = await widget.repository.get();
      if (mounted) setState(() => _rates = rates);
    } catch (failure) {
      if (mounted) setState(() => _error = errorMessage(failure));
    }
  }

  Future<void> _add() async {
    final messenger = ScaffoldMessenger.of(context);
    final effective = await showDialog<DateTime>(
      context: context,
      builder: (_) => _NewRateDialog(repository: widget.repository, current: _rates?.current, today: _today),
    );
    if (effective == null) return;
    messenger.showSnackBar(SnackBar(content: Text('Đã lưu bảng giá, áp dụng từ ${formatDay(effective)}')));
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final rates = _rates;
    if (rates == null && _error == null) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (rates == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(_error!, style: const TextStyle(color: AdminColors.son)),
          const SizedBox(height: 12),
          OutlinedButton.icon(onPressed: _load, icon: const Icon(Icons.refresh), label: const Text('Thử lại')),
        ],
      );
    }
    final current = rates.current;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 16,
          runSpacing: 10,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (current != null)
              Text(
                key: const Key('rate-current'),
                'Đang áp dụng từ ${formatDay(current.effectiveFrom)}: ${describeRate(current)}',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            FilledButton.icon(
              key: const Key('rate-add'),
              onPressed: _add,
              icon: const Icon(Icons.add),
              label: const Text('Mức mới'),
            ),
          ],
        ),
        const SizedBox(height: 4),
        const Text(
          'Đơn đã hoàn thành giữ nguyên số tiền đã tính. Lưu hai mức cùng ngày thì mức lưu sau được dùng.',
          style: TextStyle(fontSize: 13, color: AdminColors.muted),
        ),
        const SizedBox(height: 14),
        _RateTable(history: rates.history, currentId: current?.id, today: _today),
      ],
    );
  }
}

String describeRate(WageRateEntry rate) =>
    'đơn đầu ${Vnd.format(rate.firstOrderVnd)}, đơn sau ${Vnd.format(rate.nextOrderVnd)}, '
    'miễn ${kmText(rate.freeMeters)} km, ${Vnd.format(rate.perKmVnd)}/km';

/// Lịch sử bảng giá: mỗi mức một dòng, nhãn Đang áp dụng / Sắp áp dụng.
class _RateTable extends StatelessWidget {
  const _RateTable({required this.history, required this.currentId, required this.today});

  final List<WageRateEntry> history;
  final String? currentId;
  final DateTime today;

  static const _flex = [3, 2, 2, 2, 2, 3, 2];

  Widget _row(List<Widget> cells, {Key? key, Color? color}) => Container(
    key: key,
    color: color,
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
    decoration: color == null
        ? const BoxDecoration(
            border: Border(bottom: BorderSide(color: AdminColors.line)),
          )
        : null,
    child: Row(
      children: [
        for (final (index, cell) in cells.indexed)
          Expanded(
            flex: _flex[index],
            child: Align(
              alignment: index >= 1 && index <= 4 ? Alignment.centerRight : Alignment.centerLeft,
              child: cell,
            ),
          ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    const head = TextStyle(fontSize: 11.5, letterSpacing: 1.2, color: AdminColors.muted, fontWeight: FontWeight.w600);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _row(const [
          Text('TỪ NGÀY', style: head),
          Text('ĐƠN ĐẦU', style: head),
          Text('ĐƠN SAU', style: head),
          Text('MIỄN', style: head),
          Text('MỖI KM', style: head),
          Padding(padding: EdgeInsets.only(left: 16), child: Text('NGƯỜI SỬA', style: head)),
          SizedBox.shrink(),
        ]),
        for (final rate in history)
          _row(key: Key('rate-history-${rate.id}'), color: rate.id == currentId ? AdminColors.lamSoft : null, [
            Text(formatDay(rate.effectiveFrom)),
            Text(Vnd.format(rate.firstOrderVnd)),
            Text(Vnd.format(rate.nextOrderVnd)),
            Text('${kmText(rate.freeMeters)} km'),
            Text(Vnd.format(rate.perKmVnd)),
            Padding(
              padding: const EdgeInsets.only(left: 16),
              child: Text(rate.createdBy ?? 'Mặc định', overflow: TextOverflow.ellipsis),
            ),
            if (rate.id == currentId)
              const _RateTag(text: 'Đang áp dụng', color: AdminColors.lam)
            else if (rate.effectiveFrom.isAfter(today))
              const _RateTag(text: 'Sắp áp dụng', color: AdminColors.kimEdge)
            else
              const SizedBox.shrink(),
          ]),
      ],
    );
  }
}

class _RateTag extends StatelessWidget {
  const _RateTag({required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
    decoration: BoxDecoration(
      border: Border.all(color: color),
      borderRadius: BorderRadius.circular(4),
    ),
    child: Text(
      text,
      style: TextStyle(fontSize: 12, color: color, fontWeight: FontWeight.w600),
    ),
  );
}

/// Hộp thoại thêm mức giá mới: điền sẵn mức hiện tại, mặc định áp dụng từ ngày mai, không chọn được ngày đã qua.
/// Lưu xong trả về ngày hiệu lực.
class _NewRateDialog extends StatefulWidget {
  const _NewRateDialog({required this.repository, required this.current, required this.today});

  final WageRatesRepository repository;
  final WageRateEntry? current;
  final DateTime today;

  @override
  State<_NewRateDialog> createState() => _NewRateDialogState();
}

class _NewRateDialogState extends State<_NewRateDialog> {
  final _form = GlobalKey<FormState>();
  late final _first = TextEditingController(text: _plain(widget.current?.firstOrderVnd));
  late final _next = TextEditingController(text: _plain(widget.current?.nextOrderVnd));
  late final _free = TextEditingController(text: widget.current == null ? '' : kmText(widget.current!.freeMeters));
  late final _perKm = TextEditingController(text: _plain(widget.current?.perKmVnd));
  late DateTime _effective = widget.today.add(const Duration(days: 1));
  String? _error;
  bool _saving = false;

  static String _plain(int? value) => value == null ? '' : Vnd.format(value).replaceAll('đ', '');

  @override
  void dispose() {
    _first.dispose();
    _next.dispose();
    _free.dispose();
    _perKm.dispose();
    super.dispose();
  }

  Future<void> _pickDay() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _effective,
      firstDate: widget.today,
      lastDate: widget.today.add(const Duration(days: 730)),
      helpText: 'Ngày bắt đầu áp dụng',
    );
    if (picked != null) setState(() => _effective = picked);
  }

  String? _money(String? value) => Vnd.parse(value) == null ? 'Nhập số tiền nguyên, không âm' : null;

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    if (_effective.isBefore(widget.today)) {
      setState(() => _error = 'Ngày hiệu lực không được trước hôm nay');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.repository.create(
        firstOrderVnd: Vnd.parse(_first.text)!,
        nextOrderVnd: Vnd.parse(_next.text)!,
        freeMeters: metersFromKm(_free.text)!,
        perKmVnd: Vnd.parse(_perKm.text)!,
        effectiveFrom: _effective,
      );
      if (mounted) Navigator.of(context).pop(_effective);
    } catch (failure) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = errorMessage(failure);
        });
      }
    }
  }

  Widget _field(
    String key,
    TextEditingController controller,
    String label,
    String? Function(String?) validator, {
    bool decimal = false,
  }) => TextFormField(
    key: Key(key),
    controller: controller,
    keyboardType: TextInputType.numberWithOptions(decimal: decimal),
    inputFormatters: [FilteringTextInputFormatter.allow(RegExp(decimal ? r'[\d.,]' : r'[\d.]'))],
    decoration: InputDecoration(labelText: label),
    validator: validator,
  );

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Thêm mức giá công'),
      content: SizedBox(
        width: 460,
        child: Form(
          key: _form,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: _field('rate-first', _first, 'Phí đơn đầu ngày (đ)', _money)),
                    const SizedBox(width: 12),
                    Expanded(child: _field('rate-next', _next, 'Phí mỗi đơn sau (đ)', _money)),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: _field(
                        'rate-free',
                        _free,
                        'Km miễn phí',
                        (value) => metersFromKm(value ?? '') == null ? 'Số km, tối đa một chữ số thập phân' : null,
                        decimal: true,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(child: _field('rate-per-km', _perKm, 'Tiền mỗi km vượt (đ)', _money)),
                  ],
                ),
                const SizedBox(height: 16),
                Align(
                  alignment: Alignment.centerLeft,
                  child: OutlinedButton.icon(
                    key: const Key('rate-day'),
                    onPressed: _pickDay,
                    icon: const Icon(Icons.event_outlined),
                    label: Text('Áp dụng từ ${formatDay(_effective)}'),
                  ),
                ),
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(_error!, style: const TextStyle(color: AdminColors.son)),
                  ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: _saving ? null : () => Navigator.of(context).pop(), child: const Text('Hủy')),
        FilledButton(
          key: const Key('rate-save'),
          onPressed: _saving ? null : _save,
          child: Text(_saving ? 'Đang lưu…' : 'Lưu mức mới'),
        ),
      ],
    );
  }
}
