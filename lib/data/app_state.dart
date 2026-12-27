import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/theme.dart';
import '../core/produce.dart';
import 'api_client.dart';
import 'catalog.dart';
import 'models.dart';
import 'order_rules.dart';

class SearchFilters {
  SearchFilters({Set<Category>? categories, this.price = const RangeValues(0, 1000), Set<Tag>? tags, this.sort = SortBy.popular})
    : categories = categories ?? {},
      tags = tags ?? {};

  Set<Category> categories;
  RangeValues price;
  Set<Tag> tags;
  SortBy sort;

  static const maxPrice = 1000.0;

  SearchFilters copy() => SearchFilters(categories: {...categories}, price: price, tags: {...tags}, sort: sort);

  void clear() {
    categories = {};
    price = const RangeValues(0, maxPrice);
    tags = {};
    sort = SortBy.popular;
  }

  int get activeCount => (categories.isNotEmpty ? 1 : 0) + (price.start > 0 || price.end < maxPrice ? 1 : 0) + (tags.isNotEmpty ? 1 : 0);

  List<Product> apply(Iterable<Product> items) {
    final list = items.where((p) {
      if (categories.isNotEmpty && p.categories.intersection(categories).isEmpty) return false;
      if (p.price < price.start || p.price > price.end) return false;
      if (tags.isNotEmpty && !tags.every(p.tags.contains)) return false;
      return true;
    }).toList();
    sortList(list, sort);
    return list;
  }
}

void sortList(List<Product> list, SortBy sort) {
  switch (sort) {
    case SortBy.popular:
      list.sort((a, b) => b.popularity.compareTo(a.popularity));
    case SortBy.priceLow:
      list.sort((a, b) => a.price.compareTo(b.price));
    case SortBy.priceHigh:
      list.sort((a, b) => b.price.compareTo(a.price));
  }
}

/// All app state in one notifier — cart, favorites, profile, preferences.
class AppState extends ChangeNotifier {
  AppState({DateTime Function()? clock, EemanApiClient? apiClient}) : _clock = clock ?? DateTime.now, api = apiClient ?? EemanApiClient() {
    // Catalogue is public and must be available before sign-in so the shop
    // never falls back to the small presentation/demo list.
    _loadApiProducts();
  }
  final DateTime Function() _clock;
  final EemanApiClient api;
  final Map<String, String> _apiProductIds = {};
  final Map<String, String> _productNotes = {};
  ApiOffalOverview? _offalOverview;
  bool authenticated = false;
  String? authError;
  DateTime get now => _clock();
  // Offal stock must come from an authoritative shared inventory service.
  // Until connected, never show a fabricated quantity or accept an order.
  static const offalStockUnavailable = 'Offal stock is currently unavailable. Please check back later.';
  String offalStatus(Product product) {
    if (_offalOverview == null) return 'UNAVAILABLE';
    if (!_offalOverview!.open) return 'CLOSED';
    return liveOffalFor(product)?.status ?? 'UNAVAILABLE';
  }
  String? get checkoutError {
    final products = cartItems.map((e) => e.key).toList();
    return OrderRules.checkoutError(products, now) ?? (products.any(OrderRules.isOffal) ? _offalCartError() : null);
  }

