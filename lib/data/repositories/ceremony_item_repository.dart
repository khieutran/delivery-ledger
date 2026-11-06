// =============================================================================
// FILE: ceremony_item_repository.dart
// PURPOSE: Handle all CeremonyItem data operations (CRUD)
// =============================================================================
//
// CEREMONY_ITEM TABLE:
// - Master list of all ceremony items (vật phẩm cúng)
// - Used to build ceremony templates
// - Examples: Gà luộc, Heo quay, Hoa cúc, Nhang thơm...
// =============================================================================

import '../local/database_service.dart';
import '../models/ceremony_item_model.dart';

/// CeremonyItemRepository - Handles all ceremony item data operations
class CeremonyItemRepository {
  final DatabaseService _db = DatabaseService.instance;

  /// Initialize default ceremony items if not exist
  /// Call this on app startup (Manager role setup)
  Future<void> seedCeremonyItems() async {
    final existingItems = await getAllCeremonyItems();
    
    if (existingItems.isEmpty) {
      print('🌱 Seeding default ceremony items...');
      
      final defaultItems = [
        // Thực phẩm chính
        {'name': 'Gà luộc chéo cánh', 'unit': 'Con', 'note': 'Gà ta 1,2 - 1,4kg kèm cháo gà và rau gỏi'},
        {'name': 'Heo quay miếng', 'unit': 'Kg', 'note': 'Heo quay giòn da chia thành 13 miếng hoặc để nguyên 1 miếng lớn'},
        {'name': 'Heo sữa quay', 'unit': 'Con', 'note': 'Heo sữa quay giòn da nguyên con kèm bánh bao chiên'},
        {'name': 'Xôi gấc in đậu xanh 250g', 'unit': 'Hộp', 'note': 'Xôi gấc điểm hoa in bằng đậu xanh'},
        {'name': 'Xôi gấc in đậu xanh 500g', 'unit': 'Hộp', 'note': 'Xôi gấc điểm hoa in bằng đậu xanh'},
        {'name': 'Chè 250g', 'unit': 'Hộp', 'note': 'Bé Trai (Đậu trắng) - Bé Gái (Trôi nước)'},
        {'name': 'Chè 500g', 'unit': 'Hộp', 'note': 'Bé Trai (Đậu trắng) - Bé Gái (Trôi nước)'},
        {'name': 'Cháo trắng', 'unit': 'Hộp', 'note': ''},
        {'name': 'Bánh bao đào tiên', 'unit': 'Cái', 'note': ''},
        {'name': 'Bánh bao hình con giáp', 'unit': 'Cái', 'note': 'Bánh bao được làm theo 12 con giáp.'},
        {'name': 'Cơm Chay', 'unit': 'Mâm', 'note': '3 món kho, 1 món xào, 1 canh, 1 cơm'},
        {'name': 'Tam Sên', 'unit': 'Bộ', 'note': '1 miếng thịt ba rọi, 3 quả trứng vịt lộn, 3 hoặc 5 con tôm'},
        {'name': 'Bánh chưng', 'unit': 'Cái', 'note': ''},
        {'name': 'Bánh hỏi', 'unit': 'Đĩa', 'note': ''},
        {'name': 'Chả lụa', 'unit': 'Cây', 'note': ''},
        {'name': 'Trầu têm', 'unit': 'phần', 'note': 'Trầu têm sẵn kèm vôi thuốc'},
        {'name': 'Rau câu', 'unit': 'Phần', 'note': ''},
        {'name': 'Rau Câu Lớn', 'unit': 'Cái', 'note': 'Rau câu lớn để giữa bàn và có hoa điểm.'},
        
        // Trái cây
        {'name': 'Mâm ngũ quả', 'unit': 'phần', 'note': '1 khốm/dứa, 2 thanh long, 2 xoài, 2 táo, 2 quýt'},
        
        // Hoa
        {'name': 'Hoa Cúc Kim Cương', 'unit': 'Bó', 'note': ''},
        {'name': 'Hoa Đồng Tiền ', 'unit': 'Bó', 'note': 'Có là hoa đồng tiền theo tone màu gói cúng hoặc là đồng tiền nhiều màu ở gói thường'},
        {'name': 'Hoa Cát Tường', 'unit': 'Bó', 'note': ''},
        
        // Nhang - Trầm - Nến
        {'name': 'Nhang trầm Hà Nội', 'unit': 'Bó', 'note': ''},
        {'name': 'Nhang Rồng Phụng', 'unit': 'Bó', 'note': ''},
        {'name': 'Đèn Cầy', 'unit': 'Ly', 'note': ''},
        {'name': 'Nến teaight', 'unit': 'Cây', 'note': ''},
        {'name': 'Hũ Sứ', 'unit': 'Hũ', 'note': ''},
        {'name': 'Lư xông trầm sứ', 'unit': 'Cái', 'note': ''},
        {'name': 'Trầm hộp', 'unit': 'Hộp', 'note': ''},
        
        // Giấy tiền vàng mã
        {'name': 'Giấy cúng', 'unit': 'Bộ', 'note': 'Tùy vào gói cúng (giấy độ thế, sớ bình an, vàng thuyền, tiền giấy, giấy cúng mụ, giấy cúng nhà mới, giấy cúng tất niên/tân niên, ...)'},
        
        // Đồ uống - bánh kẹo - gạo muối
        {'name': 'Rượu nếp Hà Nội', 'unit': 'chai', 'note': ''},
        {'name': 'Trà', 'unit': 'Hủ', 'note': ''},
        {'name': 'Nước suối 330ml', 'unit': 'Chai', 'note': ''},
        {'name': 'Nước ngọt', 'unit': 'Lon', 'note': ''},
        {'name': 'Gạo', 'unit': 'Đĩa', 'note': ''},
        {'name': 'Muối', 'unit': 'Đĩa', 'note': ''},
        {'name': 'Bánh Kẹo', 'unit': 'Hộp', 'note': 'Hộp mèo thần tài vàng'},
        
        //Dụng cụ đi kèm
        {'name': 'Ly Sứ', 'unit': 'Cái', 'note': ''},
        {'name': 'Chén, đũa, muỗng', 'unit': 'Bộ', 'note': ''},
        {'name': 'Bình Hoa Xanh', 'unit': 'Cái', 'note': ''},
        {'name': 'Lư Nhang Xanh', 'unit': 'Cái', 'note': ''},
      ];
      
      for (final item in defaultItems) {
        await saveCeremonyItem(CeremonyItemModel(
          id: DatabaseService.generateId(),
          name: item['name']!,
          unit: item['unit']!,
          note: item['note']!.isEmpty ? null : item['note'],
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        ));
      }
      
      print('✅ Seeded ${defaultItems.length} ceremony items');
    }
  }

