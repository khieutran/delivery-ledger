// =============================================================================
// FILE: ceremony_item_model.dart
// PURPOSE: Define individual ceremony items (Xôi, Chè, Gà, etc.)
// =============================================================================

import 'package:hive/hive.dart';

part 'ceremony_item_model.g.dart';

/// CeremonyItemModel - Represents a single offering item
/// 
/// Examples:
/// - Xôi chè (unit: "phần")
/// - Gà luộc (unit: "con")
/// - Hoa quả (unit: "mâm")
/// - Bánh hỏi (unit: "kg")
@HiveType(typeId: 5)
class CeremonyItemModel extends HiveObject {
  
  /// Unique identifier
  @HiveField(0)
  String id;
  
  /// Item name
  /// Examples: "Xôi chè", "Gà luộc", "Hoa quả"
  @HiveField(1)
  String name;
  
  /// Unit of measurement
  /// Examples: "phần", "con", "mâm", "kg", "cái"
  @HiveField(2)
  String unit;
  
  /// Additional notes about this item
  @HiveField(3)
  String? note;
  
  /// When this item was created
  @HiveField(4)
  DateTime createdAt;
  
  /// When this item was last updated
  @HiveField(5)
  DateTime updatedAt;

  CeremonyItemModel({
    required this.id,
    required this.name,
    required this.unit,
    this.note,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) : createdAt = createdAt ?? DateTime.now(),
       updatedAt = updatedAt ?? DateTime.now();

  @override
  String toString() => 'CeremonyItemModel(id: $id, name: $name, unit: $unit)';
}
