import 'package:flutter/painting.dart';

import '../core/produce.dart';
import '../core/theme.dart';

enum Category {
  chicken('Chicken', Produce.chicken),
  lamb('Lamb', Produce.lamb),
  offal('Offal', Produce.liver),
  mutton('Mutton', Produce.mutton);

  const Category(this.label, this.art);
  final String label;
  final Produce art;
}

enum Tag {
  fresh('Fresh'),
  local('Local'),
  popular('Popular'),
  sale('On sale'),
  selected('Selected cuts');

  const Tag(this.label);
  final String label;
}

enum SortBy {
  popular('Most popular'),
  priceLow('Price: low to high'),
  priceHigh('Price: high to low');

  const SortBy(this.label);
  final String label;
}

class Product {
  const Product({
    required this.id,
    required this.name,
    required this.unit,
    required this.price,
    this.oldPrice,
    required this.art,
    required this.tint,
    required this.categories,
    this.tags = const {},
    this.rating = 4.8,
    this.reviews = '1.2k',
    required this.description,
    this.keywords = const [],
    this.popularity = 50,
    this.customizationOptions = const [],
    this.customizationRequired = true,
    this.specialRequestEnabled = true,
    this.imageUrl,
  });

  final String id;
  final String name;
  final String unit;
  final double price;
  final double? oldPrice;
  final Produce art;
  final Color tint;
  final Set<Category> categories;
  final Set<Tag> tags;
  final double rating;
  final String reviews;
  final String description;
  final List<String> keywords;
  final int popularity;
  final List<String> customizationOptions;
  final bool customizationRequired;
  final bool specialRequestEnabled;
  final String? imageUrl;

  bool matches(String q) {
    final s = q.trim().toLowerCase();
    if (s.isEmpty) return true;
    return name.toLowerCase().contains(s) || keywords.any((k) => k.contains(s));
  }
}

class Address {
  const Address({required this.id, required this.label, required this.lines, required this.icon, required this.tint, required this.color, this.recipient = '', this.phone = '', this.line1 = '', this.city = '', this.postalCode = ''});
  final String id;
  final String label;
  final String lines;
  final String icon; // home | work | heart
  final Color tint;
  final Color color;
  final String recipient, phone, line1, city, postalCode;
}

enum OrderStatus {
  placed('Order placed'), confirmed('Confirmed'), packing('Packing'), readyForDelivery('Ready for delivery'), outForDelivery('Out for delivery'), delivered('Delivered'), cancelled('Cancelled');
  const OrderStatus(this.label);
  final String label;
  static OrderStatus fromApi(String value) => switch (value) { 'PLACED' => placed, 'CONFIRMED' => confirmed, 'PACKING' => packing, 'READY_FOR_DELIVERY' => readyForDelivery, 'OUT_FOR_DELIVERY' => outForDelivery, 'DELIVERED' => delivered, 'CANCELLED' => cancelled, _ => placed };
}

class Order {
  const Order({required this.id, required this.items, required this.total, required this.status, required this.when});
  final String id;
  final List<Product> items;
  final double total;
  final OrderStatus status;
  final String when;
}

class Basket {
  const Basket({required this.name, required this.note, required this.items});
  final String name;
  final String note;
  final Map<String, int> items;
}

String money(double v) => '₹${v.toStringAsFixed(2)}';

const tintCycle = [
  AppColors.tintBerry,
  AppColors.tintLime,
  AppColors.tintOrange,
  AppColors.tintMint,
  AppColors.tintLemon,
  AppColors.tintLeaf,
];