  String get deliveryLabel => OrderRules.deliveryLabel(cartItems.map((e) => e.key), now);
  String productNote(Product product) => _productNotes[product.id] ?? '';
  String? customization(Product product) => _customizationOptions[product.id];
  bool setCustomization(Product product, String? option) {
    if (product.customizationOptions.isEmpty) return true;
    if (option == null || !product.customizationOptions.contains(option)) return false;
    _customizationOptions[product.id] = option;
    notifyListeners();
    return true;
  }
  void setProductNote(Product product, String note) {
    final value = note.trim();
    if (value.isEmpty) {
      _productNotes.remove(product.id);
    } else {
      _productNotes[product.id] = value.length > 500 ? value.substring(0, 500) : value;
    }
    notifyListeners();
  }
  String? addError(Iterable<Product> products) {
    final incoming = products.toList();
    final rulesError = OrderRules.addError(cartItems.map((e) => e.key), incoming, now);
    if (rulesError != null) return rulesError;
    if (incoming.any(OrderRules.isOffal)) {
      if (_offalOverview == null) return offalStockUnavailable;
      if (!_offalOverview!.open) return 'Offal orders are closed. They open again at 6:00 AM India time.';
      for (final product in incoming.where(OrderRules.isOffal)) {
        final item = liveOffalFor(product);
        if (item == null || item.status != 'AVAILABLE') return '${product.name} is not available right now.';
        if ((item.remaining ?? 0) < qty(product) + 1) return '${product.name} has only ${item.remaining} piece(s) remaining.';
      }
    }
    return null;
  }

  // ---- profile ----
  String name = '';
  String email = '';
  String phone = '';
  Set<String> diet = {'Chicken', 'Mutton'};
  String get initials => name.trim().split(RegExp(r'\s+')).take(2).map((w) => w.isEmpty ? '' : w[0].toUpperCase()).join();
  String get firstName => name.trim().split(' ').first;

  Future<bool> signIn(String phoneNumber, String password) async {
    authError = null;
    try {
      final session = await api.login(phoneNumber.trim(), password);
      authenticated = true;
      name = session.name;
      phone = session.phone ?? phoneNumber.trim();
      await _loadApiAddresses();
      await _loadApiProducts();
      await _loadApiFavorites();
      await refreshOffalOverview();
      await _loadApiOrders();
      notifyListeners();
      return true;
    } on ApiException catch (error) {
      authError = error.message;
      notifyListeners();
      return false;
    }
  }

  Future<void> _loadApiAddresses() async {
    addresses.clear();
    defaultAddress = '';
    try {
      final remote = await api.addresses();
      addresses
        ..addAll(remote.map((a) => Address(id: a.id, label: a.label, lines: a.lines, icon: a.icon, tint: AppColors.tintLeaf, color: AppColors.leafDark, recipient: a.recipient, phone: a.phone, line1: a.line1, city: a.city, postalCode: a.postalCode)));
      if (remote.isNotEmpty) defaultAddress = remote.firstWhere((a) => a.isDefault, orElse: () => remote.first).id;
      notifyListeners();
    } on ApiException {
      // Keep the local presentation if the account endpoint is temporarily unavailable.
    }
  }

  Future<void> _loadApiFavorites() async {
    try {
      final remote = await api.favorites();
      favorites
        ..clear()
        ..addAll(remote.map((p) => p.id));
      notifyListeners();
    } on ApiException {
      favorites.clear();
    }
  }

  Future<void> _loadApiProducts() async {
    try {
      final remote = await api.products();
      _apiProductIds
        ..clear()
        ..addEntries(remote.map((product) => MapEntry(product.name.trim().toLowerCase(), product.id)));
      Catalog.installRemote(remote.map(_fromApiProduct).toList());
      notifyListeners();
    } on ApiException {
      // Keep the last successfully loaded API catalogue, if any.
    }
  }

  Product _fromApiProduct(ApiProduct p) {
    final category = switch (p.category) { 'CHICKEN' => Category.chicken, 'LAMB' => Category.lamb, 'OFFAL' => Category.offal, _ => Category.mutton };
    final art = switch (category) { Category.chicken => Produce.chicken, Category.lamb => Produce.lamb, Category.offal => Produce.offal, Category.mutton => Produce.mutton };
    final tint = switch (category) { Category.chicken => AppColors.tintLemon, Category.lamb => AppColors.tintOrange, Category.offal => AppColors.tintMint, Category.mutton => AppColors.tintLime };
    return Product(id: p.id, name: p.name, unit: p.unitLabel, price: p.pricePaise / 100, art: art, tint: tint, categories: {category}, description: p.description, keywords: p.name.toLowerCase().split(' '), customizationOptions: p.customizationOptions, customizationRequired: p.customizationRequired, specialRequestEnabled: p.specialRequestEnabled, imageUrl: p.imageUrl == null ? null : '${EemanApiClient.defaultBaseUrl.replaceAll('/api/v1', '')}${p.imageUrl}');
  }

