import 'package:flutter/material.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../app/app_theme.dart';
import '../../../../shared/formatters.dart';
import '../../../../shared/widgets/state_view.dart';
import '../../data/contact_queue.dart';
import '../../data/courier_order.dart';
import '../../data/maps_links.dart';
import '../../data/route_repository.dart';
import '../widgets/assigned_order_card.dart';
import '../controllers/run_controller.dart';
import '../widgets/route_leg_row.dart';
import '../widgets/run_actions.dart';

typedef MapsLauncher = Future<bool> Function(Uri uri);

/// Mở Google Maps (app nếu có, không thì trình duyệt).
Future<bool> openMaps(Uri uri) => launchUrl(uri, mode: LaunchMode.externalApplication);

/// Mục Theo ngày: tuyến trong ngày xếp theo giờ cúng, kéo hoặc bấm Lên, Xuống để đổi thứ tự rồi Chốt tuyến.
/// Mỗi đơn có một dòng chặng ghi điểm đi và nút Chỉ đường.
class RouteView extends StatefulWidget {
  const RouteView({
    super.key,
    required this.repository,
    required this.day,
    required this.onOpen,
    required this.onReject,
    this.queue,
    this.revision,
    this.launch,
    this.extraStops = const [],
    this.onCall,
    this.runs,
  });

  final RouteRepository repository;
  final DateTime day;
  final ContactQueue? queue;

  /// Đổi giá trị này (ví dụ thời điểm tải đơn) để tải lại tuyến.
  final Object? revision;
  final Future<void> Function(CourierOrder order) onOpen;

  /// Từ chối đơn với lý do gợi ý; trả true khi đơn đã rời khỏi tay mình.
  final Future<bool> Function(CourierOrder order, String suggestedReason) onReject;

  /// Chỉ truyền trong test; mặc định mở app Google Maps hoặc trình duyệt.
  final MapsLauncher? launch;

  /// Đơn vừa bấm Đã liên hệ trên máy mà tuyến máy chủ chưa có; đứng cuối, chưa đổi thứ tự hay chốt được.
  final List<CourierOrder> extraStops;

  /// Gọi khách từ icon điện thoại trên thẻ.
  final void Function(CourierOrder order)? onCall;

  /// Chạy đơn (Phase 5): có thì thẻ hiện Xuất phát, Tới nơi, Hủy xuất phát, Đã tới.
  final RunController? runs;

  @override
  State<RouteView> createState() => _RouteViewState();
}

