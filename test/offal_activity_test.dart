import 'package:flutter_test/flutter_test.dart';
import 'package:eeman_meats/data/offal_activity.dart';

void main() {
  test('activity uses confirmed current-day orders, deduplicates, and ranks real activity', () {
    final now = DateTime.utc(2026, 12, 16, 2, 30); // 8:00 AM IST
    OffalOrderEvent e(String order, String product, int quantity, DateTime time, {bool confirmed = true}) =>
        OffalOrderEvent(orderId: order, productId: product, quantity: quantity, placedAt: time, confirmed: confirmed);
    final older = e('a', 'head', 2, now.subtract(const Duration(minutes: 30)));
    final activity = OffalActivity.fromConfirmedOrders([
      older,
      older,
      e('b', 'head', 1, now.subtract(const Duration(minutes: 20))),
      e('c', 'kodal', 4, now.subtract(const Duration(minutes: 5))),
      e('d', 'kodal', 100, now, confirmed: false),
      e('e', 'head', 100, now.add(const Duration(seconds: 1))),
      e('f', 'head', 100, now.subtract(const Duration(days: 1))),
      e('g', 'head', 100, DateTime.utc(2026, 12, 15, 23, 59)),
    ], now);
    expect(activity.products['head']!.orderCount, 2);
    expect(activity.products['head']!.unitsSold, 3);
    expect(activity.products['kodal']!.recentUnits, 4);
    expect(activity.mostOrderedProduct, 'head');
    expect(activity.fastestSellingProduct, 'kodal');
  });
  test('no confirmed orders means no popularity claims', () {
    final activity = OffalActivity.fromConfirmedOrders([], DateTime.utc(2026, 12, 16, 2));
    expect(activity.mostOrderedProduct, isNull);
    expect(activity.fastestSellingProduct, isNull);
  });
}
