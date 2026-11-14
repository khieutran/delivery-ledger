import 'package:flutter/material.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import '../../../../app/admin_theme.dart';
import '../../../../shared/widgets/admin_panel.dart';
import '../../data/announcements_repository.dart';

const _maxTitle = 120;
const _maxBody = 2000;

String _two(int value) => value.toString().padLeft(2, '0');

/// Ngày giờ Việt Nam, đổi tường minh sang +7 để không phụ thuộc múi giờ trình duyệt.
String _vnDate(DateTime time) {
  final vn = time.toUtc().add(const Duration(hours: 7));
  return '${_two(vn.day)}/${_two(vn.month)}/${vn.year}';
}

String _vnDateTime(DateTime time) {
  final vn = time.toUtc().add(const Duration(hours: 7));
  return '${_vnDate(time)} ${_two(vn.hour)}:${_two(vn.minute)}';
}

/// Thông báo công ty: đăng (gửi thông báo đẩy), sửa (không gửi lại), gỡ (specs/013 US3).
class AnnouncementsPage extends StatefulWidget {
  const AnnouncementsPage({super.key, required this.repository});

  final AnnouncementsRepository repository;

  @override
  State<AnnouncementsPage> createState() => _AnnouncementsPageState();
}

class _AnnouncementsPageState extends State<AnnouncementsPage> {
  final _title = TextEditingController();
  final _body = TextEditingController();
  List<Announcement>? _items;
  String? _loadError;
  String? _formError;
  bool _posting = false;

  @override
  void initState() {
    super.initState();
    _title.addListener(_changed);
    _body.addListener(_changed);
    _load();
  }

