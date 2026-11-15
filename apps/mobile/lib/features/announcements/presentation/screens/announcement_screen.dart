import 'package:flutter/material.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import '../../../../shared/formatters.dart';
import '../../../../shared/widgets/state_view.dart';
import '../../../../shared/widgets/sub_header.dart';
import '../controllers/announcements_controller.dart';

/// Màn đọc một thông báo; mở là đánh dấu đã đọc, kể cả khi mất mạng.
/// Mở từ thông báo đẩy mà chưa có trong danh sách thì tải lại trước.
class AnnouncementScreen extends StatefulWidget {
  const AnnouncementScreen({super.key, required this.controller, required this.id});

  final AnnouncementsController controller;
  final String id;

  @override
  State<AnnouncementScreen> createState() => _AnnouncementScreenState();
}

class _AnnouncementScreenState extends State<AnnouncementScreen> {
  bool _checked = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _open();
    });
  }

  Future<void> _open() async {
    if (widget.controller.find(widget.id) == null) await widget.controller.load();
    if (!mounted) return;
    setState(() => _checked = true);
    if (widget.controller.find(widget.id) != null) await widget.controller.markRead(widget.id);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final item = widget.controller.find(widget.id);
        return ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            const SubHeader(title: 'Thông báo'),
            if (item == null && !_checked)
              const Padding(padding: EdgeInsets.only(top: 80), child: StateView.loading())
            else if (item == null)
              const Padding(
                padding: EdgeInsets.all(32),
                child: Text(
                  'Thông báo này đã được gỡ hoặc chưa tải được.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 16, color: AppPalette.muted),
                ),
              )
            else
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                child: Container(
                  key: const Key('announcement-detail'),
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(color: AppPalette.surface, borderRadius: BorderRadius.circular(18)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(item.title, style: brandSerif(fontSize: 26, color: AppPalette.ink, height: 1.2)),
                      const SizedBox(height: 6),
                      Text(
                        '${formatVnDateTime(item.createdAt)}'
                        '${item.editedAt == null ? '' : ' · đã sửa ${formatVnDate(item.editedAt!)}'}',
                        style: const TextStyle(fontSize: 13.5, color: AppPalette.muted),
                      ),
                      const SizedBox(height: 14),
                      SelectableText(
                        item.body,
                        style: const TextStyle(fontSize: 17, height: 1.5, color: AppPalette.ink),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    ),
  );
}
