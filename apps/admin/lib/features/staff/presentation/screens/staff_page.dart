import 'package:flutter/material.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import '../../../../app/admin_theme.dart';
import '../../../../shared/widgets/admin_panel.dart';
import '../../data/staff_repository.dart';
import '../widgets/staff_form_dialog.dart';

class StaffPage extends StatefulWidget {
  const StaffPage({super.key, required this.repository});

  final StaffRepository repository;

  @override
  State<StaffPage> createState() => _StaffPageState();
}

class _StaffPageState extends State<StaffPage> {
  List<StaffMember>? _members;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _load();
  }

  String _messageOf(Object error) {
    return error is ApiException ? error.message : 'Không kết nối được máy chủ, vui lòng thử lại';
  }

  Future<void> _load() async {
    try {
      final members = await widget.repository.list();
      if (mounted) {
        setState(() {
          _members = members;
          _loadError = null;
        });
      }
    } on Exception catch (error) {
      if (mounted) setState(() => _loadError = _messageOf(error));
    }
  }

  Future<void> _run(Future<void> Function() action) async {
    try {
      await action();
      await _load();
    } on Exception catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(_messageOf(error))));
    }
  }

  Future<bool> _confirm(String title, String content, String action, {bool danger = false}) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: Text(content),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Hủy')),
          FilledButton(
            style: danger ? FilledButton.styleFrom(backgroundColor: AdminColors.son) : null,
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(action),
          ),
        ],
      ),
    );
    return confirmed == true;
  }

  Future<void> _showTemporaryPassword(String password) {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Mật khẩu tạm'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Mật khẩu này chỉ hiện một lần. Hãy gửi cho nhân viên.'),
            const SizedBox(height: 12),
            SelectableText(password),
          ],
        ),
        actions: [ElevatedButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Đã ghi lại'))],
      ),
    );
  }

  Future<void> _create() async {
    final created = await showDialog<CreatedStaff>(
      context: context,
      builder: (_) => StaffFormDialog(
        title: 'Thêm nhân viên',
        onSave: (fullName, phone) => widget.repository.create(fullName, phone),
      ),
    );
    if (created == null || !mounted) return;
    await _showTemporaryPassword(created.temporaryPassword);
    await _load();
  }

  Future<void> _edit(StaffMember member) async {
    await showDialog<void>(
      context: context,
      builder: (_) => StaffFormDialog(
        title: 'Sửa nhân viên',
        member: member,
        onSave: (fullName, phone) => widget.repository.update(member.id, fullName, phone),
      ),
    );
    await _load();
  }

  Future<void> _lock(StaffMember member) async {
    final confirmed = await _confirm(
      'Khóa tài khoản?',
      '${member.fullName} sẽ bị đăng xuất ngay và không đăng nhập được.',
      'Khóa',
      danger: true,
    );
    if (confirmed) await _run(() => widget.repository.lock(member.id));
  }

  Future<void> _resetPassword(StaffMember member) async {
    final confirmed = await _confirm(
      'Đặt lại mật khẩu?',
      '${member.fullName} sẽ bị đăng xuất và phải dùng mật khẩu tạm mới.',
      'Đặt lại',
    );
    if (!confirmed) return;
    await _run(() async {
      final password = await widget.repository.resetPassword(member.id);
      if (mounted) await _showTemporaryPassword(password);
    });
  }

  Widget _buildBody() {
    final members = _members;
    if (_loadError != null && members == null) {
      return SizedBox(
        height: 240,
        child: LoadView(error: _loadError, onRetry: _load),
      );
    }
    if (members == null) return SizedBox(height: 240, child: LoadView(onRetry: _load));
    if (members.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 48),
        child: Center(
          child: Text('Chưa có nhân viên', style: TextStyle(fontSize: 16, color: AdminColors.muted)),
        ),
      );
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 860;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (wide) ...[
              const Padding(
                padding: EdgeInsets.only(bottom: 10),
                child: Row(
                  children: [
                    _Head('Họ tên', flex: 4),
                    _Head('Số điện thoại', flex: 3),
                    _Head('Trạng thái', flex: 3),
                    _Head('Thao tác', flex: 6, end: true),
                  ],
                ),
              ),
              const Divider(height: 1, color: AdminColors.lam),
            ],
            for (final member in members)
              Container(
                decoration: const BoxDecoration(
                  border: Border(bottom: BorderSide(color: AdminColors.line)),
                ),
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: wide ? _wideRow(member) : _narrowRow(member),
              ),
          ],
        );
      },
    );
  }

  Widget _wideRow(StaffMember member) {
    return Row(
      children: [
        Expanded(
          flex: 4,
          child: Text(
            member.fullName,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: AdminColors.ink),
          ),
        ),
        Expanded(
          flex: 3,
          child: Text(
            member.phone,
            style: const TextStyle(fontSize: 15, color: AdminColors.ink, fontFeatures: [FontFeature.tabularFigures()]),
          ),
        ),
        Expanded(
          flex: 3,
          child: Align(
            alignment: Alignment.centerLeft,
            child: _StatusBadge(active: member.isActive),
          ),
        ),
        Expanded(
          flex: 6,
          child: Align(alignment: Alignment.centerRight, child: _actions(member)),
        ),
      ],
    );
  }

  Widget _narrowRow(StaffMember member) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 10,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              member.fullName,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: AdminColors.ink),
            ),
            _StatusBadge(active: member.isActive),
          ],
        ),
        const SizedBox(height: 2),
        Text(member.phone, style: const TextStyle(color: AdminColors.muted)),
        const SizedBox(height: 8),
        _actions(member),
      ],
    );
  }

  Widget _actions(StaffMember member) {
    return Wrap(
      spacing: 4,
      runSpacing: 4,
      alignment: WrapAlignment.end,
      children: [
        TextButton.icon(
          key: Key('edit-${member.id}'),
          onPressed: () => _edit(member),
          icon: const Icon(Icons.edit_outlined, size: 18),
          label: const Text('Sửa'),
        ),
        TextButton.icon(
          key: Key('reset-${member.id}'),
          onPressed: () => _resetPassword(member),
          icon: const Icon(Icons.key_outlined, size: 18),
          label: const Text('Đặt lại mật khẩu'),
        ),
        if (member.isActive)
          TextButton.icon(
            key: Key('lock-${member.id}'),
            onPressed: () => _lock(member),
            style: TextButton.styleFrom(foregroundColor: AdminColors.son),
            icon: const Icon(Icons.lock_outline, size: 18),
            label: const Text('Khóa'),
          )
        else
          TextButton.icon(
            key: Key('unlock-${member.id}'),
            onPressed: () => _run(() => widget.repository.unlock(member.id)),
            icon: const Icon(Icons.lock_open_outlined, size: 18),
            label: const Text('Mở khóa'),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final count = _members?.length;
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          PageHeader(
            title: 'Nhân viên',
            subtitle: count == null ? null : '$count nhân viên',
            actions: [
              FilledButton.icon(
                key: const Key('staff-add'),
                onPressed: _create,
                icon: const Icon(Icons.person_add_outlined),
                label: const Text('Thêm nhân viên'),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: AdminPanel(child: _buildBody()),
          ),
        ],
      ),
    );
  }
}

class _Head extends StatelessWidget {
  const _Head(this.text, {required this.flex, this.end = false});

  final String text;
  final int flex;
  final bool end;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      flex: flex,
      child: Text(
        text.toUpperCase(),
        textAlign: end ? TextAlign.end : TextAlign.start,
        style: const TextStyle(
          color: AdminColors.muted,
          fontSize: 11.5,
          letterSpacing: 1.4,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

/// Trạng thái tài khoản: lam khi đang hoạt động, son khi đã khóa; luôn có chữ.
class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.active});

  final bool active;

  @override
  Widget build(BuildContext context) {
    final color = active ? AdminColors.lam : AdminColors.son;
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 4, 12, 4),
      decoration: BoxDecoration(
        color: active ? AdminColors.lamSoft : const Color(0xFFF8E3E1),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(active ? Icons.circle : Icons.lock, size: active ? 8 : 13, color: color),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              active ? 'Đang hoạt động' : 'Đã khóa',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: color, fontSize: 13, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}
