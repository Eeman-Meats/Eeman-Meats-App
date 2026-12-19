import 'order_rules.dart';

/// One confirmed order line from a shared order service. It contains no customer data.
class OffalOrderEvent {
  const OffalOrderEvent({
    required this.orderId,
    required this.productId,
    required this.quantity,
    required this.placedAt,
    required this.confirmed,
  });

  final String orderId;
  final String productId;
  final int quantity;
  final DateTime placedAt;
  final bool confirmed;
}

/// Anonymous metrics derived only from confirmed orders in today's sale window.
class OffalProductActivity {
  const OffalProductActivity({required this.orderCount, required this.unitsSold, required this.recentUnits, this.lastOrderedAt});
  final int orderCount;
  final int unitsSold;

  /// Pieces sold in the last 15 minutes, used for the fast-selling signal.
  final int recentUnits;
  final DateTime? lastOrderedAt;
}

class OffalActivity {
  const OffalActivity._(this.products);
  final Map<String, OffalProductActivity> products;

  factory OffalActivity.fromConfirmedOrders(Iterable<OffalOrderEvent> events, DateTime now) {
    final current = now.toUtc();
    final day = OrderRules.indiaTime(current);
    final unique = <String, OffalOrderEvent>{};
    for (final event in events) {
      final instant = event.placedAt.toUtc();
      final time = OrderRules.indiaTime(instant);
      if (!event.confirmed ||
          event.quantity <= 0 ||
          event.orderId.isEmpty ||
          event.productId.isEmpty ||
          instant.isAfter(current) ||
          time.year != day.year ||
          time.month != day.month ||
          time.day != day.day ||
          !OrderRules.offalOpen(instant))
        continue;
      // A repeated delivery of the same order line must not inflate the counts.
      unique['${event.orderId}\u0000${event.productId}'] = event;
    }
    final groups = <String, List<OffalOrderEvent>>{};
    for (final event in unique.values) {
      groups.putIfAbsent(event.productId, () => []).add(event);
    }
    final result = <String, OffalProductActivity>{};
    final recentCutoff = current.subtract(const Duration(minutes: 15));
    for (final entry in groups.entries) {
      final lines = entry.value;
      final recent = lines.where((e) => e.placedAt.toUtc().isAfter(recentCutoff));
      final latest = lines.map((e) => e.placedAt.toUtc()).reduce((a, b) => a.isAfter(b) ? a : b);
      result[entry.key] = OffalProductActivity(
        orderCount: lines.map((e) => e.orderId).toSet().length,
        unitsSold: lines.fold(0, (sum, e) => sum + e.quantity),
        recentUnits: recent.fold(0, (sum, e) => sum + e.quantity),
        lastOrderedAt: latest,
      );
    }
    return OffalActivity._(Map.unmodifiable(result));
  }

  String? get mostOrderedProduct => _top((a) => a.orderCount);
  String? get fastestSellingProduct => _top((a) => a.recentUnits);
  String? _top(int Function(OffalProductActivity) score) {
    String? winner;
    var highest = 0;
    for (final id in (products.keys.toList()..sort())) {
      final value = score(products[id]!);
      if (value > highest) {
        highest = value;
        winner = id;
      }
    }
    return winner;
  }
}