  List<String> _fallbackCustomizationOptions(String name) {
    final value = name.toLowerCase();
    if (value.contains('head') && !value.contains('chest')) return const ['Roasted', 'Not Roasted'];
    if (value.contains('liver') || value.contains('boti') || value.contains('gizzard') || value.contains('neck')) return const ['Cut', 'Uncut'];
    if (value.contains('shoulder') || value.contains('thigh') || value.contains('boneless') || value.contains('whole chicken') || value.contains('chest piece') || value.contains('back piece') || value.contains('normal mutton')) return const ['Small', 'Medium', 'Large', 'Extra Large'];
    return const [];
  }

  Future<void> refreshOrders() => _loadApiOrders();
  Future<void> _loadApiOrders() async {
    try {
      final remote = await api.orders();
      final mapped = <Order>[];
      for (final remoteOrder in remote) {
        final items = <Product>[];
        for (final name in remoteOrder.items) { final matches = Catalog.current.where((product) => product.name.toLowerCase() == name.toLowerCase()); if (matches.isNotEmpty) items.add(matches.first); }
        mapped.add(Order(id: remoteOrder.id, items: items, total: remoteOrder.totalPaise / 100, status: OrderStatus.fromApi(remoteOrder.status), when: 'Delivery · ${remoteOrder.deliveryDate.toUtc().toString().split(' ').first}'));
      }
      orders
        ..clear()
        ..addAll(mapped);
      notifyListeners();
    } on ApiException {
      // Keep local orders if the account endpoint is temporarily unavailable.
    }
  }

  Future<void> refreshOffalOverview() async {
    try {
      final overview = await api.offalOverview();
      applyOffalOverview(overview);
    } on ApiException {
      // Keep the last authoritative result; a failed refresh must not invent stock.
    }
  }

  void applyOffalOverview(ApiOffalOverview overview) {
    _offalOverview = overview;
    _apiProductIds.addEntries(overview.products.map((product) => MapEntry(product.name.trim().toLowerCase(), product.id)));
    notifyListeners();
  }

  ApiOffalItem? liveOffalFor(Product product) {
    for (final item in _offalOverview?.products ?? const <ApiOffalItem>[]) {
      if (item.id == product.id) return item;
    }
    return null;
  }

  String? _offalCartError() {
    if (_offalOverview == null) return offalStockUnavailable;
    if (!_offalOverview!.open) return 'Offal orders are closed. They open again at 6:00 AM India time.';
    for (final entry in cartItems.where((entry) => OrderRules.isOffal(entry.key))) {
      final item = liveOffalFor(entry.key);
      if (item == null || item.status == 'UNAVAILABLE') return offalStockUnavailable;
      if (item.status == 'SOLD_OUT' || item.remaining == null || item.remaining! < entry.value) return '${entry.key.name} has sold out or has only ${item.remaining ?? 0} piece(s) left.';
    }
    return null;
  }