class _RouteViewState extends State<RouteView> {
  CourierRoute? _route;
  List<CourierOrder> _stops = [];
  bool _dirty = false;
  bool _loading = true;
  bool _confirming = false;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant RouteView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.day != widget.day || oldWidget.revision != widget.revision) _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      _apply(await widget.repository.load(widget.day));
    } catch (error) {
      if (mounted) setState(() => _error = error);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _apply(CourierRoute route) {
    if (!mounted) return;
    setState(() {
      _route = route;
      _stops = [...route.stops];
      _dirty = false;
    });
  }

  void _say(String text) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  void _move(int from, int to) {
    if (from == to || to < 0 || to >= _stops.length) return;
    setState(() {
      _stops.insert(to, _stops.removeAt(from));
      _dirty = true;
    });
  }

  Future<void> _confirm() async {
    setState(() => _confirming = true);
    try {
      final result = await widget.repository.confirm(widget.day, [for (final stop in _stops) stop.id]);
      switch (result.outcome) {
        case ConfirmOutcome.confirmed:
          _apply(result.route!);
          _say('Đã chốt tuyến.');
        case ConfirmOutcome.stale:
          _apply(result.route!);
          _say('Đơn trong ngày đã thay đổi. Xem lại thứ tự rồi chốt lại.');
        case ConfirmOutcome.offline:
          _say('Cần có mạng để chốt tuyến. Thử lại khi có mạng.');
      }
    } on ApiException catch (error) {
      _say(error.message);
    } finally {
      if (mounted) setState(() => _confirming = false);
    }
  }

  Future<void> _launch(Uri uri) async {
    try {
      if (await (widget.launch ?? openMaps)(uri)) return;
    } on Exception {
      // Rơi xuống báo lỗi bên dưới.
    }
    if (mounted) _say('Không mở được bản đồ.');
  }

  String _address(CourierOrder order) => mapsAddress(order.address, order.district);

  /// Tuyến đang hiện: thứ tự của máy chủ rồi tới đơn vừa đồng ý chưa đồng bộ.
  List<CourierOrder> get _all => [
    ..._stops,
    for (final extra in widget.extraStops)
      if (!_stops.any((stop) => stop.id == extra.id)) extra,
  ];

  /// Đơn đầu tiên chưa tới theo thứ tự tuyến: nút Xuất phát của nó nổi bật.
  int get _firstNotArrived {
    final all = _all;
    for (var index = 0; index < all.length; index++) {
      final status = widget.runs?.statusOf(all[index].id, all[index].status) ?? all[index].status;
      if (status != 'ARRIVED') return index;
    }
    return -1;
  }

  List<RouteLeg> get _legs => routeLegs([
    for (final stop in _all)
      RouteStop(
        id: stop.id,
        code: stop.code,
        address: _address(stop),
        time: stop.ceremonyTime.isEmpty ? null : stop.ceremonyTime,
      ),
  ], nearMinutes: _route!.nearMinutes);

  Future<void> _wholeRoute() async {
    final company = _route!.companyAddress.trim();
    final points = [if (company.isNotEmpty) company, for (final stop in _all) _address(stop)];
    final parts = wholeRouteUris(points);
    if (parts == null) return _launch(legUri(destination: points.single));
    if (parts.length == 1) return _launch(parts.single);
    final chosen = await showModalBottomSheet<Uri>(
      context: context,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            ListTile(
              title: const Text('Xem cả tuyến'),
              subtitle: Text('Google Maps nhận tối đa $defaultMaxWaypoints điểm dừng mỗi lần, tuyến chia ${parts.length} phần.'),
            ),
            for (var index = 0; index < parts.length; index++)
              ListTile(
                key: Key('route-part-$index'),
                leading: const Icon(Icons.map_outlined),
                title: Text('Phần ${index + 1}'),
                subtitle: Text(_partLabel(index, company.isNotEmpty)),
                onTap: () => Navigator.pop(context, parts[index]),
              ),
          ],
        ),
      ),
    );
    if (chosen != null) await _launch(chosen);
  }

  /// Phần thứ [index] đi từ đâu tới đơn nào, đánh số theo tuyến.
  String _partLabel(int index, bool fromCompany) {
    final step = defaultMaxWaypoints + 1;
    final lastPoint = _all.length - (fromCompany ? 0 : 1);
    final start = index * step;
    final end = (start + step).clamp(0, lastPoint);
    int stopNumber(int point) => fromCompany ? point : point + 1;
    final from = start == 0 && fromCompany ? 'công ty' : 'đơn ${stopNumber(start)}';
    return 'Từ $from tới đơn ${stopNumber(end)}';
  }

  @override
  Widget build(BuildContext context) {
    final route = _route;
    if (_loading && route == null) return const StateView.loading();
    if (route == null) {
      return StateView.error(message: 'Không tải được tuyến. Kiểm tra kết nối rồi thử lại.', onRetry: _load);
    }
    final legs = _legs;
    final header = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(2, 10, 2, 8),
          child: Text(
            '${formatDate(widget.day)} · ${LunarDate.fromSolar(widget.day).label}',
            style: brandSerif(fontSize: 24, color: AppPalette.ink),
          ),
        ),
        if (_all.isNotEmpty) _StatusPanel(route: route, dirty: _dirty),
        if (widget.extraStops.isNotEmpty)
          const _Hint(
            icon: Icons.cloud_off_outlined,
            text: 'Có đơn vừa nhận chưa đồng bộ. Chốt tuyến sau khi đồng bộ xong.',
          ),
        if (route.isCached)
          _Hint(
            icon: Icons.cloud_off_outlined,
            text: route.fetchedAt == null
                ? 'Đang xem tuyến lưu trên máy.'
                : 'Đang xem tuyến lưu lúc ${_StatusPanel._time(route.fetchedAt, withDay: true)}.',
          ),
        if (_error != null && !route.isCached)
          const _Hint(icon: Icons.cloud_off_outlined, text: 'Không tải lại được tuyến, đang xem bản trước.'),
        if (_all.isNotEmpty && route.companyAddress.trim().isEmpty)
          const _Hint(
            key: Key('route-no-company'),
            icon: Icons.info_outline,
            text: 'Chưa có địa chỉ công ty nên chặng đầu đi từ vị trí hiện tại của máy. Nhờ quản lý nhập ở mục Cài đặt.',
          ),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: RefreshIndicator(
            onRefresh: _load,
            child: _all.isEmpty
                ? ListView(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                    children: [
                      header,
                      SizedBox(
                        height: MediaQuery.sizeOf(context).height * .4,
                        child: StateView.empty(
                          icon: Icons.event_available_outlined,
                          title: 'Chưa có đơn lên tuyến ngày này',
                          message: 'Bấm Đã liên hệ ở mục Chờ liên hệ để đưa đơn lên tuyến.',
                          actionLabel: 'Thử lại',
                          onAction: _load,
                        ),
                      ),
                    ],
                  )
                : ReorderableListView.builder(
                    key: const Key('route-list'),
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                    header: header,
                    buildDefaultDragHandles: false,
                    itemCount: _stops.length,
                    onReorder: (from, to) => _move(from, to > from ? to - 1 : to),
                    itemBuilder: (context, index) => _stopTile(index, legs[index], route),
                    footer: Column(
                      children: [
                        for (var index = _stops.length; index < _all.length; index++)
                          _stopTile(index, legs[index], route, movable: false),
                      ],
                    ),
                  ),
          ),
        ),
        if (_all.isNotEmpty) _actions(route),
      ],
    );
  }

  Widget _stopTile(int index, RouteLeg leg, CourierRoute route, {bool movable = true}) {
    final all = _all;
    final order = all[index];
    final from = leg.from == null ? null : all.firstWhere((stop) => stop.id == leg.from!.id);
    final origin = from == null ? route.companyAddress : _address(from);
    final unsynced = !movable || (widget.queue?.hasPending(order.id) ?? false);
    return Padding(
      key: ValueKey(order.id),
      padding: const EdgeInsets.only(bottom: 12),
      child: AssignedOrderCard(
        order: order,
        number: index + 1,
        pending: unsynced,
        onTap: () => widget.onOpen(order),
        onCall: widget.onCall == null ? null : () => widget.onCall!(order),
        directionsKey: Key('route-directions-${order.id}'),
        onDirections: () => _launch(legUri(origin: origin, destination: _address(order))),
        leg: RouteLegRow(
          leg: leg,
          companyName: route.companyName,
          onReject: leg.warning == LegWarning.near && from != null ? () => _rejectNear(order, from) : null,
        ),
        footer: movable
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (widget.runs != null) ...[
                    const SizedBox(height: 10),
                    RunActions(
                      order: order,
                      controller: widget.runs!,
                      primary: index == _firstNotArrived,
                      onDirections: (_) => _launch(legUri(origin: origin, destination: _address(order))),
                    ),
                  ],
                  Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  _ToolButton(
                    key: Key('route-up-${order.id}'),
                    tooltip: 'Lên trên',
                    icon: Icons.keyboard_arrow_up,
                    onPressed: index == 0 ? null : () => _move(index, index - 1),
                  ),
                  const SizedBox(width: 6),
                  _ToolButton(
                    key: Key('route-down-${order.id}'),
                    tooltip: 'Xuống dưới',
                    icon: Icons.keyboard_arrow_down,
                    onPressed: index == _stops.length - 1 ? null : () => _move(index, index + 1),
                  ),
                  const SizedBox(width: 6),
                  ReorderableDragStartListener(
                    index: index,
                    child: const Tooltip(
                      message: 'Giữ và kéo để đổi thứ tự',
                      child: SizedBox(width: 44, height: 44, child: Icon(Icons.drag_indicator, color: Colors.white)),
                    ),
                  ),
                ],
              ),
                ],
              )
            : null,
      ),
    );
  }

  Future<void> _rejectNear(CourierOrder order, CourierOrder previous) async {
    final gone = await widget.onReject(order, 'Sát giờ đơn ${previous.code}');
    if (gone && mounted) await _load();
  }

  Widget _actions(CourierRoute route) {
    final canConfirm =
        !_confirming && widget.extraStops.isEmpty && (_dirty || route.status != RouteStatus.confirmed);
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
        decoration: const BoxDecoration(
          color: AppPalette.surface,
          border: Border(top: BorderSide(color: CourierColors.line)),
        ),
        child: Wrap(
          spacing: 10,
          runSpacing: 8,
          alignment: WrapAlignment.end,
          children: [
            OutlinedButton.icon(
              key: const Key('route-whole'),
              onPressed: () => _wholeRoute(),
              icon: const Icon(Icons.map_outlined),
              label: const Text('Xem cả tuyến'),
            ),
            FilledButton.icon(
              key: const Key('route-confirm'),
              onPressed: canConfirm ? _confirm : null,
              icon: const Icon(Icons.check),
              label: Text(_confirming ? 'Đang chốt…' : 'Chốt tuyến'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Trạng thái chốt và lý do phải chốt lại.
class _StatusPanel extends StatelessWidget {
  const _StatusPanel({required this.route, required this.dirty});

  final CourierRoute route;
  final bool dirty;

  @override
  Widget build(BuildContext context) {
    // Đổi thứ tự sau khi chốt thì tuyến cần chốt lại (FR-007).
    final status = dirty && route.status == RouteStatus.confirmed ? RouteStatus.needsReconfirm : route.status;
    final reasons = [if (dirty) 'Bạn vừa đổi thứ tự', if (route.status == RouteStatus.needsReconfirm) ...route.reasons];
    final (label, color, surface, icon) = switch (status) {
      RouteStatus.unconfirmed => ('Chưa chốt', AppPalette.muted, AppPalette.paperEdge, Icons.radio_button_unchecked),
      RouteStatus.confirmed => (
        'Đã chốt lúc ${_time(route.confirmedAt)}',
        CourierColors.start,
        const Color(0xFFE8F5E9),
        Icons.check_circle_outline,
      ),
      RouteStatus.needsReconfirm => ('Cần chốt lại', AppPalette.errorText, AppPalette.errorSurface, Icons.error_outline),
    };
    return Container(
      key: const Key('route-status'),
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: surface, borderRadius: BorderRadius.circular(12)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 20, color: color),
              const SizedBox(width: 8),
              Expanded(
                child: Text(label, style: TextStyle(color: color, fontSize: 16, fontWeight: FontWeight.w700)),
              ),
            ],
          ),
          for (final reason in reasons)
              Padding(
                padding: const EdgeInsets.only(left: 28, top: 4),
                child: Text('• $reason', style: TextStyle(color: color, fontSize: 15)),
              ),
        ],
      ),
    );
  }

  /// Giờ Việt Nam, không theo múi giờ của máy.
  static String _time(DateTime? value, {bool withDay = false}) {
    if (value == null) return '';
    final vn = value.toUtc().add(const Duration(hours: 7));
    String two(int part) => part.toString().padLeft(2, '0');
    return '${two(vn.hour)}:${two(vn.minute)}${withDay ? ' ${two(vn.day)}/${two(vn.month)}' : ''}';
  }
}

class _Hint extends StatelessWidget {
  const _Hint({super.key, required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: AppPalette.noticeSurface, borderRadius: BorderRadius.circular(12)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: AppPalette.noticeText),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: const TextStyle(color: AppPalette.noticeText, fontSize: 14))),
        ],
      ),
    );
  }
}

/// Nút nhỏ Lên, Xuống trên nền thẻ đậm.
class _ToolButton extends StatelessWidget {
  const _ToolButton({super.key, required this.tooltip, required this.icon, required this.onPressed});

  final String tooltip;
  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      style: IconButton.styleFrom(
        backgroundColor: Colors.white.withValues(alpha: .2),
        foregroundColor: Colors.white,
        disabledBackgroundColor: Colors.white.withValues(alpha: .08),
        disabledForegroundColor: Colors.white.withValues(alpha: .4),
        fixedSize: const Size(44, 44),
      ),
      icon: Icon(icon),
    );
  }
}
