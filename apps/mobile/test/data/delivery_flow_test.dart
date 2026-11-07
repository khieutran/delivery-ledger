import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:so_giao_hang/data/local/database_service.dart';
import 'package:so_giao_hang/data/models/order_model.dart';
import 'package:so_giao_hang/data/repositories/delivery_repository.dart';
import 'package:so_giao_hang/data/repositories/order_repository.dart';
import 'package:so_giao_hang/features/orders/presentation/controllers/delivery_viewmodel.dart';

void main() {
  final db = DatabaseService.instance;
  final date = DateTime(2026, 11, 6);
  late Directory dir;
  late DeliveryViewModel viewModel;
  final repository = DeliveryRepository();

  Future<OrderModel> addOrder(String id, String time, {String? status}) async {
    final order = OrderModel(
      id: id,
      customerId: 'c_$id',
      snapshotTemplateName: 'Gói 1',
      ceremonyDate: date,
      ceremonyTime: time,
      ceremonyAddress: 'Địa chỉ',
      totalPrice: 1000000,
      deposit: 0,
      status: status ?? OrderModel.statusPending,
      snapshotCustomerName: 'Khách $id',
      snapshotPhoneNumber: '0900000000',
      createdAt: date,
      updatedAt: date,
    );
    await db.ordersBox.put(id, order);
    return order;
  }

  setUpAll(() async {
    dir = await Directory.systemTemp.createTemp('so_giao_hang_test');
    await db.initialize(storagePath: dir.path);
  });

  tearDownAll(() async {
    await Hive.close();
    await dir.delete(recursive: true);
  });

  setUp(() async {
    await db.ordersBox.clear();
    await db.deliveriesBox.clear();
    viewModel = DeliveryViewModel();
    await viewModel.selectDate(date);
  });

  test('có sẵn user mặc định, không có đơn mẫu', () {
    expect(db.usersBox.containsKey(DatabaseService.defaultUserId), isTrue);
    expect(db.ordersBox.isEmpty, isTrue);
  });

  test('đơn được sắp theo giờ thật, đơn không có giờ xếp cuối', () async {
    await addOrder('a', '1:00 P.M');
    await addOrder('b', '10:00 A.M');
    await addOrder('c', '');
    await addOrder('d', '6:15 A.M');
    await addOrder('e', '12:00 P.M');
    await viewModel.loadOrders();

    expect(viewModel.orders.map((o) => o.id), ['d', 'b', 'e', 'a', 'c']);
  });

  test('START tạo bản ghi giao hàng và chuyển đơn sang đang giao', () async {
    await addOrder('a', '6:15 A.M');
    await addOrder('b', '7:30 A.M');
    await viewModel.loadOrders();

    expect(await viewModel.startDeliveries(), isTrue);

    expect(viewModel.orders.every((o) => o.status == OrderModel.statusConfirmed), isTrue);
    final delivery = await repository.getDeliveryByOrderId('a');
    expect(delivery!.status, 'in_progress');
    expect(delivery.snapshotCustomerName, 'Khách a');
    // Chưa hoàn thành thì chưa có thu nhập
    expect((await repository.getIncomeBreakdown(date)).totalIncome, 0);
  });

  test('hoàn thành đơn đã START thì thu nhập được ghi nhận', () async {
    final order = await addOrder('a', '6:15 A.M');
    await viewModel.loadOrders();
    await viewModel.startDeliveries();

    final ok = await viewModel.completeDelivery(order: order, distanceKm: 20, tip: 50000);

    expect(ok, isTrue);
    expect(viewModel.orders.single.status, OrderModel.statusDelivered);
    final income = await repository.getIncomeBreakdown(date);
    expect(income.orderCount, 1);
    expect(income.totalOrderFee, 120000);
    expect(income.totalDistanceFee, 25000);
    expect(income.totalTip, 50000);
    expect(income.totalIncome, 195000);
    final delivery = await repository.getDeliveryByOrderId('a');
    expect(delivery!.snapshotCustomerName, 'Khách a');
    expect((await repository.getMonthlyIncomeSummary(2026, 11)).totalIncome, 195000);
  });

  test('hoàn thành đơn chưa START vẫn được tính thu nhập', () async {
    final order = await addOrder('a', '6:15 A.M');
    await viewModel.loadOrders();

    await viewModel.completeDelivery(order: order, distanceKm: 5);

    expect((await repository.getDeliveryByOrderId('a'))!.status, 'completed');
    expect((await repository.getIncomeBreakdown(date)).totalIncome, 120000);
  });

  test('đơn thứ hai tính 100k, đơn hủy không chiếm mức đơn đầu', () async {
    final cancelled = await addOrder('a', '6:15 A.M');
    final first = await addOrder('b', '7:30 A.M');
    final second = await addOrder('c', '9:00 A.M');
    await viewModel.loadOrders();
    await viewModel.startDeliveries();
    await viewModel.updateOrder(cancelled.copyWith(status: OrderModel.statusCancelled));

    await viewModel.completeDelivery(order: first, distanceKm: 1);
    await viewModel.completeDelivery(order: second, distanceKm: 1);

    expect((await repository.getDeliveryByOrderId('b'))!.orderFee, 120000);
    expect((await repository.getDeliveryByOrderId('c'))!.orderFee, 100000);
    expect((await repository.getIncomeBreakdown(date)).totalIncome, 220000);
  });

  test('hoàn thành lại một đơn không tính tiền hai lần', () async {
    final order = await addOrder('a', '6:15 A.M');
    await viewModel.loadOrders();

    await viewModel.completeDelivery(order: order, distanceKm: 20);
    await viewModel.completeDelivery(order: order, distanceKm: 99, tip: 1);

    final income = await repository.getIncomeBreakdown(date);
    expect(income.orderCount, 1);
    expect(income.totalIncome, 145000);
  });

  test('cập nhật đơn không làm mất tên khách, số điện thoại và tin nhắn gốc', () async {
    await addOrder('a', '6:15 A.M');
    await db.ordersBox.put('a', db.ordersBox.get('a')!.copyWith(rawText: 'tin nhắn gốc'));
    await viewModel.loadOrders();

    await viewModel.startDeliveries();

    final saved = db.ordersBox.get('a')!;
    expect(saved.snapshotCustomerName, 'Khách a');
    expect(saved.snapshotPhoneNumber, '0900000000');
    expect(saved.rawText, 'tin nhắn gốc');
    expect(viewModel.customerNameOf(viewModel.orders.single), 'Khách a');
  });

  test('hoàn thành đơn hoặc đổi tiền cọc không làm mất tên khách', () async {
    final order = await addOrder('a', '6:15 A.M');
    await viewModel.loadOrders();

    await viewModel.completeDelivery(order: order, distanceKm: 1);
    await OrderRepository().updateDeposit('a', 100000);

    final saved = db.ordersBox.get('a')!;
    expect(saved.status, OrderModel.statusDelivered);
    expect(saved.deposit, 100000);
    expect(saved.snapshotCustomerName, 'Khách a');
    expect(saved.snapshotPhoneNumber, '0900000000');
  });
}
