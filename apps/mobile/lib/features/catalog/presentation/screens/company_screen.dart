import 'package:flutter/material.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../shared/formatters.dart';
import '../../../../shared/widgets/state_view.dart';
import '../../../../shared/widgets/sub_header.dart';
import '../controllers/catalog_controller.dart';

/// Mở trình gọi hoặc bản đồ; test truyền hàm giả.
typedef UriLauncher = Future<bool> Function(Uri uri);

Future<bool> _launch(Uri uri) => launchUrl(uri, mode: LaunchMode.externalApplication);

/// "0900000100" thành "0900 000 100" cho dễ đọc.
String groupPhone(String phone) =>
    phone.length == 10 ? '${phone.substring(0, 4)} ${phone.substring(4, 7)} ${phone.substring(7)}' : phone;

/// Thông tin công ty: tên, địa chỉ (Chỉ đường), số điện thoại (Gọi) (specs/013 US5).
class CompanyScreen extends StatefulWidget {
  const CompanyScreen({super.key, required this.controller, this.launch = _launch});

  final CatalogController controller;
  final UriLauncher launch;

  @override
  State<CompanyScreen> createState() => _CompanyScreenState();
}

class _CompanyScreenState extends State<CompanyScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.controller.load();
    });
  }

  /// Nhãn, giá trị và nút; màn hẹp hoặc chữ to thì nút xuống dưới thay vì tràn.
  Widget _row({required String label, required String value, Widget? action}) => Container(
    padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
    decoration: BoxDecoration(color: AppPalette.surface, borderRadius: BorderRadius.circular(18)),
    child: LayoutBuilder(
      builder: (context, constraints) {
        final text = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(fontSize: 13, color: AppPalette.muted)),
            const SizedBox(height: 2),
            Text(
              value,
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: AppPalette.ink),
            ),
          ],
        );
        if (action == null) return Align(alignment: Alignment.centerLeft, child: text);
        final narrow = constraints.maxWidth < 300 * MediaQuery.textScalerOf(context).scale(1);
        if (narrow) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [text, const SizedBox(height: 8), action],
          );
        }
        return Row(
          children: [
            Expanded(child: text),
            const SizedBox(width: 10),
            action,
          ],
        );
      },
    ),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    body: ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final controller = widget.controller;
        final company = controller.info?.company;
        final offlineAt = controller.offlineAt;
        return ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            const SubHeader(title: 'Công ty'),
            if (company == null && controller.error == null)
              const Padding(padding: EdgeInsets.only(top: 80), child: StateView.loading())
            else if (company == null)
              StateView.error(
                message: controller.error is ConnectionException
                    ? 'Chưa có mạng. Cần có mạng để xem lần đầu.'
                    : 'Không tải được thông tin công ty, thử lại sau',
                onRetry: controller.load,
              )
            else
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (offlineAt != null) ...[
                      OfflineNotice(
                        key: const Key('info-offline'),
                        text: 'Chưa có mạng · số liệu lúc ${formatVnDateTime(offlineAt).split(' · ').last}',
                      ),
                      const SizedBox(height: 12),
                    ],
                    _row(label: 'Tên công ty', value: company.name.isEmpty ? 'Chưa có' : company.name),
                    const SizedBox(height: 10),
                    _row(
                      label: 'Địa chỉ',
                      value: company.address.isEmpty ? 'Chưa có' : company.address,
                      action: OutlinedButton.icon(
                        key: const Key('company-directions'),
                        onPressed: company.address.isEmpty
                            ? null
                            : () => widget.launch(
                                Uri.https('www.google.com', '/maps/search/', {'api': '1', 'query': company.address}),
                              ),
                        icon: const Icon(Icons.directions_outlined),
                        label: const Text('Chỉ đường'),
                      ),
                    ),
                    const SizedBox(height: 10),
                    _row(
                      label: 'Số điện thoại',
                      value: company.phone.isEmpty ? 'Chưa có' : groupPhone(company.phone),
                      action: FilledButton.icon(
                        key: const Key('company-call'),
                        onPressed: company.phone.isEmpty
                            ? null
                            : () => widget.launch(Uri(scheme: 'tel', path: company.phone)),
                        icon: const Icon(Icons.call),
                        label: const Text('Gọi'),
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Quản lý sửa thông tin này ở trang quản lý, mục Cài đặt.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 13, color: AppPalette.muted),
                    ),
                  ],
                ),
              ),
          ],
        );
      },
    ),
  );
}