  void _changed() => setState(() {});

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loadError = null);
    try {
      final items = await widget.repository.list();
      if (mounted) setState(() => _items = items);
    } on Exception catch (error) {
      if (mounted) setState(() => _loadError = errorMessage(error));
    }
  }

  void _toast(String text) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<void> _post() async {
    final title = _title.text.trim();
    final body = _body.text.trim();
    if (title.isEmpty || body.isEmpty) return setState(() => _formError = 'Cần nhập tiêu đề và nội dung');
    setState(() {
      _posting = true;
      _formError = null;
    });
    try {
      await widget.repository.create(title, body);
      _title.clear();
      _body.clear();
      await _load();
      if (mounted) _toast('Đã đăng · đã gửi thông báo đến nhân viên');
    } on Exception catch (error) {
      if (mounted) setState(() => _formError = errorMessage(error));
    } finally {
      if (mounted) setState(() => _posting = false);
    }
  }

  Future<void> _edit(Announcement item) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => _EditDialog(repository: widget.repository, item: item),
    );
    if (saved == true) {
      await _load();
      if (mounted) _toast('Đã sửa · không gửi thông báo đẩy lần nữa');
    }
  }

  Future<void> _remove(Announcement item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Gỡ thông báo?'),
        content: Text('“${item.title}” sẽ không còn hiện cho nhân viên.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Hủy')),
          FilledButton(
            key: const Key('ann-remove-confirm'),
            style: FilledButton.styleFrom(backgroundColor: AdminColors.son),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Gỡ'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await widget.repository.remove(item.id);
      await _load();
      if (mounted) _toast('Đã gỡ');
    } on Exception catch (error) {
      if (mounted) _toast(errorMessage(error));
    }
  }

  Widget _counter(int length, int max) => Align(
    alignment: Alignment.centerRight,
    child: Text('$length/$max', style: const TextStyle(fontSize: 12.5, color: AppPalette.muted)),
  );

  Widget _form() => AdminPanel(
    title: 'Đăng thông báo mới',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          key: const Key('ann-title'),
          controller: _title,
          maxLength: _maxTitle,
          decoration: const InputDecoration(labelText: 'Tiêu đề', counterText: ''),
        ),
        _counter(_title.text.length, _maxTitle),
        const SizedBox(height: 8),
        TextField(
          key: const Key('ann-body'),
          controller: _body,
          maxLength: _maxBody,
          minLines: 4,
          maxLines: 8,
          decoration: const InputDecoration(labelText: 'Nội dung', alignLabelWithHint: true, counterText: ''),
        ),
        _counter(_body.text.length, _maxBody),
        if (_formError != null) Text(_formError!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerRight,
          child: FilledButton.icon(
            key: const Key('ann-post'),
            onPressed: _posting ? null : _post,
            icon: const Icon(Icons.campaign_outlined),
            label: const Text('Đăng'),
          ),
        ),
      ],
    ),
  );

  Widget _row(Announcement item) => Container(
    key: Key('ann-row-${item.id}'),
    padding: const EdgeInsets.symmetric(vertical: 12),
    decoration: const BoxDecoration(
      border: Border(bottom: BorderSide(color: AdminColors.line)),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.title,
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16, color: AdminColors.ink),
              ),
              const SizedBox(height: 2),
              Text(
                'Đăng ${_vnDateTime(item.createdAt)}${item.editedAt == null ? '' : ' · sửa ${_vnDate(item.editedAt!)}'}',
                style: const TextStyle(fontSize: 13, color: AdminColors.muted),
              ),
              const SizedBox(height: 6),
              Text(item.body, style: const TextStyle(fontSize: 14.5, height: 1.4, color: AdminColors.ink)),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            OutlinedButton(key: Key('ann-edit-${item.id}'), onPressed: () => _edit(item), child: const Text('Sửa')),
            OutlinedButton(
              key: Key('ann-remove-${item.id}'),
              style: OutlinedButton.styleFrom(foregroundColor: AdminColors.son),
              onPressed: () => _remove(item),
              child: const Text('Gỡ'),
            ),
          ],
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final items = _items;
    if (items == null) return LoadView(error: _loadError, onRetry: _load);
    return ListView(
      padding: const EdgeInsets.only(bottom: 28),
      children: [
        const PageHeader(
          title: 'Thông báo',
          subtitle:
              'Đăng là mọi nhân viên đang hoạt động nhận thông báo đẩy. Sửa không gửi lại. Gỡ thì nhân viên không còn thấy.',
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Align(
            alignment: Alignment.topLeft,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 920),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _form(),
                  const SizedBox(height: 20),
                  AdminPanel(
                    title: 'Đã đăng',
                    child: items.isEmpty
                        ? const Padding(
                            padding: EdgeInsets.symmetric(vertical: 16),
                            child: Text('Chưa có thông báo nào', style: TextStyle(color: AdminColors.muted)),
                          )
                        : Column(children: [for (final item in items) _row(item)]),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _EditDialog extends StatefulWidget {
  const _EditDialog({required this.repository, required this.item});

  final AnnouncementsRepository repository;
  final Announcement item;

  @override
  State<_EditDialog> createState() => _EditDialogState();
}

class _EditDialogState extends State<_EditDialog> {
  late final _title = TextEditingController(text: widget.item.title);
  late final _body = TextEditingController(text: widget.item.body);
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final title = _title.text.trim();
    final body = _body.text.trim();
    if (title.isEmpty || body.isEmpty) return setState(() => _error = 'Cần nhập tiêu đề và nội dung');
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.repository.update(widget.item.id, title: title, body: body);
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

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Sửa thông báo'),
    content: SizedBox(
      width: 640,
      child: SingleChildScrollView(
        padding: const EdgeInsets.only(top: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              key: const Key('ann-edit-title'),
              controller: _title,
              maxLength: _maxTitle,
              decoration: const InputDecoration(labelText: 'Tiêu đề'),
            ),
            const SizedBox(height: 8),
            TextField(
              key: const Key('ann-edit-body'),
              controller: _body,
              maxLength: _maxBody,
              minLines: 4,
              maxLines: 8,
              decoration: const InputDecoration(labelText: 'Nội dung', alignLabelWithHint: true),
            ),
            const Text(
              'Sửa không gửi thông báo đẩy lần nữa.',
              style: TextStyle(fontSize: 12.5, color: AppPalette.muted),
            ),
            if (_error != null) Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(onPressed: _saving ? null : () => Navigator.of(context).pop(false), child: const Text('Hủy')),
      FilledButton(key: const Key('ann-edit-save'), onPressed: _saving ? null : _save, child: const Text('Lưu')),
    ],
  );
}
