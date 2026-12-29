import 'dart:async';

import 'package:flutter_mvvm_riverpod/constants/constants.dart';
import 'package:flutter_mvvm_riverpod/extensions/currency_extension.dart';
import 'package:flutter_mvvm_riverpod/features/coffee_order/model/cafe_table.dart';
import 'package:flutter_mvvm_riverpod/features/coffee_order/model/coffee_order.dart';
import 'package:flutter_mvvm_riverpod/features/coffee_order/model/drink_options.dart';
import 'package:flutter_mvvm_riverpod/features/coffee_order/model/order_line.dart';
import 'package:flutter_mvvm_riverpod/features/coffee_order/model/product.dart';
import 'package:flutter_mvvm_riverpod/features/coffee_order/model/revenue_report.dart';
import 'package:flutter_mvvm_riverpod/features/coffee_order/repository/local_order_repository.dart';
import 'package:flutter_mvvm_riverpod/features/coffee_order/repository/menu_repository.dart';
import 'package:flutter_mvvm_riverpod/features/coffee_order/repository/order_repository.dart';
import 'package:flutter_mvvm_riverpod/features/coffee_order/repository/table_repository.dart';
import 'package:flutter_mvvm_riverpod/features/coffee_order/ui/state/coffee_order_state.dart';
import 'package:flutter_mvvm_riverpod/features/coffee_order/ui/view_model/coffee_order_view_model.dart';
import 'package:flutter_mvvm_riverpod/features/coffee_order/ui/view_model/menu_view_model.dart';
import 'package:flutter_mvvm_riverpod/features/coffee_order/ui/view_model/owner_view_model.dart';
import 'package:flutter_mvvm_riverpod/features/coffee_order/ui/view_model/revenue_report_provider.dart';
import 'package:flutter_mvvm_riverpod/features/coffee_order/ui/view_model/table_view_model.dart';
import 'package:flutter_mvvm_riverpod/features/coffee_order/ui/widgets/payment_sheet.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _coffee = Product(
  id: 'coffee',
  name: 'Cà phê sữa',
  category: ProductCategory.coffee,
  price: 29000,
);
const _cake = Product(
  id: 'cake',
  name: 'Tiramisu',
  category: ProductCategory.cake,
  price: 45000,
);
const _pearl = Topping(id: 'pearl', name: 'Trân châu', price: 7000);

OrderLine _coffeeLine(String id, {DrinkSize size = DrinkSize.small}) =>
    OrderLine(id: id, product: _coffee, options: DrinkOptions(size: size));

class _FailingRepository extends LocalOrderRepository {
  @override
  Future<void> writeOrders(List<CoffeeOrder> orders) =>
      throw Exception('disk full');
}

/// Stands for a shop whose own orders stay as they are while another one sells.
class _OtherShopRepository extends LocalOrderRepository {
  final otherShop = StreamController<List<CoffeeOrder>>.broadcast(sync: true);
  int revenue = 0;

  @override
  Stream<List<CoffeeOrder>> get changes => otherShop.stream;

  @override
  Future<RevenueReport> getReport({
    required DateTime from,
    required DateTime to,
    bool isAllShops = false,
  }) async =>
      RevenueReport(
        orderCount: 1,
        revenue: revenue,
        cashRevenue: 0,
        topProducts: [],
        recentOrders: [],
      );
}