  Future<bool> submitCodOrder({String? note}) async {
    authError = null;
    try {
      if (cartItems.any((item) => OrderRules.isOffal(item.key))) {
        await refreshOffalOverview();
      }
      final validationError = checkoutError;
      if (validationError != null) {
        authError = validationError;
        notifyListeners();
        return false;
      }
      if (!RegExp(r'^[0-9a-f-]{36}$', caseSensitive: false).hasMatch(currentAddress.id)) {
        authError = 'Add a delivery address before placing the order.';
        notifyListeners();
        return false;
      }
      final items = [for (final item in cartItems) {
        'productId': _apiProductIds[item.key.name.trim().toLowerCase()] ?? item.key.id,
        'quantity': item.value,
        if (productNote(item.key).isNotEmpty) 'note': productNote(item.key),
        if (customization(item.key) != null) 'customizationOption': customization(item.key),
      }];
      final result = await api.createCodOrder(addressId: currentAddress.id, items: items, note: note, idempotencyKey: 'mobile-${DateTime.now().microsecondsSinceEpoch}-${Random().nextInt(1 << 20)}');
      final order = Order(id: result.id, items: cartItems.map((e) => e.key).toList(), total: result.totalPaise / 100, status: OrderStatus.fromApi(result.status), when: deliveryLabel);
      lastOrder = order;
      orders.insert(0, order);
      lastPayment = 'Cash';
      _cart.clear();
      _productNotes.clear();
      _customizationOptions.clear();
      promoCode = null;
      notifyListeners();
      return true;
    } on ApiException catch (error) {
      authError = error.message;
      notifyListeners();
      return false;
    }
  }

  Future<bool> register({required String fullName, required String phoneNumber, required String password}) async {
    authError = null;
    try {
      final session = await api.register(name: fullName.trim(), phone: phoneNumber.trim(), password: password);
      authenticated = true;
      name = session.name;
      phone = session.phone ?? phoneNumber.trim();
      notifyListeners();
      return true;
    } on ApiException catch (error) {
      authError = error.message;
      notifyListeners();
      return false;
    }
  }

  void updateProfile({required String name, required String email, required String phone, required Set<String> diet}) {
    this.name = name;
    this.email = email;
    this.phone = phone;
    this.diet = diet;
    notifyListeners();
  }

  // ---- cart ----
  final Map<String, int> _cart = {};
  final Map<String, String> _customizationOptions = {};
  int _cartBump = 0;
  int get cartBump => _cartBump; // changes every time something is added (drives the badge bounce)

  List<MapEntry<Product, int>> get cartItems => _cart.entries.map((e) => MapEntry(Catalog.byId(e.key), e.value)).toList();
  int qty(Product p) => _cart[p.id] ?? 0;
  int get cartLines => _cart.length;
  int get cartUnits => _cart.values.fold(0, (a, b) => a + b);

  bool add(Product p, [int n = 1]) {
    if (n <= 0 || addError([p]) != null) return false;
    _cart[p.id] = qty(p) + n;
    _cartBump++;
    notifyListeners();
    return true;
  }

  bool setQty(Product p, int q) {
    if (q > qty(p) && addError([p]) != null) return false;
    if (q > 0 && OrderRules.isOffal(p)) {
      final live = liveOffalFor(p);
      if (live == null || live.status != 'AVAILABLE' || (live.remaining ?? 0) < q) return false;
    }
    if (q <= 0) {
      _cart.remove(p.id);
    } else {
      if (q > qty(p)) _cartBump++;
      _cart[p.id] = q;
    }
    notifyListeners();
    return true;
  }

  void remove(Product p) {
    setQty(p, 0);
  }

  void clearCart() {
    _cart.clear();
    notifyListeners();
  }

  bool addAll(Map<String, int> items) {
    if (items.values.any((n) => n <= 0) || addError(items.keys.map(Catalog.byId)) != null) return false;
    items.forEach((id, n) => _cart[id] = (_cart[id] ?? 0) + n);
    _cartBump++;
    notifyListeners();
    return true;
  }

  static const freeDeliveryAt = 1500.0;
  static const deliveryFee = 40.0;
  String? promoCode;
  static const promoValue = 0.0;

  double get subtotal => cartItems.fold(0, (s, e) => s + e.key.price * e.value);
  double get delivery => subtotal == 0 || subtotal >= freeDeliveryAt ? 0 : deliveryFee;
  double get discount => promoCode != null && subtotal > 0 ? promoValue : 0;
  double get total => (subtotal + delivery - discount).clamp(0, double.infinity);
  double get freeDeliveryProgress => (subtotal / freeDeliveryAt).clamp(0, 1);

