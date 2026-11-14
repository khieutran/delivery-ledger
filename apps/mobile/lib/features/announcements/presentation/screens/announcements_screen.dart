import 'package:flutter/material.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import '../../../../shared/formatters.dart';
import '../../../../shared/widgets/state_view.dart';
import '../../../../shared/widgets/sub_header.dart';
import '../../data/announcement_models.dart';
import '../controllers/announcements_controller.dart';
import 'announcement_screen.dart';

/// Danh sách thông báo công ty, mới nhất ở trên (specs/013 US3, contracts/ui.md).
class AnnouncementsScreen extends StatefulWidget {
  const AnnouncementsScreen({super.key, required this.controller});

  final AnnouncementsController controller;

  @override
  State<AnnouncementsScreen> createState() => _AnnouncementsScreenState();
}

class _AnnouncementsScreenState extends State<AnnouncementsScreen> {
  @override
  void initState() {
    super.initState();
    // Tải sau khung đầu: controller báo thay đổi ngay, không được báo giữa lúc đang vẽ.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.controller.load();
    });
  }

  void _open(CourierAnnouncement item) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => AnnouncementScreen(controller: widget.controller, id: item.id),
    ),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    body: ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final controller = widget.controller;
        final items = controller.items;
        final offlineAt = controller.offlineAt;
        return RefreshIndicator(
          onRefresh: controller.load,
          child: ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              SubHeader(title: 'Thông báo', subtitle: '${controller.unreadCount} chưa đọc · mới nhất ở trên'),
              if (items.isEmpty && controller.loading)
                const Padding(padding: EdgeInsets.only(top: 80), child: StateView.loading())
              else if (items.isEmpty && controller.error != null)
                StateView.error(
                  message: controller.error is ConnectionException
                      ? 'Chưa có mạng. Cần có mạng để xem lần đầu.'
                      : 'Không tải được thông báo, thử lại sau',
                  onRetry: controller.load,
                )
              else ...[
                if (offlineAt != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                    child: OfflineNotice(
                      key: const Key('info-offline'),
                      text: 'Chưa có mạng · số liệu lúc ${formatVnDateTime(offlineAt).split(' · ').last}',
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                  child: items.isEmpty
                      ? const Padding(
                          padding: EdgeInsets.symmetric(vertical: 32),
                          child: Text(
                            'Chưa có thông báo nào',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 16, color: AppPalette.muted),
                          ),
                        )
                      : Material(
                          color: AppPalette.surface,
                          borderRadius: BorderRadius.circular(18),
                          clipBehavior: Clip.antiAlias,
                          child: Column(
                            children: [
                              for (final (index, item) in items.indexed) ...[
                                if (index > 0) const Divider(height: 1),
                                _Row(item: item, onTap: () => _open(item)),
                              ],
                            ],
                          ),
                        ),
                ),
              ],
            ],
          ),
        );
      },
    ),
  );
}

class _Row extends StatelessWidget {
  const _Row({required this.item, required this.onTap});

  final CourierAnnouncement item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    key: Key('announcement-${item.id}'),
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(14, 13, 14, 13),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            key: item.read ? null : Key('announcement-unread-${item.id}'),
            width: 10,
            height: 10,
            margin: const EdgeInsets.only(top: 6, right: 12),
            decoration: BoxDecoration(
              color: item.read ? Colors.transparent : AppPalette.primary,
              shape: BoxShape.circle,
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: item.read ? FontWeight.w500 : FontWeight.w700,
                    color: AppPalette.ink,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${formatVnDateTime(item.createdAt)}${item.editedAt == null ? '' : ' · đã sửa'}',
                  style: const TextStyle(fontSize: 13, color: AppPalette.muted),
                ),
                const SizedBox(height: 3),
                Text(
                  item.body,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 14.5, height: 1.35, color: AppPalette.muted),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
