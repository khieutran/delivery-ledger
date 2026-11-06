// =============================================================================
// FILE: ceremony_template_model.dart
// PURPOSE: Define ceremony package templates (Đầy tháng, Thôi nôi, etc.)
// =============================================================================

import 'package:hive/hive.dart';

part 'ceremony_template_model.g.dart';

/// CeremonyTemplateModel - Represents a ceremony package template
/// 
/// Examples:
/// - "ĐẦY THÁNG BÉ GÁI" (type: "Đầy tháng", target: "Bé gái")
/// - "THÔI NÔI BÉ TRAI" (type: "Thôi nôi", target: "Bé trai")
/// - "CÚNG ĐẤT" (type: "Cúng đất", target: null)
@HiveType(typeId: 6)
class CeremonyTemplateModel extends HiveObject {
  
  /// Unique identifier
  @HiveField(0)
  String id;
  
  /// Template name
  /// Example: "ĐẦY THÁNG BÉ GÁI GÓI 1"
  @HiveField(1)
  String name;
  
  /// Ceremony type/category
  /// Examples: "Đầy tháng", "Thôi nôi", "Cúng đất", "Tân gia"
  @HiveField(2)
  String type;
  
  /// Target audience (optional)
  /// Examples: "Bé gái", "Bé trai", null
  @HiveField(3)
  String? target;
  
  /// Detailed description
  @HiveField(4)
  String? description;
  
  /// Base price in VND
  @HiveField(5)
  int basePrice;
  
  /// Is this template still available?
  @HiveField(6)
  bool isActive;
  
  /// When this template was created
  @HiveField(7)
  DateTime createdAt;
  
  /// When this template was last updated
  @HiveField(8)
  DateTime updatedAt;

  CeremonyTemplateModel({
    required this.id,
    required this.name,
    required this.type,
    this.target,
    this.description,
    required this.basePrice,
    this.isActive = true,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) : createdAt = createdAt ?? DateTime.now(),
       updatedAt = updatedAt ?? DateTime.now();

  @override
  String toString() => 'CeremonyTemplateModel(id: $id, name: $name, price: $basePrice)';
}