  void removePromo() {
    promoCode = null;
    notifyListeners();
  }

  // ---- orders ----
  Order? lastOrder;
  final List<Order> orders = [];
  int _orderSeq = 2482;

  Order placeOrder({required String payment}) {
    final instant = now;
    final products = cartItems.map((e) => e.key).toList();
    final error = OrderRules.checkoutError(products, instant) ?? (products.any(OrderRules.isOffal) ? offalStockUnavailable : null);
    if (error != null) throw StateError(error);
    final delivery = OrderRules.deliveryLabel(products, instant);
    final order = Order(
      id: '#EM-${_orderSeq++}',
      items: cartItems.map((e) => e.key).toList(),
      total: total,
      status: OrderStatus.packing,
      when: delivery,
    );
    lastOrder = order;
    orders.insert(0, order);
    lastPayment = payment;
    _cart.clear();
    promoCode = null;
    notifyListeners();
    return order;
  }

  String lastPayment = 'Card';

  // ---- favorites ----
  final Set<String> favorites = {};
  bool isFav(Product p) => favorites.contains(p.id);
  Future<void> toggleFav(Product p) async {
    final wasFavorite = favorites.contains(p.id);
    wasFavorite ? favorites.remove(p.id) : favorites.add(p.id);
    notifyListeners();
    try {
      if (wasFavorite) await api.removeFavorite(p.id); else await api.addFavorite(p.id);
    } on ApiException {
      wasFavorite ? favorites.add(p.id) : favorites.remove(p.id);
      notifyListeners();
    }
  }

  // ---- search ----
  final List<String> recentSearches = ['Chicken', 'Mutton', 'Lamb', 'Offal'];
  SearchFilters filters = SearchFilters();
  final Set<String> notifyMe = {};

  void addRecent(String q) {
    final t = q.trim();
    if (t.isEmpty) return;
    recentSearches.removeWhere((r) => r.toLowerCase() == t.toLowerCase());
    recentSearches.insert(0, t);
    if (recentSearches.length > 8) recentSearches.removeLast();
    notifyListeners();
  }

  void clearRecents() {
    recentSearches.clear();
    notifyListeners();
  }

  void setFilters(SearchFilters f) {
    filters = f;
    notifyListeners();
  }

  void toggleNotify(String q) {
    final k = q.toLowerCase();
    notifyMe.contains(k) ? notifyMe.remove(k) : notifyMe.add(k);
    notifyListeners();
  }

  // ---- addresses ----
  final List<Address> addresses = [
    const Address(
      id: 'home',
      label: 'Home',
      lines: '24 Olive St., Apt 3 · 2nd floor\nGate code 4521',
      icon: 'home',
      tint: AppColors.tintLeaf,
      color: AppColors.leafDark,
    ),
    const Address(
      id: 'work',
      label: 'Work',
      lines: '88 Market Ave., Floor 5\nLeave at reception',
      icon: 'work',
      tint: AppColors.tintOrange,
      color: AppColors.tangerine,
    ),
    const Address(
      id: 'parents',
      label: 'Mom & Dad',
      lines: '12 Cedar Lane\nRing the bell twice',
      icon: 'heart',
      tint: AppColors.tintBerry,
      color: AppColors.berry,
    ),
  ];
  String defaultAddress = 'home';
  Address get currentAddress => addresses.firstWhere((a) => a.id == defaultAddress, orElse: () => const Address(id: '', label: 'Add address', lines: 'No saved delivery address', icon: 'pin', tint: AppColors.tintLeaf, color: AppColors.leafDark));

  void setDefaultAddress(String id) {
    defaultAddress = id;
    notifyListeners();
  }

