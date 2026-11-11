import 'package:flutter/material.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../app/admin_theme.dart';
import '../../data/staff_repository.dart';
import '../../data/staff_route_repository.dart';
import 'run_details.dart';

const _warnings = {
  LegWarning.near: 'Sát giờ',
  LegWarning.outOfOrder: 'Sai thứ tự giờ',
  LegWarning.sameAddress: 'Cùng địa chỉ',
};

/// Mở tuyến của [member] trong một hộp thoại, thanh bên vẫn còn phía sau.
Future<void> showStaffRoute(
  BuildContext context, {
  required StaffRouteRepository repository,
  required StaffMember member,
  required DateTime day,
  UrlOpener? openUrl,
}) => showDialog<void>(
  context: context,
  builder: (_) => StaffRouteDialog(repository: repository, member: member, initialDay: day, openUrl: openUrl),
);

/// Mở một đường link (vị trí chụp trên Google Maps); test thay bằng bản giả.
typedef UrlOpener = Future<bool> Function(Uri uri);

Future<bool> _openInNewTab(Uri uri) => launchUrl(uri, webOnlyWindowName: '_blank');

class StaffRouteDialog extends StatefulWidget {
  const StaffRouteDialog({
    super.key,
    required this.repository,
    required this.member,
    required this.initialDay,
    this.openUrl,
  });

  final StaffRouteRepository repository;
  final StaffMember member;
  final DateTime initialDay;
  final UrlOpener? openUrl;

  @override
  State<StaffRouteDialog> createState() => _StaffRouteDialogState();
}

class _StaffRouteDialogState extends State<StaffRouteDialog> {
  late DateTime _day = widget.initialDay;
  StaffRoute? _route;
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final route = await widget.repository.get(widget.member.id, _day);
      if (mounted) setState(() => _route = route);
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Không kết nối được máy chủ, vui lòng thử lại');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _shift(int days) {
    _day = _day.add(Duration(days: days));
    _load();
  }

  Future<void> _pick() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _day,
      firstDate: _day.subtract(const Duration(days: 365)),
      lastDate: _day.add(const Duration(days: 365)),
      helpText: 'Xem tuyến ngày',
    );
    if (picked == null) return;
    _day = picked;
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.all(16),
      // Cao cố định để nút đổi ngày không nhảy chỗ khi số đơn thay đổi.
      child: SizedBox(
        width: 720,
        height: (MediaQuery.sizeOf(context).height - 32).clamp(320, 760),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 20, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Tuyến của ${widget.member.fullName}',
                      style: brandSerif(fontSize: 28, color: AdminColors.lamDeep),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Đóng',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  IconButton(tooltip: 'Ngày trước', onPressed: () => _shift(-1), icon: const Icon(Icons.chevron_left)),
                  TextButton.icon(
                    onPressed: _pick,
                    icon: const Icon(Icons.event_outlined, size: 18),
                    label: Text(_dayLabel(_day)),
                  ),
                  IconButton(tooltip: 'Ngày sau', onPressed: () => _shift(1), icon: const Icon(Icons.chevron_right)),
                ],
              ),
              const SizedBox(height: 8),
              Expanded(child: _body()),
            ],
          ),
        ),
      ),
    );
  }

  Widget _body() {
    final route = _route;
    if (_loading && route == null) {
      return const Padding(padding: EdgeInsets.all(32), child: Center(child: CircularProgressIndicator()));
    }
    if (_error != null) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(_error!, style: const TextStyle(color: AdminColors.son)),
          const SizedBox(height: 8),
          OutlinedButton(onPressed: _load, child: const Text('Thử lại')),
        ],
      );
    }
    if (route!.stops.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 32),
        child: Text('Không có đơn ngày này', textAlign: TextAlign.center, style: TextStyle(color: AdminColors.muted)),
      );
    }
    final legs = route.legs;
    return ListView(
      children: [
        _Status(route: route),
        if (route.companyAddress.trim().isEmpty)
          const Padding(
            padding: EdgeInsets.only(bottom: 8),
            child: Text(
              'Chưa có địa chỉ công ty: nhập ở mục Cài đặt để chặng đầu có điểm đi.',
              style: TextStyle(color: AdminColors.son),
            ),
          ),
        for (var index = 0; index < route.stops.length; index++)
          _StopRow(
            index: index,
            stop: route.stops[index],
            leg: legs[index],
            companyName: route.companyName,
            details: RunDetails(
              stop: route.stops[index],
              repository: widget.repository,
              openUrl: widget.openUrl ?? _openInNewTab,
              onChanged: _load,
            ),
          ),
      ],
    );
  }

  static String _dayLabel(DateTime day) =>
      '${day.day.toString().padLeft(2, '0')}/${day.month.toString().padLeft(2, '0')}/${day.year}';
}

class _Status extends StatelessWidget {
  const _Status({required this.route});

  final StaffRoute route;

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (route.status) {
      'CONFIRMED' => ('Đã chốt lúc ${_vnTime(route.confirmedAt)}', AdminColors.lamDeep),
      'NEEDS_RECONFIRM' => ('Cần chốt lại', AdminColors.son),
      _ => ('Chưa chốt', AdminColors.muted),
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(color: color, fontSize: 16, fontWeight: FontWeight.w700)),
          if (route.status == 'NEEDS_RECONFIRM')
            for (final reason in route.reasons) Text('• $reason', style: TextStyle(color: color)),
        ],
      ),
    );
  }

  static String _vnTime(DateTime? value) {
    if (value == null) return '';
    final vn = value.toUtc().add(const Duration(hours: 7));
    String two(int part) => part.toString().padLeft(2, '0');
    return '${two(vn.hour)}:${two(vn.minute)} ${two(vn.day)}/${two(vn.month)}';
  }
}

class _StopRow extends StatelessWidget {
  const _StopRow({
    required this.index,
    required this.stop,
    required this.leg,
    required this.companyName,
    required this.details,
  });

  final int index;
  final StaffRouteStop stop;
  final RouteLeg leg;
  final String companyName;

  /// Giờ chạy, km, nhãn trễ, ảnh (Phase 5).
  final Widget details;

  @override
  Widget build(BuildContext context) {
    final warning = leg.warning;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: AdminColors.line),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 15,
            backgroundColor: AdminColors.lamDeep,
            child: Text('${index + 1}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(stop.customerName, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                Text(
                  [stop.code, if (stop.time != null && stop.time!.isNotEmpty) 'Có mặt ${stop.time}'].join(' · '),
                  style: const TextStyle(color: AdminColors.muted),
                ),
                Text(stop.place),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 10,
                  children: [
                    Text(
                      legLabel(leg, companyName: companyName),
                      style: const TextStyle(color: AdminColors.muted),
                    ),
                    if (warning != null)
                      Text(
                        _warnings[warning]!,
                        style: TextStyle(
                          color: warning == LegWarning.sameAddress ? AdminColors.lamDeep : AdminColors.son,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                  ],
                ),
                details,
              ],
            ),
          ),
        ],
      ),
    );
  }
}
