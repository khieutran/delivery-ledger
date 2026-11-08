import 'package:flutter/material.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import '../shared/widgets/men_lam.dart';
import 'admin_theme.dart';

const _wideBreakpoint = 840.0;
const _railWidth = 252.0;

/// Một mục trên thanh điều hướng.
class AdminSection {
  const AdminSection({required this.label, required this.icon, required this.builder});

  final String label;
  final IconData icon;
  final WidgetBuilder builder;
}

/// Khung chung sau khi quản lý đăng nhập: thanh điều hướng, tên, hồ sơ, đăng xuất, trạng thái máy chủ.
class AdminShell extends StatefulWidget {
  const AdminShell({
    super.key,
    required this.userName,
    required this.check,
    required this.profile,
    required this.onLogout,
    required this.sections,
  });

  final String userName;
  final HealthCheck check;

  /// Hồ sơ mở trong khung chính trên màn rộng, mở trang riêng trên màn hẹp.
  final WidgetBuilder profile;
  final VoidCallback onLogout;
  final List<AdminSection> sections;

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  int _index = 0;

  bool get _profileOpen => _index == widget.sections.length;

  void _openProfileWide() => setState(() => _index = widget.sections.length);

  void _openProfileNarrow() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => Scaffold(
          backgroundColor: AdminColors.men,
          appBar: AppBar(backgroundColor: AdminColors.lam, foregroundColor: Colors.white),
          body: MenLamBackground(child: Builder(builder: widget.profile)),
        ),
      ),
    );
  }

  Widget _content() {
    return MenLamBackground(
      child: IndexedStack(
        index: _index,
        children: [
          for (final section in widget.sections) Builder(builder: section.builder),
          Builder(builder: widget.profile),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= _wideBreakpoint) {
          return Scaffold(
            backgroundColor: AdminColors.men,
            body: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(width: _railWidth, child: _buildRail()),
                Expanded(child: _content()),
              ],
            ),
          );
        }
        return Scaffold(
          backgroundColor: AdminColors.men,
          appBar: AppBar(
            backgroundColor: AdminColors.lam,
            foregroundColor: Colors.white,
            title: Text('SỔ GIAO HÀNG', style: brandSerif(fontSize: 26, color: Colors.white)),
            actions: [
              _ConnectionBadge(check: widget.check, compact: true),
              IconButton(tooltip: 'Hồ sơ', icon: const Icon(Icons.person_outline), onPressed: _openProfileNarrow),
              IconButton(tooltip: 'Đăng xuất', icon: const Icon(Icons.logout), onPressed: widget.onLogout),
            ],
          ),
          body: _content(),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _profileOpen ? 0 : _index,
            onDestinationSelected: (index) => setState(() => _index = index),
            destinations: [
              for (final section in widget.sections)
                NavigationDestination(icon: Icon(section.icon), label: section.label),
            ],
          ),
        );
      },
    );
  }

  Widget _buildRail() {
    return ColoredBox(
      color: AdminColors.lam,
      child: Stack(
        children: [
          const Positioned(top: 0, right: 0, bottom: 0, width: 18, child: LotusBand()),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 26, 30, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text('SỔ GIAO HÀNG', style: brandSerif(fontSize: 38, color: Colors.white)),
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.only(left: 8, top: 4),
                    child: Text(
                      'TRANG QUẢN LÝ',
                      style: TextStyle(color: Color(0xB3FFFFFF), fontSize: 12, letterSpacing: 2),
                    ),
                  ),
                  const SizedBox(height: 26),
                  for (final (index, section) in widget.sections.indexed)
                    _RailItem(section: section, selected: index == _index, onTap: () => setState(() => _index = index)),
                  const Spacer(),
                  _ConnectionBadge(check: widget.check),
                  const SizedBox(height: 12),
                  const Divider(color: Color(0x40FFFFFF)),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          widget.userName,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w600),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Hồ sơ',
                        color: Colors.white,
                        isSelected: _profileOpen,
                        style: IconButton.styleFrom(backgroundColor: _profileOpen ? const Color(0x33FFFFFF) : null),
                        icon: const Icon(Icons.person_outline),
                        selectedIcon: const Icon(Icons.person),
                        onPressed: _openProfileWide,
                      ),
                      IconButton(
                        tooltip: 'Đăng xuất',
                        color: Colors.white,
                        icon: const Icon(Icons.logout),
                        onPressed: widget.onLogout,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RailItem extends StatelessWidget {
  const _RailItem({required this.section, required this.selected, required this.onTap});

  final AdminSection section;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Semantics(
        selected: selected,
        button: true,
        child: Material(
          color: selected ? const Color(0x24FFFFFF) : Colors.transparent,
          shape: selected
              ? const Border(left: BorderSide(color: Colors.white, width: 2))
              : RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                child: Row(
                  children: [
                    Icon(section.icon, color: Colors.white, size: 22),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        section.label,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Chấm trạng thái máy chủ, kiểm tra lại khi bấm.
class _ConnectionBadge extends StatefulWidget {
  const _ConnectionBadge({required this.check, this.compact = false});

  final HealthCheck check;
  final bool compact;

  @override
  State<_ConnectionBadge> createState() => _ConnectionBadgeState();
}

class _ConnectionBadgeState extends State<_ConnectionBadge> {
  HealthResult? _result;

  @override
  void initState() {
    super.initState();
    _run();
  }

  @override
  void didUpdateWidget(_ConnectionBadge oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.check != widget.check) _run();
  }

  Future<void> _run() async {
    setState(() => _result = null);
    final result = await widget.check();
    if (mounted) setState(() => _result = result);
  }

  @override
  Widget build(BuildContext context) {
    final result = _result;
    final connected = result?.state == HealthState.connected;
    final label = result == null ? 'Đang kiểm tra' : (connected ? 'Đã kết nối' : 'Mất kết nối');
    final color = result == null
        ? Colors.white70
        : connected
        ? const Color(0xFF7CE38B)
        : const Color(0xFFFFB4A9);
    final tooltip = connected && result?.version != null ? 'Máy chủ phiên bản ${result!.version}' : 'Kiểm tra lại';
    return Tooltip(
      message: tooltip,
      child: TextButton.icon(
        onPressed: _run,
        style: TextButton.styleFrom(foregroundColor: Colors.white, minimumSize: const Size(44, 44)),
        icon: Icon(Icons.circle, size: 10, color: color),
        label: widget.compact ? const SizedBox.shrink() : Text(label, style: const TextStyle(fontSize: 14)),
      ),
    );
  }
}