  Future<bool> addAddress(String label, String lines, {String city = 'Chennai', String postalCode = '600001', String icon = 'pin'}) async {
    if (!authenticated) return false;
    try {
      final created = await api.createAddress(label: label, icon: icon, recipient: name, phone: phone, line1: lines, city: city, postalCode: postalCode);
      addresses
        ..removeWhere((address) => address.id == defaultAddress && !RegExp(r'^[0-9a-f-]{36}$', caseSensitive: false).hasMatch(address.id))
        ..add(Address(id: created.id, label: created.label, lines: created.lines, icon: created.icon, tint: AppColors.tintLemon, color: AppColors.gold, recipient: created.recipient, phone: created.phone, line1: created.line1, city: created.city, postalCode: created.postalCode));
      defaultAddress = created.id;
      notifyListeners();
      return true;
    } on ApiException catch (error) {
      authError = error.message;
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateAddress(Address address, {required String label, required String line1, required String city, required String postalCode, String? icon}) async {
    if (!authenticated) return false;
    try {
      final updated = await api.updateAddress(address.id, label: label, icon: icon ?? address.icon, recipient: address.recipient.isEmpty ? name : address.recipient, phone: address.phone.isEmpty ? phone : address.phone, line1: line1, city: city, postalCode: postalCode);
      final index = addresses.indexWhere((item) => item.id == address.id);
      if (index >= 0) addresses[index] = Address(id: updated.id, label: updated.label, lines: updated.lines, icon: updated.icon, tint: address.tint, color: address.color, recipient: updated.recipient, phone: updated.phone, line1: updated.line1, city: updated.city, postalCode: updated.postalCode);
      notifyListeners();
      return true;
    } on ApiException catch (error) {
      authError = error.message;
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteAddress(String id) async {
    if (!authenticated) return false;
    try {
      await api.deleteAddress(id);
      addresses.removeWhere((item) => item.id == id);
      if (defaultAddress == id) defaultAddress = addresses.isEmpty ? '' : addresses.first.id;
      notifyListeners();
      return true;
    } on ApiException catch (error) {
      authError = error.message;
      notifyListeners();
      return false;
    }
  }

  // ---- wallet & payment ----
  double wallet = 24.50;
  bool cashOnDelivery = true;
  void topUp(double v) {
    wallet += v;
    notifyListeners();
  }

  void setCash(bool v) {
    cashOnDelivery = v;
    notifyListeners();
  }

  // ---- notification preferences ----
  final Map<String, bool> notif = {
    'quiet': true,
    'orders': true,
    'courier': true,
    'offers': true,
    'season': true,
    'flash': false,
    'recipes': false,
    'newsletter': false,
    'push': true,
  };
  void setNotif(String k, bool v) {
    notif[k] = v;
    notifyListeners();
  }

  // ---- app settings ----
  String language = 'English';
  String currency = 'INR (₹)';
  String units = 'Metric (kg)';
  bool reduceMotion = false;
  bool location = true;
  bool haptics = true;

  void setSetting(String key, Object v) {
    switch (key) {
      case 'language':
        language = v as String;
      case 'currency':
        currency = v as String;
      case 'units':
        units = v as String;
      case 'reduceMotion':
        reduceMotion = v as bool;
      case 'location':
        location = v as bool;
      case 'haptics':
        haptics = v as bool;
    }
    notifyListeners();
  }

  void tick() {
    if (haptics) HapticFeedback.selectionClick();
  }
}

/// Provides [AppState] to the widget tree without any package dependency.
class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child}) : super(notifier: state);

  /// Read and subscribe to changes.
  static AppState of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;

  /// Read without subscribing (use in callbacks).
  static AppState read(BuildContext context) => context.getInheritedWidgetOfExactType<AppScope>()!.notifier!;

  static AppState? maybeRead(BuildContext context) => context.getInheritedWidgetOfExactType<AppScope>()?.notifier;
}
