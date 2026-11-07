import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import '../features/connection/presentation/screens/connection_check_screen.dart';
import '../features/income/presentation/controllers/income_viewmodel.dart';
import '../features/income/presentation/screens/income_page.dart';
import '../features/more/presentation/screens/more_page.dart';
import '../features/orders/presentation/screens/order_list_page.dart';

/// Khung ba tab sau khi đăng nhập.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.session, this.healthCheck});

  final SessionController session;

  /// Chỉ truyền trong test, mặc định gọi máy chủ thật.
  final HealthCheck? healthCheck;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  static const _incomeTab = 1;

  int _index = 0;

  void _select(int index) {
    setState(() => _index = index);
    // IndexedStack giữ màn cũ, nên phải tải lại thu nhập khi mở tab.
    if (index == _incomeTab) context.read<IncomeViewModel>().refresh();
  }

  void _openConnectionCheck() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => ConnectionCheckScreen(check: widget.healthCheck)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: [
          const OrderListPage(),
          const IncomePage(),
          MorePage(controller: widget.session, onCheckConnection: _openConnectionCheck),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: _select,
        destinations: const [
          NavigationDestination(
            key: Key('tab-delivery'),
            icon: Icon(Icons.two_wheeler_outlined),
            selectedIcon: Icon(Icons.two_wheeler),
            label: 'Giao Hàng',
          ),
          NavigationDestination(
            key: Key('tab-income'),
            icon: Icon(Icons.payments_outlined),
            selectedIcon: Icon(Icons.payments),
            label: 'Thu Nhập',
          ),
          NavigationDestination(key: Key('tab-more'), icon: Icon(Icons.more_horiz), label: 'Khác'),
        ],
      ),
    );
  }
}
