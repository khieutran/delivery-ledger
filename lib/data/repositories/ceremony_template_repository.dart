// =============================================================================
// FILE: ceremony_template_repository.dart
// PURPOSE: Handle CeremonyTemplate and CeremonyTemplateItem operations
// =============================================================================
//
// CEREMONY_TEMPLATE TABLE:
// - Predefined ceremony packages (mâm cúng)
// - Examples: Mâm cúng đầy tháng, Mâm cúng giỗ, Mâm cúng khai trương...
//
// CEREMONY_TEMPLATE_ITEM TABLE (N:N Junction):
// - Links CeremonyItem to CeremonyTemplate
// - Stores quantity, sort order, and note override
// =============================================================================

import '../local/database_service.dart';
import '../models/ceremony_template_model.dart';
import '../models/ceremony_template_item_model.dart';
import 'ceremony_item_repository.dart';

/// CeremonyTemplateRepository - Handles ceremony template operations
class CeremonyTemplateRepository {
  final DatabaseService _db = DatabaseService.instance;
  final CeremonyItemRepository _itemRepo = CeremonyItemRepository();

  // =========================================================================
  // SEED DATA
  // =========================================================================

  /// Initialize default templates if not exist
  Future<void> seedCeremonyTemplates() async {
    final existingTemplates = await getAllCeremonyTemplates();
    
    if (existingTemplates.isEmpty) {
      print('🌱 Seeding default ceremony templates...');
      
      // Create some example templates
      // Cúng mụ - Gói mặn
      await createCeremonyTemplate(
        name: 'MÂM CÚNG MỤ - GÓI CƠ BẢN',
        type: 'Cúng Mụ',
        target: 'Trẻ Sơ Sinh',
        description: 'Mâm Cúng Mụ đầy đủ cơ bản vật phẩm',
        basePrice: 1480000,
        isActive: true,
      );

      await createCeremonyTemplate(
        name: 'MÂM CÚNG MỤ - GÓI 1',
        type: 'Cúng Mụ',
        target: 'Trẻ Sơ Sinh',
        description: 'Mâm Cúng Mụ đầy đủ cơ bản vật phẩm',
        basePrice: 1480000,
        isActive: true,
      );

      await createCeremonyTemplate(
        name: 'MÂM CÚNG MỤ - GÓI 2',
        type: 'Cúng Mụ',
        target: 'Trẻ Sơ Sinh',
        description: 'Mâm Cúng Mụ đầy đủ cơ bản vật phẩm',
        basePrice: 1480000,
        isActive: true,
      );

      await createCeremonyTemplate(
        name: 'MÂM CÚNG MỤ - GÓI 2 NÂNG CAO',
        type: 'Cúng Mụ',
        target: 'Trẻ Sơ Sinh',
        description: 'Mâm Cúng Mụ đầy đủ cơ bản vật phẩm',
        basePrice: 1480000,
        isActive: true,
      );

      await createCeremonyTemplate(
        name: 'MÂM CÚNG MỤ - GÓI 3',
        type: 'Cúng Mụ',
        target: 'Trẻ Sơ Sinh',
        description: 'Mâm Cúng Mụ đầy đủ cơ bản vật phẩm',
        basePrice: 1480000,
        isActive: true,
      );
      
      await createCeremonyTemplate(
        name: 'MÂM CÚNG MỤ - GÓI VIP',
        type: 'Đầy tháng',
        target: 'Em bé',
        description: 'Mâm cúng đầy tháng cao cấp với heo quay và nhiều vật phẩm',
        basePrice: 3500000,
        isActive: true,
      );

      await createCeremonyTemplate(
        name: 'MÂM CÚNG MỤ - GÓI THEO TONE MÀU',
        type: 'Đầy tháng',
        target: 'Em bé',
        description: 'Mâm cúng đầy tháng cao cấp với heo quay và nhiều vật phẩm',
        basePrice: 3500000,
        isActive: true,
      );

      await createCeremonyTemplate(
        name: 'MÂM CÚNG MỤ - GÓI THEO TONE MÀU CAO CẤP',
        type: 'Đầy tháng',
        target: 'Em bé',
        description: 'Mâm cúng mụ gồm các vật phẩm theo tone màu tùy chọn',
        basePrice: 3680000,
        isActive: true,
      );
      
      await createCeremonyTemplate(
        name: 'Mâm cúng giỗ (Tiêu chuẩn)',
        type: 'Giỗ',
        target: 'Ông bà tổ tiên',
        description: 'Mâm cúng giỗ truyền thống với gà luộc và xôi',
        basePrice: 2000000,
        isActive: true,
      );
      
      await createCeremonyTemplate(
        name: 'Mâm cúng khai trương',
        type: 'Khai trương',
        target: 'Thần tài',
        description: 'Mâm cúng khai trương cửa hàng, công ty',
        basePrice: 2500000,
        isActive: true,
      );
      
      await createCeremonyTemplate(
        name: 'Mâm cúng thôi nôi',
        type: 'Thôi nôi',
        target: 'Em bé',
        description: 'Mâm cúng thôi nôi 1 tuổi cho bé',
        basePrice: 2800000,
        isActive: true,
      );
      
      print('✅ Seeded 5 ceremony templates');
    }
  }

