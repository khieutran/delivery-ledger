/// Mẫu bày trí cho nhân viên: tên, các bước, id ảnh (`GET /me/templates/:id`, specs/013 US2).
class TemplateInfo {
  const TemplateInfo({
    required this.id,
    required this.name,
    required this.steps,
    required this.photoIds,
    required this.isActive,
  });

  factory TemplateInfo.fromJson(Map<String, dynamic> json) => TemplateInfo(
    id: json['id'] as String,
    name: json['name'] as String,
    steps: ((json['steps'] as List<dynamic>?) ?? const []).cast<String>(),
    photoIds: ((json['photoIds'] as List<dynamic>?) ?? const []).cast<String>(),
    isActive: json['isActive'] as bool? ?? true,
  );

  final String id;
  final String name;
  final List<String> steps;
  final List<String> photoIds;

  /// Mẫu đã ngưng vẫn mở được từ đơn cũ.
  final bool isActive;

  bool get isEmpty => steps.isEmpty && photoIds.isEmpty;

  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'steps': steps, 'photoIds': photoIds, 'isActive': isActive};
}

/// Dữ liệu tra cứu kèm giờ của bản lưu khi đang mất mạng (null là vừa tải từ máy chủ).
class Fetched<T> {
  const Fetched(this.data, {this.offlineAt});

  final T data;
  final DateTime? offlineAt;
}