  /// Save a ceremony item to database
  Future<CeremonyItemModel> saveCeremonyItem(CeremonyItemModel item) async {
    if (item.id.isEmpty) {
      item = CeremonyItemModel(
        id: DatabaseService.generateId(),
        name: item.name,
        unit: item.unit,
        note: item.note,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
    }
    
    await _db.ceremonyItemsBox.put(item.id, item);
    print('💾 Saved ceremony item: ${item.name}');
    return item;
  }

  /// Create a new ceremony item
  Future<CeremonyItemModel> createCeremonyItem({
    required String name,
    required String unit,
    String? note,
  }) async {
    final item = CeremonyItemModel(
      id: DatabaseService.generateId(),
      name: name,
      unit: unit,
      note: note,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
    
    return saveCeremonyItem(item);
  }

  /// Get all ceremony items
  Future<List<CeremonyItemModel>> getAllCeremonyItems() async {
    return _db.ceremonyItemsBox.values.toList();
  }

  /// Get ceremony item by ID
  Future<CeremonyItemModel?> getCeremonyItemById(String id) async {
    return _db.ceremonyItemsBox.get(id);
  }

  /// Search items by name
  Future<List<CeremonyItemModel>> searchByName(String query) async {
    final lowerQuery = query.toLowerCase();
    return _db.ceremonyItemsBox.values
        .where((item) => item.name.toLowerCase().contains(lowerQuery))
        .toList();
  }

  /// Get items sorted by name
  Future<List<CeremonyItemModel>> getItemsSortedByName() async {
    final items = _db.ceremonyItemsBox.values.toList();
    items.sort((a, b) => a.name.compareTo(b.name));
    return items;
  }

  /// Get items by unit type
  Future<List<CeremonyItemModel>> getItemsByUnit(String unit) async {
    return _db.ceremonyItemsBox.values
        .where((item) => item.unit == unit)
        .toList();
  }

  /// Update a ceremony item
  Future<CeremonyItemModel> updateCeremonyItem(CeremonyItemModel item) async {
    final updatedItem = CeremonyItemModel(
      id: item.id,
      name: item.name,
      unit: item.unit,
      note: item.note,
      createdAt: item.createdAt,
      updatedAt: DateTime.now(),
    );
    
    await _db.ceremonyItemsBox.put(updatedItem.id, updatedItem);
    print('📝 Updated ceremony item: ${updatedItem.name}');
    return updatedItem;
  }
  
  /// Delete a ceremony item
  /// WARNING: Should check if item is used in any template first!
  Future<void> deleteCeremonyItem(String id) async {
    await _db.ceremonyItemsBox.delete(id);
    print('🗑️ Deleted ceremony item: $id');
  }

  /// Get total count
  Future<int> getCeremonyItemCount() async {
    return _db.ceremonyItemsBox.length;
  }
}
