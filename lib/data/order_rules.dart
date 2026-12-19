import 'models.dart';

/// Business time in India, independent of the device's timezone.
abstract final class OrderRules {
  static DateTime indiaTime(DateTime instant) => instant.toUtc().add(const Duration(hours: 5, minutes: 30));
  static bool isOffal(Product product) => product.categories.contains(Category.offal);
  static bool offalOpen(DateTime instant) {
    final now = indiaTime(instant);
    return now.hour >= 6 && now.hour < 9;
  }
  static String? addError(Iterable<Product> existing, Iterable<Product> incoming, DateTime instant) {
    final all = [...existing, ...incoming];
    if (incoming.any(isOffal) && !offalOpen(instant)) {
      return 'Offal orders are open only from 6:00 AM to 9:00 AM IST.';
    }
    if (all.any(isOffal) && all.any((p) => !isOffal(p))) {
      return 'Offal and other products must be ordered separately. Please clear your cart first.';
    }
    return null;
  }
  static String? checkoutError(Iterable<Product> products, DateTime instant) {
    final items = products.toList();
    if (items.isEmpty) return 'Your cart is empty.';
    if (items.any(isOffal) && items.any((p) => !isOffal(p))) {
      return 'Offal and other products must be ordered separately.';
    }
    if (items.any(isOffal) && !offalOpen(instant)) {
      return 'Offal orders are closed. Order between 6:00 AM and 9:00 AM IST.';
    }
    return null;
  }
  static String deliveryLabel(Iterable<Product> products, DateTime instant) {
    final now = indiaTime(instant);
    final today = DateTime.utc(now.year, now.month, now.day);
    final offal = products.any(isOffal);
    final delivery = offal ? today : today.add(const Duration(days: 1));
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${offal ? 'Today' : 'Tomorrow'}, ${delivery.day} ${months[delivery.month - 1]} ${delivery.year} · 10 AM – 12 PM';
  }
}
