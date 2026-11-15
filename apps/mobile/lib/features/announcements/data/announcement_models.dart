/// Một thông báo công ty nhân viên thấy (`GET /me/announcements`, specs/013 US3).
class CourierAnnouncement {
  const CourierAnnouncement({
    required this.id,
    required this.title,
    required this.body,
    required this.createdAt,
    required this.read,
    this.editedAt,
  });

  factory CourierAnnouncement.fromJson(Map<String, dynamic> json) => CourierAnnouncement(
    id: json['id'] as String,
    title: json['title'] as String,
    body: json['body'] as String,
    createdAt: DateTime.parse(json['createdAt'] as String),
    editedAt: json['editedAt'] == null ? null : DateTime.parse(json['editedAt'] as String),
    read: json['read'] as bool? ?? false,
  );

  final String id;
  final String title;
  final String body;
  final DateTime createdAt;
  final DateTime? editedAt;
  final bool read;

  CourierAnnouncement copyWith({bool? read}) => CourierAnnouncement(
    id: id,
    title: title,
    body: body,
    createdAt: createdAt,
    editedAt: editedAt,
    read: read ?? this.read,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'body': body,
    'createdAt': createdAt.toUtc().toIso8601String(),
    'editedAt': editedAt?.toUtc().toIso8601String(),
    'read': read,
  };
}
