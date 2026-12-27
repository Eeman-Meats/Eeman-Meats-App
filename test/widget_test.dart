import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:eeman_meats/core/svg_path.dart';
import 'package:eeman_meats/core/motion.dart';
import 'package:eeman_meats/data/app_state.dart';
import 'package:eeman_meats/data/api_client.dart';
import 'package:eeman_meats/data/catalog.dart';
import 'package:eeman_meats/data/models.dart';
import 'package:eeman_meats/data/order_rules.dart';
import 'package:eeman_meats/main.dart';
import 'package:eeman_meats/screens/shop/offal_carousel.dart';
import 'package:eeman_meats/screens/profile/my_orders_screen.dart';

void main() {
  setUp(() => Catalog.installRemote(Catalog.all));
  test('empty API catalogue does not show demo products', () {
    Catalog.installRemote(const []);
    expect(Catalog.current, isEmpty);
    expect(Catalog.freshPicksCurrent, isEmpty);
  });
  test('order statuses retain backend meaning', () {
    expect(OrderStatus.fromApi('CONFIRMED').label, 'Confirmed');
    expect(OrderStatus.fromApi('OUT_FOR_DELIVERY').label, 'Out for delivery');
    expect(OrderStatus.fromApi('CANCELLED'), OrderStatus.cancelled);
  });
  group('Cart maths', () {
    test('starts empty and calculates totals', () {
      final s = AppState()
        ..add(Catalog.wholeChicken, 2)
        ..add(Catalog.muttonCuts);
      expect(s.cartLines, 2);
      expect(s.subtotal, 1148);
      expect(s.delivery, AppState.deliveryFee);
      expect(s.total, 1148 + AppState.deliveryFee);
    });
    test('free delivery unlocks at the threshold', () {
      final s = AppState()
        ..add(Catalog.wholeChicken, 2)
        ..add(Catalog.muttonCuts)
        ..add(Catalog.chickenCurryCut, 2);
      expect(s.delivery, 0);
      expect(s.freeDeliveryProgress, 1);
    });
    test('setting quantity to zero removes the line', () {
      final s = AppState()
        ..add(Catalog.muttonCuts)
        ..setQty(Catalog.muttonCuts, 0);
      expect(s.cartLines, 0);
    });
    test('placing an order empties the cart', () {
      final s = AppState()..add(Catalog.chickenCurryCut);
      final order = s.placeOrder(payment: 'Card');
      expect(order.items, isNotEmpty);
      expect(s.cartLines, 0);
      expect(s.lastOrder, same(order));
    });
  });

  test('meat catalog covers each category and has no pork or beef', () {
    for (final category in Category.values) {
      expect(Catalog.inCategory(category), isNotEmpty);
    }
    for (final product in Catalog.all) {
      expect(product.name.toLowerCase(), isNot(contains('pork')));
      expect(product.name.toLowerCase(), isNot(contains('beef')));
      expect(product.description, isNotEmpty);
    }
  });

  group('Delivery ordering rules (India time)', () {
    final before = DateTime.utc(2026, 12, 15, 0, 29, 59);
    final opening = DateTime.utc(2026, 12, 15, 0, 30);
    final lastSecond = DateTime.utc(2026, 12, 15, 3, 29, 59);
    final closing = DateTime.utc(2026, 12, 15, 3, 30);

    test('offal opens at 6 AM and closes at 9 AM IST', () {
      expect(OrderRules.offalOpen(before), isFalse);
      expect(OrderRules.offalOpen(opening), isTrue);
      expect(OrderRules.offalOpen(lastSecond), isTrue);
      expect(OrderRules.offalOpen(closing), isFalse);
    });
    test('regular products deliver next day and offal delivers today', () {
      expect(OrderRules.deliveryLabel([Catalog.chickenCurryCut], opening), contains('Tomorrow, 16 Dec 2026'));
      expect(OrderRules.deliveryLabel([Catalog.lambOffal], opening), contains('Today, 15 Dec 2026'));
      expect(OrderRules.deliveryLabel([Catalog.lambOffal], opening), contains('10 AM'));
    });
    test('rolls over the year using the India calendar date', () {
      final instant = DateTime.utc(2026, 12, 31, 18, 30);
      expect(OrderRules.deliveryLabel([Catalog.chickenCurryCut], instant), contains('Tomorrow, 2 Jan 2027'));
    });
    test('cart rules reject mixed groups in either order', () {
      expect(OrderRules.addError([Catalog.chickenCurryCut], [Catalog.lambOffal], opening), isNotNull);
      expect(OrderRules.addError([Catalog.lambOffal], [Catalog.chickenCurryCut], opening), isNotNull);
      expect(OrderRules.addError([], [Catalog.lambOffal, Catalog.chickenCurryCut], opening), isNotNull);
      final batch = AppState(clock: () => opening);
      expect(batch.addAll({Catalog.lambOffal.id: 1, Catalog.chickenCurryCut.id: 1}), isFalse);
      expect(batch.cartLines, 0);
    });
    test('offal checkout is rejected when the window closes', () {
      expect(OrderRules.checkoutError([Catalog.lambOffal], lastSecond), isNull);
      expect(OrderRules.checkoutError([Catalog.lambOffal], closing), isNotNull);
    });
    test('offal stock is unavailable until shared inventory is connected', () {
      final s = AppState(clock: () => opening);
      expect(s.add(Catalog.lambOffal), isFalse);
      expect(s.addError([Catalog.lambOffal]), AppState.offalStockUnavailable);
      expect(s.cartLines, 0);
    });
  });

  group('Search filters', () {
    test('default filters show the available products', () {
      final results = SearchFilters().apply(Catalog.all);
      for (final p in results) {
        expect(p.price, lessThanOrEqualTo(SearchFilters.maxPrice));
        expect(p.tags.containsAll({...SearchFilters().tags}), isTrue);
      }
    });

    test('cleared filters return everything', () {
      final f = SearchFilters()..clear();
      expect(f.apply(Catalog.all).length, Catalog.all.length);
    });
  });

  testWidgets('offal carousel changes at 6 AM and 9 AM IST', (tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    var now = DateTime.utc(2026, 12, 15, 0, 29, 59);
    final app = AppState(clock: () => now);
    await tester.pumpWidget(
      MaterialApp(
        home: AppScope(
          state: app,
          child: const Scaffold(
            body: Align(alignment: Alignment.topCenter, child: OffalCarousel()),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('OFFAL ORDERS'), findsOneWidget);
    expect(find.textContaining('Opens today'), findsOneWidget);
    now = DateTime.utc(2026, 12, 15, 0, 30);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Today’s fresh offals'), findsOneWidget);
    expect(find.textContaining('Limited daily stock'), findsOneWidget);
    now = DateTime.utc(2026, 12, 15, 3, 30);
    await tester.pump(const Duration(seconds: 1));
    expect(find.textContaining('Opens tomorrow'), findsOneWidget);
    await tester.tap(find.text('How it works'));
    await tester.pump(const Duration(seconds: 1));
    expect(find.textContaining('Offal orders open every day'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  test('offal status reflects the latest authoritative stock', () {
    final app = AppState(clock: () => DateTime.utc(2026, 12, 15, 1));
    final product = Catalog.inCategory(Category.offal).first;
    final instant = DateTime.utc(2026, 12, 15, 1);
    ApiOffalOverview overview(String status, int? remaining) => ApiOffalOverview(
      serverNow: instant, open: true, opensAt: instant, closesAt: instant.add(const Duration(hours: 1)),
      products: [ApiOffalItem(id: product.id, name: product.name, pricePaise: 10000, unitLabel: 'piece', status: status, remaining: remaining,
        activity: const ApiOffalActivity(orderCount: 0, unitsSold: 0, recentUnits: 0))],
    );
    expect(app.offalStatus(product), 'UNAVAILABLE');
    app.applyOffalOverview(overview('AVAILABLE', 3));
    expect(app.offalStatus(product), 'AVAILABLE');
    app.applyOffalOverview(overview('SOLD_OUT', 0));
    expect(app.offalStatus(product), 'SOLD_OUT');
  });

  testWidgets('animated totals use Indian rupees', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: AnimatedMoney(125, style: TextStyle())));
    await tester.pump();
    expect(find.text('\u20b9125.00'), findsOneWidget);
  });

  test('svg paths parse', () {
    final p = parseSvgPath('M12 5v14M5 12h14');
    expect(p.getBounds().width, closeTo(14, 0.01));
    final arc = parseSvgPath('M20 10c0 6-8 12-8 12s-8-6-8-12a8 8 0 0 1 16 0Z');
    expect(arc.getBounds().height, greaterThan(10));
  });

  testWidgets('onboarding pages: Next → Next → Get started → Sign up', (tester) async {
    tester.view.physicalSize = const Size(1080, 2340); // 360 × 780 phone
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(EemanMeatsApp(state: AppState()));
    // Looping animations never settle, so pump fixed time instead of pumpAndSettle.
    await tester.pump(const Duration(seconds: 2));
    expect(find.textContaining('Fresh meat'), findsWidgets);

    await tester.tap(find.text('Next'));
    await tester.pump(const Duration(seconds: 1));
    expect(find.textContaining('Straight from'), findsOneWidget);

    await tester.tap(find.text('Next'));
    await tester.pump(const Duration(seconds: 1));
    expect(find.textContaining('Track every'), findsOneWidget);

    await tester.tap(find.text('Get started'));
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('Create account', skipOffstage: false), findsWidgets); // title + button
  });

  testWidgets('My orders fits a narrow phone with large text', (tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    tester.platformDispatcher.textScaleFactorTestValue = 1.25;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await tester.pumpWidget(AppScope(state: AppState(), child: const MaterialApp(home: MyOrdersScreen())));
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.textContaining('Past ·'));
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isNull); // no RenderFlex overflow
    expect(find.text('No past orders yet.'), findsOneWidget);
  });
}