void main() {
  test('every product on the menu has a bundled picture', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    for (final product in sampleProducts) {
      final data = await rootBundle.load(product.image!);
      expect(data.lengthInBytes, greaterThan(0), reason: product.id);
    }
  });

  late ProviderContainer container;
  late CoffeeOrderViewModel viewModel;

  CoffeeOrderState state() =>
      container.read(coffeeOrderViewModelProvider).requireValue;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    container = ProviderContainer();
    addTearDown(container.dispose);
    viewModel = container.read(coffeeOrderViewModelProvider.notifier);
  });

  test('formats amounts in dong', () {
    expect(0.toVnd(), '0đ');
    expect(500.toVnd(), '500đ');
    expect(35000.toVnd(), '35.000đ');
    expect(1250000.toVnd(), '1.250.000đ');
    expect((-35000).toVnd(), '-35.000đ');
  });

  test('a line costs product, size and toppings times quantity', () {
    const line = OrderLine(
      id: '1',
      product: _coffee,
      quantity: 2,
      options: DrinkOptions(size: DrinkSize.large, toppings: [_pearl]),
    );
    expect(line.total, (29000 + 10000 + 7000) * 2);
  });

  test('suggests only cash amounts above the total', () {
    expect(suggestCashAmounts(61000), [70000, 100000, 200000, 500000]);
    expect(suggestCashAmounts(500000), [600000]);
  });

  group('menu', () {
    Future<List<Product>> savedMenu() => LocalMenuRepository().getProducts();

    test('starts from the sample menu', () async {
      expect(
          await container.read(menuViewModelProvider.future), sampleProducts);
    });

    test('keeps edited, added and removed products', () async {
      final menu = container.read(menuViewModelProvider.notifier);
      final edited =
          sampleProducts.first.copyWith(price: 27000, isAvailable: false);
      await menu.save(edited);
      await menu.save(_coffee.copyWith(id: 'new'));
      await menu.remove(sampleProducts[1].id);

      final saved = await savedMenu();
      expect(saved.first, edited);
      expect(saved.last.id, 'new');
      expect(saved, hasLength(sampleProducts.length));
      expect(container.read(menuViewModelProvider).value, saved);
    });

    test('a picture is kept in the menu but not copied into orders', () async {
      final product = _coffee.copyWith(
        image: Uri.dataFromBytes([1, 2, 3], mimeType: 'image/*').toString(),
      );
      await container.read(menuViewModelProvider.notifier).save(product);
      final id =
          (await viewModel.addLine(OrderLine(id: '1', product: product)))!;

      expect((await savedMenu()).last.image, product.image);
      expect(state().orderById(id)!.lines.single.product.image, isNull);
    });

    test('a new price leaves orders already taken alone', () async {
      final id = (await viewModel.addLine(_coffeeLine('1'), tableNumber: 3))!;
      await container
          .read(menuViewModelProvider.notifier)
          .save(_coffee.copyWith(price: 99000));

      expect(state().orderById(id)!.total, 29000);
    });
  });

  group('tables', () {
    test('keeps added, renamed and removed tables', () async {
      await container.read(tableViewModelProvider.future);
      final tables = container.read(tableViewModelProvider.notifier);
      await tables.save(CafeTable(number: tables.nextNumber, name: 'Sân'));
      await tables.save(const CafeTable(number: 1, name: 'Cửa sổ'));
      await tables.remove(2);

      final saved = await LocalTableRepository().getTables();
      expect(saved, hasLength(LocalTableRepository.sampleTableCount));
      expect(saved.first.name, 'Cửa sổ');
      expect(saved.last, const CafeTable(number: 13, name: 'Sân'));
      expect(saved.map((it) => it.number), isNot(contains(2)));
    });
  });

  group('owner', () {
    late OwnerViewModel owner;

    setUp(() async {
      owner = container.read(ownerViewModelProvider.notifier);
      await container.read(ownerViewModelProvider.future);
    });

    bool isOwner() => container.read(ownerViewModelProvider).value!.isOwner;

    test('starts as staff again after a restart, with the PIN kept', () async {
      expect(isOwner(), isFalse);
      expect(await owner.setPin('1234'), isTrue);
      expect(isOwner(), isTrue);

      final restarted = ProviderContainer();
      addTearDown(restarted.dispose);
      final state = await restarted.read(ownerViewModelProvider.future);
      expect((state.hasPin, state.isOwner), (true, false));
    });

    test('only the right PIN lets the owner in', () async {
      await owner.setPin('1234');
      owner.lock();
      expect(await owner.unlock('0000'), UnlockResult.wrongPin);
      expect(isOwner(), isFalse);
      expect(await owner.unlock('1234'), UnlockResult.unlocked);
      expect(isOwner(), isTrue);
    });

    test('staff cannot replace the PIN', () async {
      await owner.setPin('1234');
      owner.lock();
      expect(await owner.setPin('9999'), isFalse);
      expect(await owner.unlock('9999'), UnlockResult.wrongPin);
    });

    test('pauses after five wrong PINs, even for the right one', () async {
      await owner.setPin('1234');
      owner.lock();
      for (var i = 0; i < 4; i++) {
        expect(await owner.unlock('0000'), UnlockResult.wrongPin);
      }
      expect(await owner.unlock('0000'), UnlockResult.tooManyAttempts);
      expect(await owner.unlock('1234'), UnlockResult.tooManyAttempts);
    });

    test('the PIN is not stored as it is', () async {
      await owner.setPin('1234');
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(Constants.ownerPinKey), isNot(contains('1234')));
    });
  });

  group('order', () {
    test('same drink shares a line, another size gets its own', () async {
      final id = (await viewModel.addLine(_coffeeLine('1'), tableNumber: 3))!;
      await viewModel.addLine(_coffeeLine('2'), orderId: id);
      await viewModel.addLine(
        _coffeeLine('3', size: DrinkSize.large),
        orderId: id,
      );

      final order = state().openOrderOfTable(3)!;
      expect(order.lines.map((it) => it.quantity), [2, 1]);
      expect(order.total, 29000 * 2 + 39000);
    });

    test('a drink already at the bar is not changed by a new one', () async {
      final id = (await viewModel.addLine(_coffeeLine('1'), tableNumber: 3))!;
      await viewModel.sendToBar(id);
      await viewModel.addLine(_coffeeLine('2'), orderId: id);
      await viewModel.changeQuantity(id, '1', 5);

      expect(
        state().orderById(id)!.lines.map((it) => (it.quantity, it.status)),
        [(1, OrderLineStatus.preparing), (1, OrderLineStatus.draft)],
      );
    });

    test('removing the last line frees the table', () async {
      final id = (await viewModel.addLine(_coffeeLine('1'), tableNumber: 3))!;
      await viewModel.changeQuantity(id, '1', 0);

      expect(state().openOrderOfTable(3), isNull);
    });

    test('takeaway paid first still reaches the bar', () async {
      final id = (await viewModel.addLine(_coffeeLine('1')))!;
      expect(state().openTakeaways, hasLength(1));
      await viewModel.pay(
        id,
        method: PaymentMethod.cash,
        cashReceived: 50000,
      );

      expect(state().openTakeaways, isEmpty);
      expect(state().orderById(id)!.change, 21000);
      expect(state().barQueue.single.id, id);

      await viewModel.completeLines(id);
      expect(state().barQueue, isEmpty);
      expect(state().orderById(id)!.isPaid, isTrue);
    });

    test('cancelling takes the order off the bar and the table', () async {
      final id = (await viewModel.addLine(_coffeeLine('1'), tableNumber: 3))!;
      await viewModel.sendToBar(id);
      await viewModel.cancel(id);

      expect(state().openOrderOfTable(3), isNull);
      expect(state().barQueue, isEmpty);
    });

    test('numbers go up within the day', () async {
      final first =
          (await viewModel.addLine(_coffeeLine('1'), tableNumber: 1))!;
      final second =
          (await viewModel.addLine(_coffeeLine('2'), tableNumber: 2))!;

      expect(state().orderById(first)!.code, '#001');
      expect(state().orderById(second)!.code, '#002');
    });

    test('orders are back after a restart', () async {
      final id = (await viewModel.addLine(
        const OrderLine(
          id: '1',
          product: _coffee,
          options: DrinkOptions(toppings: [_pearl]),
        ),
        tableNumber: 3,
      ))!;
      await viewModel.sendToBar(id);

      expect(await LocalOrderRepository().getOrders(), state().orders);
    });

    test('a failed save is reported and keeps the order on screen', () async {
      final failing = ProviderContainer(
        overrides: [
          orderRepositoryProvider.overrideWithValue(_FailingRepository()),
        ],
      );
      addTearDown(failing.dispose);
      await failing
          .read(coffeeOrderViewModelProvider.notifier)
          .addLine(_coffeeLine('1'), tableNumber: 3);

      final failedState =
          failing.read(coffeeOrderViewModelProvider).requireValue;
      expect(failedState.isSaveFailed, isTrue);
      expect(failedState.openOrderOfTable(3), isNotNull);
    });
  });

  test('report counts only orders paid in the period', () {
    CoffeeOrder order(
      String id,
      OrderStatus status,
      DateTime? paidAt,
      PaymentMethod? method,
    ) =>
        CoffeeOrder(
          id: id,
          number: 1,
          createdAt: DateTime(2026, 1, 1),
          status: status,
          paidAt: paidAt,
          paymentMethod: method,
          lines: const [
            OrderLine(id: '1', product: _coffee, quantity: 2),
            OrderLine(id: '2', product: _cake),
          ],
        );

    final report = RevenueReport.fromOrders(
      [
        order('a', OrderStatus.paid, DateTime(2026, 1, 2), PaymentMethod.cash),
        order(
          'b',
          OrderStatus.paid,
          DateTime(2026, 1, 2, 23, 59),
          PaymentMethod.transfer,
        ),
        order('c', OrderStatus.paid, DateTime(2026, 1, 3), PaymentMethod.cash),
        order('d', OrderStatus.open, null, null),
        order('e', OrderStatus.cancelled, null, null),
      ],
      from: DateTime(2026, 1, 2),
      to: DateTime(2026, 1, 3),
    );

    expect(report.recentOrders.map((it) => it.id), ['b', 'a']);
    expect(report.revenue, 103000 * 2);
    expect(report.cashRevenue, 103000);
    expect(report.transferRevenue, 103000);
    expect(report.averageOrder, 103000);
    expect(
      report.topProducts.map((it) => (it.name, it.quantity, it.revenue)),
      [('Cà phê sữa', 4, 116000), ('Tiramisu', 2, 90000)],
    );
  });

  test('the report follows sales of another shop', () async {
    final repository = _OtherShopRepository();
    final container = ProviderContainer(
      overrides: [orderRepositoryProvider.overrideWithValue(repository)],
    );
    addTearDown(container.dispose);
    final report = revenueReportProvider(days: 1, isAllShops: true);
    container.listen(report, (_, __) {});
    expect((await container.read(report.future)).revenue, 0);

    repository.revenue = 39000;
    repository.otherShop.add([]);
    expect((await container.read(report.future)).revenue, 39000);
  });
}
