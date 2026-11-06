// =============================================================================
// FILE: home_screen.dart
// PURPOSE: Main container with bottom navigation
// =============================================================================
//
// This is the "shell" that holds all three main screens:
// - Delivery (index 0)
// - Income (index 1)
// - Add (index 2)
// =============================================================================

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../widgets/app_footer.dart';
import '../delivery/delivery_screen_v2.dart';
import '../income/income_screen.dart';
import '../income/income_viewmodel.dart';
import '../add/add_screen.dart';

/// HomeScreen - Main container with bottom navigation
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  // Current selected tab index
  int _currentIndex = 0;

  // List of screens
  final List<Widget> _screens = const [
    DeliveryScreenV2(),
    IncomeScreen(),
    AddScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Current screen based on tab index
      body: IndexedStack(
        index: _currentIndex,
        children: _screens,
      ),
      
      // Bottom navigation
      bottomNavigationBar: AppFooter(
        currentIndex: _currentIndex,
        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });
          // IndexedStack giữ màn hình cũ, nên phải tải lại thu nhập khi mở tab
          if (index == 1) context.read<IncomeViewModel>().refresh();
        },
      ),
    );
  }
}
