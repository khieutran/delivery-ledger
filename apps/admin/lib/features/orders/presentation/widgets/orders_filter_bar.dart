import 'package:flutter/material.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import '../../data/assignment_repository.dart';
import '../../data/order_models.dart';
import '../controllers/orders_controller.dart';
import '../../../../app/admin_theme.dart';
import 'order_labels.dart';

/// Lọc theo quận/huyện, ngày, trạng thái; tìm kiếm; sắp xếp.
class OrdersFilterBar extends StatefulWidget {
  const OrdersFilterBar({
    super.key,
    required this.controller,
    this.leading,
    this.actions = const [],
    this.assignees = const [],
  });

  /// Nhân viên để lọc theo người nhận.
  final List<Assignee> assignees;

  final OrdersController controller;

  /// Tiêu đề đặt đầu hàng lọc.
  final Widget? leading;

  /// Nút đặt cuối hàng lọc, ví dụ Nhập Excel và Tạo đơn.
  final List<Widget> actions;

  @override
  State<OrdersFilterBar> createState() => _OrdersFilterBarState();
}

const _statusLabels = {
  'NEW': 'Mới',
  'ASSIGNED': 'Đã chia',
  'CONTACTED': 'Đã liên hệ',
  'CANCELLED': 'Đã hủy',
  'ON_THE_WAY': 'Đang tới',
  'ARRIVED': 'Đã tới',
  'COMPLETED': 'Hoàn thành',
  'LATE': 'Sắp trễ, trễ',
};

/// Trạng thái chạy đơn (Phase 5–6), tách nhóm dưới đường kẻ trong menu Trạng thái.
const _runStatuses = ['ON_THE_WAY', 'ARRIVED', 'COMPLETED', 'LATE'];

const _sortLabels = {
  'date-false': 'Ngày giờ: sớm trước',
  'date-true': 'Ngày giờ: muộn trước',
  'district-false': 'Quận/huyện: A → Z',
  'price-true': 'Giá: cao trước',
  'price-false': 'Giá: thấp trước',
};

/// Nhãn gọn trên nút Sắp xếp; trong menu vẫn ghi đầy đủ.
const _sortShort = {
  'date-false': 'Sớm trước',
  'date-true': 'Muộn trước',
  'district-false': 'Quận A → Z',
  'price-true': 'Giá cao trước',
  'price-false': 'Giá thấp trước',
};

class _OrdersFilterBarState extends State<OrdersFilterBar> {
  late final _search = TextEditingController(text: widget.controller.filter.query);

