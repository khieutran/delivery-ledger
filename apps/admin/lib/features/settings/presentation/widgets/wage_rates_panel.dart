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

/// Bảng giá công giao (specs/011 US5): mức đang áp dụng, lịch sử, thêm mức mới có ngày hiệu lực.
class WageRatesPanel extends StatefulWidget {
  const WageRatesPanel({super.key, required this.repository, this.today});

  final WageRatesRepository repository;

  /// Hôm nay (giờ máy); test truyền vào để cố định.
  final DateTime? today;

  @override
  State<WageRatesPanel> createState() => _WageRatesPanelState();
}

class _WageRatesPanelState extends State<WageRatesPanel> {
  final _form = GlobalKey<FormState>();
  final _first = TextEditingController();
  final _next = TextEditingController();
  final _free = TextEditingController();
  final _perKm = TextEditingController();
  late final DateTime _today = _dateOnly(widget.today ?? DateTime.now());
  late DateTime _effective = _today.add(const Duration(days: 1));
  WageRates? _rates;
  String? _error;
  bool _saving = false;

  static DateTime _dateOnly(DateTime value) => DateTime(value.year, value.month, value.day);

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _first.dispose();
    _next.dispose();
    _free.dispose();
    _perKm.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final rates = await widget.repository.get();
      if (!mounted) return;
      setState(() => _rates = rates);
      final current = rates.current;
      if (current != null && _first.text.isEmpty) {
        _first.text = _plain(current.firstOrderVnd);
        _next.text = _plain(current.nextOrderVnd);
        _free.text = kmText(current.freeMeters);
        _perKm.text = _plain(current.perKmVnd);
      }
    } catch (failure) {
      if (mounted) setState(() => _error = errorMessage(failure));
    }
  }

  static String _plain(int value) => Vnd.format(value).replaceAll('đ', '');

  Future<void> _pickDay() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _effective,
      firstDate: _today,
      lastDate: _today.add(const Duration(days: 730)),
      helpText: 'Ngày bắt đầu áp dụng',
    );
    if (picked != null) setState(() => _effective = picked);
  }

  String? _money(String? value) => Vnd.parse(value) == null ? 'Nhập số tiền nguyên, không âm' : null;

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    if (_effective.isBefore(_today)) {
      setState(() => _error = 'Ngày hiệu lực không được trước hôm nay');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final messenger = ScaffoldMessenger.of(context);
    try {
      await widget.repository.create(
        firstOrderVnd: Vnd.parse(_first.text)!,
        nextOrderVnd: Vnd.parse(_next.text)!,
        freeMeters: metersFromKm(_free.text)!,
        perKmVnd: Vnd.parse(_perKm.text)!,
        effectiveFrom: _effective,
      );
      messenger.showSnackBar(SnackBar(content: Text('Đã lưu bảng giá, áp dụng từ ${formatDay(_effective)}')));
      await _load();
    } catch (failure) {
      if (mounted) setState(() => _error = errorMessage(failure));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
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
        if (current != null)
          Text(
            key: const Key('rate-current'),
            'Đang áp dụng từ ${formatDay(current.effectiveFrom)}: ${_describe(current)}',
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        const SizedBox(height: 16),
        Form(
          key: _form,
          child: Wrap(
            spacing: 14,
            runSpacing: 14,
            children: [
              _field('rate-first', _first, 'Phí đơn đầu ngày (đ)', _money),
              _field('rate-next', _next, 'Phí mỗi đơn sau (đ)', _money),
              _field(
                'rate-free',
                _free,
                'Km miễn phí',
                (value) => metersFromKm(value ?? '') == null ? 'Số km, tối đa một chữ số thập phân' : null,
                decimal: true,
              ),
              _field('rate-per-km', _perKm, 'Tiền mỗi km vượt (đ)', _money),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 12,
          runSpacing: 10,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            OutlinedButton.icon(
              key: const Key('rate-day'),
              onPressed: _pickDay,
              icon: const Icon(Icons.event_outlined),
              label: Text('Áp dụng từ ${formatDay(_effective)}'),
            ),
            FilledButton.icon(
              key: const Key('rate-save'),
              onPressed: _saving ? null : _save,
              icon: const Icon(Icons.add),
              label: Text(_saving ? 'Đang lưu…' : 'Lưu mức mới'),
            ),
          ],
        ),
        const SizedBox(height: 6),
        const Text(
          'Đơn đã hoàn thành giữ nguyên số tiền đã tính. Lưu hai mức cùng ngày thì mức lưu sau được dùng.',
          style: TextStyle(fontSize: 13, color: AdminColors.muted),
        ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(_error!, style: const TextStyle(color: AdminColors.son)),
          ),
        const Divider(height: 28),
        const Text('Lịch sử', style: TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 6),
        for (final rate in rates.history)
          Padding(
            key: Key('rate-history-${rate.id}'),
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Text(
              'Từ ${formatDay(rate.effectiveFrom)} · ${_describe(rate)} · ${rate.createdBy ?? 'Mặc định'}',
              style: const TextStyle(fontSize: 14),
            ),
          ),
      ],
    );
  }

  static String _describe(WageRateEntry rate) =>
      'đơn đầu ${Vnd.format(rate.firstOrderVnd)}, đơn sau ${Vnd.format(rate.nextOrderVnd)}, '
      'miễn ${kmText(rate.freeMeters)} km, ${Vnd.format(rate.perKmVnd)}/km';

  Widget _field(
    String key,
    TextEditingController controller,
    String label,
    String? Function(String?) validator, {
    bool decimal = false,
  }) => SizedBox(
    width: 260,
    child: TextFormField(
      key: Key(key),
      controller: controller,
      keyboardType: TextInputType.numberWithOptions(decimal: decimal),
      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(decimal ? r'[\d.,]' : r'[\d.]'))],
      decoration: InputDecoration(labelText: label),
      validator: validator,
    ),
  );
}
