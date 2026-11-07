// =============================================================================
// FILE: ceremony_template_item_model.dart
// PURPOSE: Junction table linking CeremonyTemplate ↔ CeremonyItem (N-N)
// =============================================================================

import 'package:hive/hive.dart';

part 'ceremony_template_item_model.g.dart';

/// CeremonyTemplateItemModel - Links templates to their items
/// 
/// This is a junction/bridge table for the N-N relationship:
/// - One Template can have many Items
/// - One Item can belong to many Templates
/// 
/// Example:
/// Template "ĐẦY THÁNG GÓI 1" contains:
/// - 2 phần Xôi chè
/// - 1 con Gà luộc
/// - 1 mâm Hoa quả
@HiveType(typeId: 7)
class CeremonyTemplateItemModel extends HiveObject {
  
  /// Composite key part 1: FK to CeremonyItem
  @HiveField(0)
  String ceremonyItemId;
  
  /// Composite key part 2: FK to CeremonyTemplate
  @HiveField(1)
  String ceremonyTemplateId;
  
  /// Quantity of this item in the template
  /// Example: 2 (for 2 phần Xôi)
  @HiveField(2)
  int quantity;
  
  /// Override note for this specific template
  /// Example: "Xôi màu hồng" (instead of default)
  @HiveField(3)
  String? noteOverride;
  
  /// Display order in the template
  /// Lower number = show first
  @HiveField(4)
  int sortOrder;

  CeremonyTemplateItemModel({
    required this.ceremonyItemId,
    required this.ceremonyTemplateId,
    required this.quantity,
    this.noteOverride,
    this.sortOrder = 0,
  });

  /// Unique key for Hive storage
  String get compositeKey => '${ceremonyTemplateId}_$ceremonyItemId';

  @override
  String toString() => 'CeremonyTemplateItemModel(template: $ceremonyTemplateId, item: $ceremonyItemId, qty: $quantity)';
}