  OrdersController get _controller => widget.controller;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _pickDates() async {
    final filter = _controller.filter;
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      initialDateRange: filter.from == null ? null : DateTimeRange(start: filter.from!, end: filter.to ?? filter.from!),
    );
    if (range != null) await _controller.setDates(range.start, range.end);
  }

  String _dateLabel(OrderFilter filter) {
    final from = filter.from;
    if (from == null) return 'Mọi ngày';
    final to = filter.to ?? from;
    final today = _controller.today;
    if (from == to) {
      if (from == today) return 'Hôm nay';
      if (from == today.add(const Duration(days: 1))) return 'Ngày mai';
      return formatDay(from);
    }
    return '${formatDay(from)} – ${formatDay(to)}';
  }

  String _assigneeLabel(OrderFilter filter) {
    if (filter.returned) return 'Bị trả về';
    final assignee = filter.assignee;
    if (assignee == null) return 'Mọi nhân viên';
    if (assignee == 'none') return 'Chưa chia';
    for (final person in widget.assignees) {
      if (person.id == assignee) return person.fullName;
    }
    return 'Nhân viên khác';
  }

  String _districtLabel(OrderFilter filter) => switch (filter.districts.length) {
    0 => 'Mọi quận',
    1 => filter.districts.first,
    final count => '$count quận',
  };

  @override
  Widget build(BuildContext context) {
    final filter = _controller.filter;
    final counts = _controller.page?.districtCounts ?? const <String, int>{};
    final districts = Districts.all.where(
      (district) => counts.containsKey(district) || filter.districts.contains(district),
    );
    final today = _controller.today;
    final tomorrow = today.add(const Duration(days: 1));
    final sortKey = '${filter.sort.name}-${filter.descending}';

    final actions = Wrap(spacing: 10, runSpacing: 8, children: widget.actions);
    final title = LayoutBuilder(
      builder: (context, constraints) => constraints.maxWidth < 640
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [?widget.leading, const SizedBox(height: 10), actions],
            )
          : Row(
              children: [
                if (widget.leading != null) Expanded(child: widget.leading!),
                const SizedBox(width: 16),
                actions,
              ],
            ),
    );

    final filters = Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        SizedBox(
          width: 300,
          child: TextField(
            key: const Key('orders-search'),
            controller: _search,
            textInputAction: TextInputAction.search,
            onSubmitted: _controller.setQuery,
            decoration: InputDecoration(
              isDense: true,
              filled: false,
              border: const UnderlineInputBorder(borderSide: BorderSide(color: AdminColors.lam, width: 1.5)),
              enabledBorder: const UnderlineInputBorder(borderSide: BorderSide(color: AdminColors.lam, width: 1.5)),
              focusedBorder: const UnderlineInputBorder(borderSide: BorderSide(color: AdminColors.lam, width: 2.5)),
              prefixIcon: const Icon(Icons.search),
              hintText: 'Khách, SĐT, mã đơn',
              suffixIcon: IconButton(
                tooltip: 'Xóa tìm kiếm',
                icon: const Icon(Icons.close),
                onPressed: () {
                  _search.clear();
                  _controller.setQuery('');
                },
              ),
            ),
          ),
        ),
        _FilterMenu(
          key: const Key('filter-date'),
          icon: Icons.event_outlined,
          label: _dateLabel(filter),
          active: filter.from != today || filter.to != today,
          items: [
            _item(
              'date-today',
              'Hôm nay',
              filter.from == today && filter.to == today,
              () => _controller.setDates(today, today),
            ),
            _item(
              'date-tomorrow',
              'Ngày mai',
              filter.from == tomorrow && filter.to == tomorrow,
              () => _controller.setDates(tomorrow, tomorrow),
            ),
            _item('date-all', 'Mọi ngày', filter.from == null, () => _controller.setDates(null, null)),
            const Divider(height: 1),
            MenuItemButton(
              key: const Key('date-range'),
              leadingIcon: const Icon(Icons.date_range_outlined),
              onPressed: _pickDates,
              child: const Text('Chọn khoảng ngày…'),
            ),
          ],
        ),
        _FilterMenu(
          key: const Key('filter-status'),
          icon: Icons.flag_outlined,
          label: filter.status == null ? 'Trạng thái' : _statusLabels[filter.status] ?? filter.status!,
          active: filter.status != null,
          items: [
            _item('status-ALL', 'Tất cả trạng thái', filter.status == null, () => _controller.setStatus(null)),
            for (final status in ['NEW', 'ASSIGNED', 'CONTACTED', 'CANCELLED'])
              _item(
                'status-$status',
                _statusLabels[status]!,
                filter.status == status,
                () => _controller.setStatus(status),
              ),
            const Divider(height: 1),
            for (final status in _runStatuses)
              _item(
                'status-$status',
                _statusLabels[status]!,
                filter.status == status,
                () => _controller.setStatus(status),
              ),
          ],
        ),
        _FilterMenu(
          key: const Key('assignee-filter'),
          icon: Icons.badge_outlined,
          label: _assigneeLabel(filter),
          active: filter.assignee != null || filter.returned,
          items: [
            _item(
              'assignee-ALL',
              'Mọi nhân viên',
              filter.assignee == null && !filter.returned,
              () => _controller.setAssignee(null),
            ),
            _item('assignee-none', 'Chưa chia', filter.assignee == 'none', () => _controller.setAssignee('none')),
            _item('assignee-returned', 'Bị trả về', filter.returned, _controller.showReturned),
            if (widget.assignees.isNotEmpty) const Divider(height: 1),
            for (final person in widget.assignees)
              _item(
                'assignee-${person.id}',
                person.fullName,
                filter.assignee == person.id,
                () => _controller.setAssignee(person.id),
              ),
          ],
        ),
        _FilterMenu(
          key: const Key('filter-district'),
          icon: Icons.place_outlined,
          label: _districtLabel(filter),
          active: filter.districts.isNotEmpty,
          items: [
            _item('district-ALL', 'Mọi quận', filter.districts.isEmpty, _controller.clearDistricts),
            const Divider(height: 1),
            // Tick nhiều quận: menu giữ mở sau mỗi lần tick.
            for (final district in districts)
              CheckboxMenuButton(
                key: Key('district-$district'),
                value: filter.districts.contains(district),
                closeOnActivate: false,
                onChanged: (_) => _controller.toggleDistrict(district),
                child: Text('$district ${counts[district] ?? 0}'),
              ),
          ],
        ),
        _FilterMenu(
          key: const Key('filter-sort'),
          icon: Icons.swap_vert,
          label: _sortShort[sortKey] ?? 'Sắp xếp',
          active: false,
          items: [
            for (final MapEntry(:key, :value) in _sortLabels.entries)
              _item('sort-$key', value, key == sortKey, () {
                final parts = key.split('-');
                _controller.setSort(OrderSort.values.byName(parts[0]), descending: parts[1] == 'true');
              }),
          ],
        ),
        if (_controller.hasCustomFilter)
          TextButton.icon(
            key: const Key('filters-reset'),
            onPressed: () {
              _search.clear();
              _controller.resetFilters();
            },
            icon: const Icon(Icons.filter_alt_off_outlined),
            label: const Text('Xóa lọc'),
          ),
      ],
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [title, const SizedBox(height: 14), filters],
    );
  }

  /// Một lựa chọn trong menu, có dấu tích ở lựa chọn đang dùng.
  Widget _item(String key, String label, bool selected, VoidCallback onPressed) => MenuItemButton(
    key: Key(key),
    leadingIcon: Icon(Icons.check, color: selected ? AdminColors.lam : Colors.transparent),
    onPressed: onPressed,
    child: Text(label, style: TextStyle(fontWeight: selected ? FontWeight.w700 : FontWeight.w500)),
  );
}

/// Nút mở menu lọc. Đang lọc khác mặc định thì nền lam nhạt, chữ đậm để nhìn là biết.
class _FilterMenu extends StatelessWidget {
  const _FilterMenu({
    required super.key,
    required this.icon,
    required this.label,
    required this.active,
    required this.items,
  });

  final IconData icon;
  final String label;
  final bool active;
  final List<Widget> items;

  @override
  Widget build(BuildContext context) {
    return MenuAnchor(
      menuChildren: items,
      builder: (context, controller, _) => OutlinedButton.icon(
        onPressed: () => controller.isOpen ? controller.close() : controller.open(),
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 44),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          backgroundColor: active ? AdminColors.lamSoft : null,
          side: BorderSide(color: active ? AdminColors.lam : AdminColors.line, width: active ? 1.5 : 1),
          foregroundColor: AdminColors.lamDeep,
        ),
        icon: Icon(icon, size: 20),
        label: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 220),
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontWeight: active ? FontWeight.w700 : FontWeight.w500),
              ),
            ),
            const SizedBox(width: 2),
            const Icon(Icons.arrow_drop_down, size: 20),
          ],
        ),
      ),
    );
  }
}
