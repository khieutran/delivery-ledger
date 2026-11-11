import 'dart:convert';
import 'dart:typed_data';

import 'package:hive/hive.dart';

/// Ô ảnh trên màn Ảnh báo cáo: ba ô bắt buộc, hai ô thêm, và ảnh chuyển khoản ở bước thanh toán.
enum PhotoSlot { before, after, overview, extra1, extra2, transfer }

const requiredSlots = [PhotoSlot.before, PhotoSlot.after, PhotoSlot.overview];
const reportSlots = [PhotoSlot.before, PhotoSlot.after, PhotoSlot.overview, PhotoSlot.extra1, PhotoSlot.extra2];

/// Loại ảnh gửi lên máy chủ.
String photoKind(PhotoSlot slot) => switch (slot) {
  PhotoSlot.before => 'BEFORE',
  PhotoSlot.after => 'AFTER',
  PhotoSlot.overview => 'OVERVIEW',
  PhotoSlot.extra1 || PhotoSlot.extra2 => 'EXTRA',
  PhotoSlot.transfer => 'TRANSFER',
};

String slotLabel(PhotoSlot slot) => switch (slot) {
  PhotoSlot.before => 'Ảnh trước',
  PhotoSlot.after => 'Ảnh sau',
  PhotoSlot.overview => 'Ảnh toàn cảnh',
  PhotoSlot.extra1 || PhotoSlot.extra2 => 'Ảnh thêm',
  PhotoSlot.transfer => 'Ảnh chuyển khoản',
};

/// Một ảnh đã chụp trên máy; mã do app sinh để máy chủ không lưu trùng.
class DraftPhoto {
  const DraftPhoto({
    required this.id,
    required this.slot,
    required this.bytes,
    required this.takenAt,
    this.lat,
    this.lng,
    this.accuracy,
  });

  factory DraftPhoto.fromJson(Map<String, dynamic> json) => DraftPhoto(
    id: json['id'] as String,
    slot: PhotoSlot.values.byName(json['slot'] as String),
    bytes: base64Decode(json['data'] as String),
    takenAt: DateTime.parse(json['takenAt'] as String),
    lat: (json['lat'] as num?)?.toDouble(),
    lng: (json['lng'] as num?)?.toDouble(),
    accuracy: (json['accuracy'] as num?)?.toDouble(),
  );

  final String id;
  final PhotoSlot slot;
  final Uint8List bytes;
  final DateTime takenAt;
  final double? lat, lng, accuracy;

  Map<String, dynamic> toJson() => {
    'id': id,
    'slot': slot.name,
    'data': base64Encode(bytes),
    'takenAt': takenAt.toUtc().toIso8601String(),
    'lat': lat,
    'lng': lng,
    'accuracy': accuracy,
  };

  /// Thân yêu cầu `POST /me/orders/:id/photos`.
  Map<String, dynamic> toUpload() => {
    'id': id,
    'kind': photoKind(slot),
    'data': base64Encode(bytes),
    'takenAt': takenAt.toUtc().toIso8601String(),
    'lat': ?lat,
    'lng': ?lng,
    'accuracy': ?accuracy,
  };
}

/// Ảnh và lựa chọn thanh toán đang nhập của một đơn, sống qua tắt app.
class CompletionDraft {
  CompletionDraft({required this.orderId, Map<PhotoSlot, DraftPhoto>? photos}) : photos = Map.unmodifiable(photos ?? {});

  factory CompletionDraft.fromJson(Map<String, dynamic> json) => CompletionDraft(
    orderId: json['orderId'] as String,
    photos: {
      for (final item in json['photos'] as List? ?? [])
        PhotoSlot.values.byName((item as Map)['slot'] as String): DraftPhoto.fromJson(Map<String, dynamic>.from(item)),
    },
  );

  final String orderId;
  final Map<PhotoSlot, DraftPhoto> photos;

  List<PhotoSlot> get missing => [
    for (final slot in requiredSlots)
      if (!photos.containsKey(slot)) slot,
  ];

  bool get reportReady => missing.isEmpty;

  List<DraftPhoto> get reportPhotos => [
    for (final slot in reportSlots) ?photos[slot],
  ];

  CompletionDraft withPhoto(DraftPhoto photo) => CompletionDraft(orderId: orderId, photos: {...photos, photo.slot: photo});

  CompletionDraft withoutPhoto(PhotoSlot slot) =>
      CompletionDraft(orderId: orderId, photos: {...photos}..remove(slot));

  Map<String, dynamic> toJson() => {
    'orderId': orderId,
    'photos': [for (final photo in photos.values) photo.toJson()],
  };
}

/// Bản nháp theo đơn trong Hive.
class CompletionDraftStore {
  CompletionDraftStore(this.box);

  final Box<dynamic> box;

  CompletionDraft get(String orderId) {
    final raw = box.get(orderId);
    return raw == null
        ? CompletionDraft(orderId: orderId)
        : CompletionDraft.fromJson(Map<String, dynamic>.from(raw as Map));
  }

  Future<void> save(CompletionDraft draft) => box.put(draft.orderId, draft.toJson());

  Future<void> delete(String orderId) => box.delete(orderId);

  Future<void> clear() => box.clear();
}
