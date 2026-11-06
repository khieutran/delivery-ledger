// =============================================================================
// FILE: section_card.dart
// PURPOSE: Reusable section card with header and content
// =============================================================================

import 'package:flutter/material.dart';
import '../../core/constants/colors.dart';
import '../../core/theme/design_tokens.dart';

/// SectionCard - Card with icon header and content area
/// 
/// Usage:
/// ```dart
/// SectionCard(
///   icon: Icons.person,
///   title: 'Thông Tin Khách Hàng',
///   child: Column(...),
/// )
/// ```
class SectionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final Widget child;
  final Color? headerColor;
  final bool collapsible;
  final bool initiallyExpanded;
  final VoidCallback? onHeaderTap;
  final Widget? trailing;

  const SectionCard({
    super.key,
    required this.icon,
    required this.title,
    required this.child,
    this.headerColor,
    this.collapsible = false,
    this.initiallyExpanded = true,
    this.onHeaderTap,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    if (collapsible) {
      return _CollapsibleSectionCard(
        icon: icon,
        title: title,
        headerColor: headerColor,
        initiallyExpanded: initiallyExpanded,
        trailing: trailing,
        child: child,
      );
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(ComponentTokens.cardRadius),
        boxShadow: [
          BoxShadow(
            color: AppColors.cardShadow,
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          _buildHeader(),
          
          // Content
          Padding(
            padding: ComponentTokens.sectionContentPadding,
            child: child,
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    final bgColor = headerColor ?? AppColors.darkBlue.withOpacity(0.08);
    
    return GestureDetector(
      onTap: onHeaderTap,
      child: Container(
        padding: ComponentTokens.sectionHeaderPadding,
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(ComponentTokens.cardRadius),
            topRight: Radius.circular(ComponentTokens.cardRadius),
          ),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: ComponentTokens.sectionIconSize,
              color: AppColors.darkBlue,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                title,
                style: AppTypography.h3.copyWith(
                  color: AppColors.darkBlue,
                ),
              ),
            ),
            if (trailing != null) trailing!,
          ],
        ),
      ),
    );
  }
}

/// Collapsible version of SectionCard
class _CollapsibleSectionCard extends StatefulWidget {
  final IconData icon;
  final String title;
  final Widget child;
  final Color? headerColor;
  final bool initiallyExpanded;
  final Widget? trailing;

  const _CollapsibleSectionCard({
    required this.icon,
    required this.title,
    required this.child,
    this.headerColor,
    this.initiallyExpanded = true,
    this.trailing,
  });

  @override
  State<_CollapsibleSectionCard> createState() => _CollapsibleSectionCardState();
}

