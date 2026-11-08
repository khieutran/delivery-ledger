import 'package:flutter/material.dart';

class OrderStatusBadge extends StatelessWidget {
  const OrderStatusBadge({super.key, required this.status});
  final String status;
  @override
  Widget build(BuildContext context) {
    final contacted = status == 'CONTACTED';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: contacted ? const Color(0xFFE1F1E5) : const Color(0xFFDCEFFB),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        contacted ? 'Đã liên hệ' : 'Đã chia',
        style: TextStyle(
          color: contacted ? const Color(0xFF1B6333) : const Color(0xFF175A83),
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
