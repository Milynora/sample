import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:h2go/main.dart';
import 'package:h2go/core/constants.dart';
import 'package:h2go/features/customer/domain/customer_models.dart';
import 'package:h2go/features/customer/presentation/pages/customer_home_screen.dart';
import 'package:h2go/features/customer/presentation/pages/customer_profile_edit_dialog.dart';
import 'package:h2go/model/rider_code.dart';
import 'package:h2go/model/app_user.dart';
import 'package:h2go/model/order.dart' as backend_order;
import 'package:h2go/features/rider/domain/rider_models.dart';
import 'package:h2go/features/rider/presentation/pages/rider_delivery_details_screen.dart';
import 'package:h2go/features/station_owner/domain/owner_models.dart';
import 'package:h2go/features/station_owner/presentation/pages/owner_order_details_screen.dart';
import 'package:h2go/features/station_owner/presentation/pages/owner_reports_screen.dart';

void main() {
  testWidgets('customer profile fields do not overlap in the edit dialog', (
    tester,
  ) async {
    _setPhoneViewport(tester);
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => showDialog<void>(
                context: context,
                builder: (_) => const CustomerProfileEditDialog(
                  user: AppUser(
                    uid: 'customer-1',
                    name: 'Test Customer',
                    email: 'customer@example.com',
                    role: Roles.customer,
                    stationId: 'station-1',
                  ),
                ),
              ),
              child: const Text('Edit profile'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Edit profile'));
    await tester.pumpAndSettle();

    final fields = find.byType(TextFormField);
    expect(fields, findsNWidgets(4));
    final bounds = [
      for (var index = 0; index < 4; index++) tester.getRect(fields.at(index)),
    ];
    for (var index = 0; index < bounds.length - 1; index++) {
      expect(bounds[index].bottom, lessThanOrEqualTo(bounds[index + 1].top));
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('owner reports use completed orders from the selected period', (
    tester,
  ) async {
    _setPhoneViewport(tester);
    final now = DateTime.now();
    final deliveredOrder = backend_order.AppOrder(
      id: 'order-1',
      stationId: 'station-1',
      customerId: 'customer-1',
      customerName: 'Test Customer',
      phone: '09170000000',
      address: 'Main Street',
      items: const [
        backend_order.OrderItem(
          productId: 'product-1',
          name: '5 Gallon Refill',
          price: 100,
          qty: 2,
        ),
      ],
      subtotal: 200,
      deliveryFee: 30,
      total: 230,
      paymentName: 'Cash on delivery',
      paymentKind: 'cash',
      status: OrderStatus.delivered,
      createdAt: now,
    );
    final pendingOrder = backend_order.AppOrder(
      id: 'order-2',
      stationId: 'station-1',
      customerId: 'customer-2',
      customerName: 'Another Customer',
      phone: '09170000001',
      address: 'Main Street',
      items: const [],
      subtotal: 400,
      deliveryFee: 30,
      total: 430,
      paymentName: 'Cash on delivery',
      paymentKind: 'cash',
      status: OrderStatus.pending,
      createdAt: now,
    );
    await tester.pumpWidget(
      MaterialApp(
        home: OwnerReportsScreen(
          orders: [
            OwnerOrder.fromBackend(deliveredOrder),
            OwnerOrder.fromBackend(pendingOrder),
          ],
        ),
      ),
    );

    expect(find.text('₱200'), findsNWidgets(2));
    expect(find.text('5 Gallon Refill'), findsOneWidget);
    expect(find.text('2 sold'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('rider limit counts pending invites against capacity', () {
    expect(
      RiderCapacity.canInvite(
        riderLimit: 2,
        joinedRiders: 1,
        pendingInvites: 1,
      ),
      isFalse,
    );
    expect(
      RiderCapacity.canInvite(
        riderLimit: 0,
        joinedRiders: 20,
        pendingInvites: 5,
      ),
      isTrue,
    );
    expect(RiderCapacity.canJoin(riderLimit: 2, joinedRiders: 1), isTrue);
    expect(RiderCapacity.canJoin(riderLimit: 2, joinedRiders: 2), isFalse);
  });

  testWidgets('station-bound customer only sees their registered station', (
    tester,
  ) async {
    _setPhoneViewport(tester);
    const registeredStation = StationPreview(
      id: 'station-1',
      name: 'Registered Water Station',
      address: 'Main Street',
      rating: '',
      eta: '',
      color: Color(0xFF0875D1),
      isOpen: true,
    );
    await tester.pumpWidget(
      MaterialApp(
        home: CustomerHomeScreen(
          cartCount: 0,
          onOpenCart: () {},
          onAddProduct: (_, _) {},
          stations: const [registeredStation],
          products: const [],
          isStationBound: true,
        ),
      ),
    );

    expect(find.text('Your station'), findsOneWidget);
    expect(find.text('Explore stations'), findsNothing);
    await tester.ensureVisible(find.text('View'));
    await tester.tap(find.text('View'));
    await tester.pumpAndSettle();

    expect(find.text('Your account is linked to this station'), findsOneWidget);
    expect(find.text('Registered Water Station'), findsOneWidget);
    expect(find.text('AquaFresh Refill Hub'), findsNothing);
  });

  testWidgets('app opens directly to login', (tester) async {
    _setPhoneViewport(tester);
    await tester.pumpWidget(const SampleApp());

    expect(find.text('H2Go'), findsOneWidget);
    expect(find.text('Welcome back!'), findsOneWidget);
    expect(find.text('Get started'), findsNothing);
  });

  testWidgets('login validates credentials without choosing a role', (
    tester,
  ) async {
    await _openLogin(tester);

    expect(find.text('Welcome back!'), findsOneWidget);
    await tester.ensureVisible(find.text('Sign in'));
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();

    expect(find.text('Enter your email address'), findsOneWidget);
    expect(find.text('Enter your password'), findsOneWidget);
  });

  testWidgets('create account asks for a role before registration', (
    tester,
  ) async {
    await _openLogin(tester);
    await tester.ensureVisible(find.text('Create account'));
    await tester.tap(find.text('Create account'));
    await tester.pumpAndSettle();

    expect(find.text('Choose your role'), findsOneWidget);
    await tester.ensureVisible(find.text('Customer'));
    await tester.tap(find.text('Customer'));
    await tester.pumpAndSettle();

    expect(find.text('Creating a customer account'), findsOneWidget);
    expect(find.text('Station code'), findsOneWidget);
  });

  testWidgets('station owner must provide a reason to cancel an order', (
    tester,
  ) async {
    _setPhoneViewport(tester);
    OwnerOrder? updatedOrder;
    await tester.pumpWidget(
      MaterialApp(
        home: OwnerOrderDetailsScreen(
          order: const OwnerOrder(
            number: 'H2G-TEST-01',
            customer: 'Test Customer',
            items: '1 × 5 Gallon Refill',
            total: 60,
            status: 'Pending',
            time: '9:30 AM',
            address: 'Main Street',
          ),
          onOrderUpdated: (order) async {
            updatedOrder = order;
            return true;
          },
          onPaymentVerified: (_) async => true,
        ),
      ),
    );

    await tester.ensureVisible(find.text('Cancel order'));
    await tester.tap(find.text('Cancel order'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirm cancellation'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a cancellation reason'), findsOneWidget);
    expect(updatedOrder, isNull);

    await tester.enterText(
      find.byType(TextFormField),
      'Station is temporarily closed',
    );
    await tester.tap(find.text('Confirm cancellation'));
    await tester.pumpAndSettle();
    expect(updatedOrder?.statusValue, OrderStatus.cancelled);
    expect(updatedOrder?.cancelReason, 'Station is temporarily closed');
  });

  testWidgets('rider confirmation records cash collected on delivery', (
    tester,
  ) async {
    _setPhoneViewport(tester);
    bool? collectedCashResult;
    RiderDelivery? completedDelivery;
    await tester.pumpWidget(
      MaterialApp(
        home: RiderDeliveryDetailsScreen(
          delivery: const RiderDelivery(
            number: 'H2G-TEST-02',
            station: 'Test Station',
            customer: 'Test Customer',
            address: 'Main Street',
            items: '1 × 5 Gallon Refill',
            total: 60,
            status: 'On the way',
            eta: '10:15 AM',
          ),
          onDeliveryUpdated: (delivery, {bool? collectedCash}) async {
            completedDelivery = delivery;
            collectedCashResult = collectedCash;
            return true;
          },
        ),
      ),
    );

    await tester.ensureVisible(find.text('Complete delivery'));
    await tester.tap(find.text('Complete delivery'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cash collected'));
    await tester.pumpAndSettle();

    expect(collectedCashResult, isTrue);
    expect(completedDelivery?.paymentStatus, PaymentStatus.paid);
  });

}

Future<void> _openLogin(WidgetTester tester) async {
  _setPhoneViewport(tester);
  await tester.pumpWidget(const SampleApp());
  await tester.pumpAndSettle();
}

void _setPhoneViewport(WidgetTester tester) {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}