class _CollapsibleSectionCardState extends State<_CollapsibleSectionCard>
    with SingleTickerProviderStateMixin {
  late bool _isExpanded;
  late AnimationController _controller;
  late Animation<double> _iconTurns;

  @override
  void initState() {
    super.initState();
    _isExpanded = widget.initiallyExpanded;
    _controller = AnimationController(
      duration: const Duration(milliseconds: 200),
      vsync: this,
    );
    _iconTurns = Tween<double>(begin: 0.0, end: 0.5).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
    if (_isExpanded) {
      _controller.value = 1.0;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleTap() {
    setState(() {
      _isExpanded = !_isExpanded;
      if (_isExpanded) {
        _controller.forward();
      } else {
        _controller.reverse();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final bgColor = widget.headerColor ?? AppColors.darkBlue.withOpacity(0.08);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(ComponentTokens.cardRadius),
        boxShadow: [
          BoxShadow(
            color: AppColors.cardShadow,
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header (tappable)
          GestureDetector(
            onTap: _handleTap,
            child: Container(
              padding: ComponentTokens.sectionHeaderPadding,
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: _isExpanded
                    ? const BorderRadius.only(
                        topLeft: Radius.circular(ComponentTokens.cardRadius),
                        topRight: Radius.circular(ComponentTokens.cardRadius),
                      )
                    : BorderRadius.circular(ComponentTokens.cardRadius),
              ),
              child: Row(
                children: [
                  Icon(
                    widget.icon,
                    size: ComponentTokens.sectionIconSize,
                    color: AppColors.darkBlue,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      widget.title,
                      style: AppTypography.h3.copyWith(
                        color: AppColors.darkBlue,
                      ),
                    ),
                  ),
                  if (widget.trailing != null) widget.trailing!,
                  RotationTransition(
                    turns: _iconTurns,
                    child: const Icon(
                      Icons.expand_more,
                      color: AppColors.darkBlue,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Animated content
          AnimatedCrossFade(
            firstChild: const SizedBox.shrink(),
            secondChild: Padding(
              padding: ComponentTokens.sectionContentPadding,
              child: widget.child,
            ),
            crossFadeState: _isExpanded
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
            duration: const Duration(milliseconds: 200),
          ),
        ],
      ),
    );
  }
}

/// InfoRow - Single row with label and value
/// 
/// Usage:
/// ```dart
/// InfoRow(label: 'Khách hàng', value: 'Nguyễn Văn A')
/// InfoRow(label: 'SĐT', value: '0900000000', isClickable: true, onTap: () => ...)
/// ```
class InfoRow extends StatelessWidget {
  final String label;
  final String value;
  final bool isClickable;
  final VoidCallback? onTap;
  final IconData? valueIcon;
  final Color? valueColor;
  final bool showDivider;

  const InfoRow({
    super.key,
    required this.label,
    required this.value,
    this.isClickable = false,
    this.onTap,
    this.valueIcon,
    this.valueColor,
    this.showDivider = true,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(
            vertical: ComponentTokens.infoRowPaddingV,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Label
              SizedBox(
                width: ComponentTokens.infoLabelWidth,
                child: Text(
                  '$label:',
                  style: AppTypography.caption.copyWith(
                    color: AppColors.grey,
                  ),
                ),
              ),
              
              // Value
              Expanded(
                child: isClickable
                    ? _buildClickableValue()
                    : _buildStaticValue(),
              ),
            ],
          ),
        ),
        if (showDivider)
          const Divider(height: 1, color: AppColors.lightGrey),
      ],
    );
  }

  Widget _buildStaticValue() {
    return Row(
      children: [
        if (valueIcon != null) ...[
          Icon(
            valueIcon,
            size: 16,
            color: valueColor ?? AppColors.darkGrey,
          ),
          const SizedBox(width: 6),
        ],
        Expanded(
          child: Text(
            value,
            style: AppTypography.body1.copyWith(
              color: valueColor ?? AppColors.black,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildClickableValue() {
    final color = valueColor ?? AppColors.info;
    
    return GestureDetector(
      onTap: onTap,
      child: Row(
        children: [
          if (valueIcon != null) ...[
            Icon(
              valueIcon,
              size: 16,
              color: color,
            ),
            const SizedBox(width: 6),
          ],
          Expanded(
            child: Text(
              value,
              style: AppTypography.body1.copyWith(
                color: color,
                decoration: TextDecoration.underline,
                decorationColor: color,
              ),
            ),
          ),
          Icon(
            Icons.arrow_forward_ios,
            size: 12,
            color: color,
          ),
        ],
      ),
    );
  }
}

/// PriceRow - Row for displaying price with optional note
/// 
/// Usage:
/// ```dart
/// PriceRow(label: 'Tiền đơn', amount: 120000, note: 'Đơn Đầu')
/// PriceRow(label: 'Tổng', amount: 150000, isTotal: true)
/// ```
class PriceRow extends StatelessWidget {
  final String label;
  final int amount;
  final String? note;
  final bool isTotal;
  final bool showDivider;

  const PriceRow({
    super.key,
    required this.label,
    required this.amount,
    this.note,
    this.isTotal = false,
    this.showDivider = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        if (showDivider)
          const Divider(height: 16, color: AppColors.lightGrey),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            children: [
              // Label
              Expanded(
                child: Text(
                  '$label:',
                  style: isTotal
                      ? AppTypography.h3.copyWith(color: AppColors.success)
                      : AppTypography.body1,
                ),
              ),
              
              // Amount
              Text(
                _formatCurrency(amount),
                style: isTotal
                    ? AppTypography.priceTotal
                    : AppTypography.price,
              ),
              
              // Note (optional)
              if (note != null) ...[
                const SizedBox(width: 8),
                Text(
                  '($note)',
                  style: AppTypography.caption.copyWith(
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  String _formatCurrency(int amount) {
    final formatted = amount.toString().replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (Match m) => '${m[1]}.',
    );
    return '${formatted}đ';
  }
}

/// NoteCard - Displays important notes with highlighted background
/// 
/// Usage:
/// ```dart
/// NoteCard(note: 'Gói 1 - Lấy Hoa Đồng Tiền nhiều màu...')
/// ```
class NoteCard extends StatelessWidget {
  final String note;
  final Color? backgroundColor;
  final Color? textColor;
  final IconData icon;

  const NoteCard({
    super.key,
    required this.note,
    this.backgroundColor,
    this.textColor,
    this.icon = Icons.note_alt_outlined,
  });

  @override
  Widget build(BuildContext context) {
    if (note.isEmpty) return const SizedBox.shrink();
    
    final bgColor = backgroundColor ?? AppColors.warning.withOpacity(0.1);
    final fgColor = textColor ?? AppColors.warning.darker(0.2);
    
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: AppColors.warning.withOpacity(0.3),
          width: 1,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            size: 18,
            color: fgColor,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              note,
              style: AppTypography.body2.copyWith(
                color: fgColor,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
