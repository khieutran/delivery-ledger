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

/// Trạng thái chọn ở ô Chạy đơn; `LATE` là bộ lọc Trễ của máy chủ.
const _runStatuses = {'ON_THE_WAY', 'ARRIVED', 'COMPLETED', 'LATE'};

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

  @override
  Widget build(BuildContext context) {
    final filter = _controller.filter;
    final counts = _controller.page?.districtCounts ?? const <String, int>{};
    final districts = Districts.all.where(
      (district) => counts.containsKey(district) || filter.districts.contains(district),
    );
    final dateLabel = filter.from == null
        ? 'Mọi ngày'
        : filter.to == null || filter.to == filter.from
        ? formatDay(filter.from!)
        : '${formatDay(filter.from!)} – ${formatDay(filter.to!)}';
    return LayoutBuilder(
      builder: (context, constraints) => _build(constraints.maxWidth, filter, counts, districts, dateLabel),
    );
  }

  /// Chip đang chọn nền lam đậm nên chữ phải trắng mới đủ tương phản.
  TextStyle _chipText(bool selected) => TextStyle(
    color: selected ? Colors.white : AdminColors.ink,
    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
  );

  /// Mỗi ô lọc không rộng hơn khung, màn hẹp thì thu nhỏ thay vì tràn.
  Widget _fit(double width, Widget child) {
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: width),
      child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: child),
    );
  }

  Widget _build(
    double width,
    OrderFilter filter,
    Map<String, int> counts,
    Iterable<String> districts,
    String dateLabel,
  ) {
    final filters = Wrap(
      alignment: WrapAlignment.center,
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        SizedBox(
          width: width < 270 ? width : 260,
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
        _fit(
          width,
          OutlinedButton.icon(
            onPressed: _pickDates,
            icon: const Icon(Icons.date_range_outlined),
            label: Text(dateLabel),
          ),
        ),
        if (filter.from != null)
          IconButton(
            tooltip: 'Bỏ lọc ngày',
            icon: const Icon(Icons.close),
            onPressed: () => _controller.setDates(null, null),
          ),
        _fit(
          width,
          SegmentedButton<String>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(
                value: 'ALL',
                label: Text('Tất cả', key: Key('status-ALL')),
              ),
              ButtonSegment(
                value: 'NEW',
                label: Text('Mới', key: Key('status-NEW')),
              ),
              ButtonSegment(
                value: 'ASSIGNED',
                label: Text('Đã chia', key: Key('status-ASSIGNED')),
              ),
              ButtonSegment(
                value: 'CONTACTED',
                label: Text('Đã liên hệ', key: Key('status-CONTACTED')),
              ),
              ButtonSegment(
                value: 'CANCELLED',
                label: Text('Đã hủy', key: Key('status-CANCELLED')),
              ),
            ],
            selected: {filter.status ?? 'ALL'},
            onSelectionChanged: (value) => _controller.setStatus(value.first == 'ALL' ? null : value.first),
          ),
        ),
        _fit(
          width,
          DropdownButton<String>(
            value: '${filter.sort.name}-${filter.descending}',
            underline: const SizedBox.shrink(),
            items: const [
              DropdownMenuItem(value: 'date-false', child: Text('Ngày giờ: sớm trước')),
              DropdownMenuItem(value: 'date-true', child: Text('Ngày giờ: muộn trước')),
              DropdownMenuItem(value: 'district-false', child: Text('Quận/huyện: A → Z')),
              DropdownMenuItem(value: 'price-true', child: Text('Giá: cao trước')),
              DropdownMenuItem(value: 'price-false', child: Text('Giá: thấp trước')),
            ],
            onChanged: (value) {
              if (value == null) return;
              final parts = value.split('-');
              _controller.setSort(OrderSort.values.byName(parts[0]), descending: parts[1] == 'true');
            },
          ),
        ),
        // Chạy đơn (Phase 5) là ô chọn riêng để cụm trạng thái giữ nguyên năm ô đã duyệt.
        _fit(
          width,
          DropdownButton<String>(
            key: const Key('run-filter'),
            value: _runStatuses.contains(filter.status) ? filter.status : 'ALL',
            underline: const SizedBox.shrink(),
            items: const [
              DropdownMenuItem(value: 'ALL', child: Text('Chạy đơn')),
              DropdownMenuItem(value: 'ON_THE_WAY', child: Text('Đang tới')),
              DropdownMenuItem(value: 'ARRIVED', child: Text('Đã tới')),
              DropdownMenuItem(value: 'COMPLETED', child: Text('Hoàn thành')),
              DropdownMenuItem(value: 'LATE', child: Text('Sắp trễ, trễ')),
            ],
            onChanged: (value) {
              if (value == null) return;
              if (value != 'ALL') {
                _controller.setStatus(value);
              } else if (_runStatuses.contains(filter.status)) {
                _controller.setStatus(null);
              }
            },
          ),
        ),
        _fit(
          width,
          DropdownButton<String>(
            key: const Key('assignee-filter'),
            value: filter.returned ? 'RETURNED' : filter.assignee ?? 'ALL',
            underline: const SizedBox.shrink(),
            items: [
              const DropdownMenuItem(value: 'ALL', child: Text('Mọi nhân viên')),
              const DropdownMenuItem(value: 'none', child: Text('Chưa chia')),
              const DropdownMenuItem(value: 'RETURNED', child: Text('Bị trả về')),
              for (final person in widget.assignees) DropdownMenuItem(value: person.id, child: Text(person.fullName)),
              // Đang lọc theo người đã bị khóa: vẫn hiện để bỏ lọc được.
              if (filter.assignee != null &&
                  filter.assignee != 'none' &&
                  widget.assignees.every((person) => person.id != filter.assignee))
                DropdownMenuItem(value: filter.assignee, child: const Text('Nhân viên khác')),
            ],
            onChanged: (value) => value == 'RETURNED'
                ? _controller.showReturned()
                : _controller.setAssignee(value == 'ALL' ? null : value),
          ),
        ),
      ],
    );
    final actions = Wrap(
      spacing: 10,
      runSpacing: 8,
      children: [for (final action in widget.actions) _fit(width, action)],
    );
    // Đủ rộng: tiêu đề trái, bộ lọc giữa, nút phải trên cùng một hàng.
    // Hẹp hơn: tiêu đề và nút một hàng, bộ lọc xuống hàng dưới.
    final wide = width >= 1240;
    final head = Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        if (widget.leading != null) Flexible(child: widget.leading!),
        const SizedBox(width: 16),
        Flexible(child: actions),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (wide)
          Row(
            children: [
              ?widget.leading,
              const SizedBox(width: 24),
              Expanded(child: filters),
              const SizedBox(width: 24),
              actions,
            ],
          )
        else ...[
          head,
          const SizedBox(height: 12),
          Align(alignment: Alignment.centerLeft, child: filters),
        ],
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            FilterChip(
              label: Text('Mọi quận', style: _chipText(filter.districts.isEmpty)),
              showCheckmark: false,
              selected: filter.districts.isEmpty,
              onSelected: (_) => _controller.clearDistricts(),
            ),
            for (final district in districts)
              FilterChip(
                label: Text.rich(
                  TextSpan(
                    text: '$district ',
                    style: _chipText(filter.districts.contains(district)),
                    children: [
                      TextSpan(
                        text: '${counts[district] ?? 0}',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: filter.districts.contains(district) ? AdminColors.kimLight : AdminColors.lam,
                        ),
                      ),
                    ],
                  ),
                ),
                showCheckmark: false,
                selected: filter.districts.contains(district),
                onSelected: (_) => _controller.toggleDistrict(district),
              ),
          ],
        ),
      ],
    );
  }
}
