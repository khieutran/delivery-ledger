import 'package:flutter/material.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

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

  Future<bool> _confirm(String title, String content, String action) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: Text(content),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Hủy')),
          ElevatedButton(onPressed: () => Navigator.pop(dialogContext, true), child: Text(action)),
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
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Đã ghi lại'),
          ),
        ],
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
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_loadError!),
            const SizedBox(height: 16),
            ElevatedButton(onPressed: _load, child: const Text('Thử lại')),
          ],
        ),
      );
    }
    if (members == null) return const Center(child: CircularProgressIndicator());
    if (members.isEmpty) return const Center(child: Text('Chưa có nhân viên'));

    return ListView.builder(
      itemCount: members.length,
      itemBuilder: (context, index) {
        final member = members[index];
        return ListTile(
          title: Text(member.fullName),
          subtitle: Text('${member.phone} · ${member.isActive ? 'Đang hoạt động' : 'Đã khóa'}'),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                tooltip: 'Sửa',
                icon: const Icon(Icons.edit_outlined),
                onPressed: () => _edit(member),
              ),
              IconButton(
                tooltip: 'Đặt lại mật khẩu',
                icon: const Icon(Icons.key_outlined),
                onPressed: () => _resetPassword(member),
              ),
              if (member.isActive)
                IconButton(
                  tooltip: 'Khóa tài khoản',
                  icon: const Icon(Icons.lock_outline),
                  onPressed: () => _lock(member),
                )
              else
                IconButton(
                  tooltip: 'Mở khóa',
                  icon: const Icon(Icons.lock_open_outlined),
                  onPressed: () => _run(() => widget.repository.unlock(member.id)),
                ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Nhân viên')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _create,
        icon: const Icon(Icons.person_add_outlined),
        label: const Text('Thêm nhân viên'),
      ),
      body: _buildBody(),
    );
  }
}
