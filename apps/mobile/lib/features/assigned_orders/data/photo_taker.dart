import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';

import 'location_tracker.dart';

/// Ảnh tới nơi kèm giờ và vị trí chụp.
class TakenPhoto {
  const TakenPhoto({required this.bytes, required this.takenAt, this.lat, this.lng, this.accuracy});
  final Uint8List bytes;
  final DateTime takenAt;
  final double? lat, lng, accuracy;
}

/// Máy ảnh không mở được (lỗi máy, bị chặn quyền).
class CameraUnavailable implements Exception {
  const CameraUnavailable(this.message);
  final String message;
}

/// Chụp ảnh tới nơi. Trả null khi nhân viên tắt máy ảnh mà không chụp.
abstract class PhotoTaker {
  Future<TakenPhoto?> take();
}

/// Bản thật: máy ảnh của hệ thống, không cho chọn ảnh có sẵn (research R3).
class SystemCamera implements PhotoTaker {
  SystemCamera(this.location);

  final LocationTracker location;
  final _picker = ImagePicker();

  @override
  Future<TakenPhoto?> take() async {
    final XFile? file;
    try {
      file = await _picker.pickImage(source: ImageSource.camera, maxWidth: 1600, imageQuality: 70);
    } catch (error) {
      throw CameraUnavailable('Không mở được máy ảnh: $error');
    }
    if (file == null) return null;
    final bytes = await file.readAsBytes();
    final takenAt = DateTime.now().toUtc();
    final fix = await location.current();
    return TakenPhoto(bytes: bytes, takenAt: takenAt, lat: fix?.lat, lng: fix?.lng, accuracy: fix?.accuracy);
  }
}
