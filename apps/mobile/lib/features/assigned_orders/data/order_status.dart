/// Đơn đã tới nơi hoặc đã hoàn thành: đứng đầu tuyến theo giờ tới, không kéo đổi thứ tự, không báo trễ.
bool isArrivedOrDone(String status) => status == 'ARRIVED' || status == 'COMPLETED';