  // =========================================================================
  // CREATE - CeremonyTemplate
  // =========================================================================

  /// Save a ceremony template
  Future<CeremonyTemplateModel> saveCeremonyTemplate(
    CeremonyTemplateModel template,
  ) async {
    String id = template.id;
    if (id.isEmpty) {
      id = DatabaseService.generateId();
      template = CeremonyTemplateModel(
        id: id,
        name: template.name,
        type: template.type,
        target: template.target,
        description: template.description,
        basePrice: template.basePrice,
        isActive: template.isActive,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
    }
    
    await _db.ceremonyTemplatesBox.put(id, template);
    print('💾 Saved ceremony template: ${template.name}');
    return template;
  }

  /// Create a new ceremony template
  Future<CeremonyTemplateModel> createCeremonyTemplate({
    required String name,
    required String type,
    String? target,
    String? description,
    required int basePrice,
    bool isActive = true,
  }) async {
    final template = CeremonyTemplateModel(
      id: DatabaseService.generateId(),
      name: name,
      type: type,
      target: target,
      description: description,
      basePrice: basePrice,
      isActive: isActive,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
    
    return saveCeremonyTemplate(template);
  }

  // =========================================================================
  // READ - CeremonyTemplate
  // =========================================================================

  /// Get all ceremony templates
  Future<List<CeremonyTemplateModel>> getAllCeremonyTemplates() async {
    return _db.ceremonyTemplatesBox.values.toList();
  }

  /// Get only active templates (for staff to use)
  Future<List<CeremonyTemplateModel>> getActiveCeremonyTemplates() async {
    return _db.ceremonyTemplatesBox.values
        .where((template) => template.isActive)
        .toList();
  }

  /// Get template by ID
  Future<CeremonyTemplateModel?> getCeremonyTemplateById(String id) async {
    return _db.ceremonyTemplatesBox.get(id);
  }

  /// Search templates by name
  Future<List<CeremonyTemplateModel>> searchByName(String query) async {
    final lowerQuery = query.toLowerCase();
    return _db.ceremonyTemplatesBox.values
        .where((t) => t.name.toLowerCase().contains(lowerQuery))
        .toList();
  }

  /// Get templates by type
  Future<List<CeremonyTemplateModel>> getTemplatesByType(String type) async {
    return _db.ceremonyTemplatesBox.values
        .where((t) => t.type == type)
        .toList();
  }

  /// Get all unique template types
  Future<List<String>> getAllTemplateTypes() async {
    final templates = _db.ceremonyTemplatesBox.values.toList();
    final types = <String>[];
    for (final t in templates) {
      if (t.type.isNotEmpty) {
        types.add(t.type);
      }
    }
    final uniqueTypes = types.toSet().toList();
    uniqueTypes.sort();
    return uniqueTypes;
  }

  // =========================================================================
  // UPDATE - CeremonyTemplate
  // =========================================================================

  /// Update a ceremony template
  Future<CeremonyTemplateModel> updateCeremonyTemplate(
    CeremonyTemplateModel template,
  ) async {
    final updatedTemplate = CeremonyTemplateModel(
      id: template.id,
      name: template.name,
      type: template.type,
      target: template.target,
      description: template.description,
      basePrice: template.basePrice,
      isActive: template.isActive,
      createdAt: template.createdAt,
      updatedAt: DateTime.now(),
    );
    
    await _db.ceremonyTemplatesBox.put(updatedTemplate.id, updatedTemplate);
    print('📝 Updated ceremony template: ${updatedTemplate.name}');
    return updatedTemplate;
  }

  /// Deactivate a template (soft delete)
  Future<CeremonyTemplateModel> deactivateTemplate(String id) async {
    final template = await getCeremonyTemplateById(id);
    if (template == null) {
      throw Exception('Template not found: $id');
    }
    
    final deactivated = CeremonyTemplateModel(
      id: template.id,
      name: template.name,
      type: template.type,
      target: template.target,
      description: template.description,
      basePrice: template.basePrice,
      isActive: false,
      createdAt: template.createdAt,
      updatedAt: DateTime.now(),
    );
    
    await _db.ceremonyTemplatesBox.put(deactivated.id, deactivated);
    print('🔒 Deactivated template: ${deactivated.name}');
    return deactivated;
  }

  // =========================================================================
  // DELETE - CeremonyTemplate
  // =========================================================================

  /// Delete a template permanently
  Future<void> deleteCeremonyTemplate(String id) async {
    // Also delete all template items
    await deleteAllTemplateItems(id);
    
    await _db.ceremonyTemplatesBox.delete(id);
    print('🗑️ Deleted ceremony template: $id');
  }

  // =========================================================================
  // CREATE - CeremonyTemplateItem (Junction table)
  // =========================================================================

  /// Add an item to a template
  Future<CeremonyTemplateItemModel> addItemToTemplate({
    required String ceremonyTemplateId,
    required String ceremonyItemId,
    required int quantity,
    String? noteOverride,
    int sortOrder = 0,
  }) async {
    // Generate composite key
    final key = '${ceremonyTemplateId}_$ceremonyItemId';
    
    final templateItem = CeremonyTemplateItemModel(
      ceremonyTemplateId: ceremonyTemplateId,
      ceremonyItemId: ceremonyItemId,
      quantity: quantity,
      noteOverride: noteOverride,
      sortOrder: sortOrder,
    );
    
    await _db.ceremonyTemplateItemsBox.put(key, templateItem);
    print('➕ Added item to template: $ceremonyItemId → $ceremonyTemplateId');
    return templateItem;
  }

  // =========================================================================
  // READ - CeremonyTemplateItem
  // =========================================================================

  /// Get all items for a template
  Future<List<CeremonyTemplateItemModel>> getTemplateItems(
    String templateId,
  ) async {
    final items = _db.ceremonyTemplateItemsBox.values
        .where((item) => item.ceremonyTemplateId == templateId)
        .toList();
    
    // Sort by sortOrder
    items.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    return items;
  }

  /// Get template items with full item details
  Future<List<Map<String, dynamic>>> getTemplateItemsWithDetails(
    String templateId,
  ) async {
    final templateItems = await getTemplateItems(templateId);
    final result = <Map<String, dynamic>>[];
    
    for (final templateItem in templateItems) {
      final item = await _itemRepo.getCeremonyItemById(
        templateItem.ceremonyItemId,
      );
      
      if (item != null) {
        result.add({
          'templateItem': templateItem,
          'item': item,
          'displayNote': templateItem.noteOverride ?? item.note,
        });
      }
    }
    
    return result;
  }

  /// Get full template with all items
  Future<Map<String, dynamic>?> getTemplateWithItems(String templateId) async {
    final template = await getCeremonyTemplateById(templateId);
    if (template == null) return null;
    
    final items = await getTemplateItemsWithDetails(templateId);
    
    return {
      'template': template,
      'items': items,
      'itemCount': items.length,
    };
  }

  // =========================================================================
  // UPDATE - CeremonyTemplateItem
  // =========================================================================

  /// Update item quantity in template
  Future<CeremonyTemplateItemModel> updateTemplateItem({
    required String ceremonyTemplateId,
    required String ceremonyItemId,
    int? quantity,
    String? noteOverride,
    int? sortOrder,
  }) async {
    final key = '${ceremonyTemplateId}_$ceremonyItemId';
    final existing = _db.ceremonyTemplateItemsBox.get(key);
    
    if (existing == null) {
      throw Exception('Template item not found');
    }
    
    final updated = CeremonyTemplateItemModel(
      ceremonyTemplateId: ceremonyTemplateId,
      ceremonyItemId: ceremonyItemId,
      quantity: quantity ?? existing.quantity,
      noteOverride: noteOverride ?? existing.noteOverride,
      sortOrder: sortOrder ?? existing.sortOrder,
    );
    
    await _db.ceremonyTemplateItemsBox.put(key, updated);
    return updated;
  }

  // =========================================================================
  // DELETE - CeremonyTemplateItem
  // =========================================================================

  /// Remove an item from a template
  Future<void> removeItemFromTemplate({
    required String ceremonyTemplateId,
    required String ceremonyItemId,
  }) async {
    final key = '${ceremonyTemplateId}_$ceremonyItemId';
    await _db.ceremonyTemplateItemsBox.delete(key);
    print('➖ Removed item from template: $ceremonyItemId');
  }

  /// Remove all items from a template
  Future<void> deleteAllTemplateItems(String templateId) async {
    final items = await getTemplateItems(templateId);
    
    for (final item in items) {
      final key = '${templateId}_${item.ceremonyItemId}';
      await _db.ceremonyTemplateItemsBox.delete(key);
    }
    
    print('🗑️ Deleted all items from template: $templateId');
  }

  // =========================================================================
  // STATISTICS
  // =========================================================================

  /// Get template count
  Future<int> getTemplateCount() async {
    return _db.ceremonyTemplatesBox.length;
  }

  /// Get active template count
  Future<int> getActiveTemplateCount() async {
    return _db.ceremonyTemplatesBox.values
        .where((t) => t.isActive)
        .length;
  }
}
