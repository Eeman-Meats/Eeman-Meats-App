import 'dart:convert';

import 'package:http/http.dart' as http;

class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode});
  final String message;
  final int? statusCode;
  @override
  String toString() => message;
}

class ApiSession {
  const ApiSession({required this.token, required this.id, required this.name, required this.phone});
  final String token;
  final String id;
  final String name;
  final String? phone;
}

class ApiAddress {
  const ApiAddress({required this.id, required this.label, required this.recipient, required this.phone, required this.line1, this.line2, required this.city, required this.postalCode, this.instructions, required this.isDefault, this.icon = 'pin'});
  final String id, label, recipient, phone, line1, city, postalCode;
  final String? line2, instructions;
  final bool isDefault;
  final String icon;
  factory ApiAddress.fromJson(Map<String, dynamic> json) => ApiAddress(id: json['id'] as String, label: json['label'] as String, recipient: json['recipient'] as String, phone: json['phone'] as String, line1: json['line1'] as String, line2: json['line2'] as String?, city: json['city'] as String, postalCode: json['postalCode'] as String, instructions: json['instructions'] as String?, isDefault: json['isDefault'] as bool? ?? false, icon: json['icon'] as String? ?? 'pin');
  String get lines => [line1, if (line2 != null && line2!.isNotEmpty) line2!, '$city · $postalCode'].join('\n');
}

class ApiOrder {
  const ApiOrder({required this.id, required this.totalPaise, required this.deliveryDate, this.status = 'PLACED', this.items = const []});
  final String id;
  final int totalPaise;
  final DateTime deliveryDate;
  final String status;
  final List<String> items;
  factory ApiOrder.fromJson(Map<String, dynamic> json) => ApiOrder(id: json['id'] as String, totalPaise: (json['totalPaise'] as num).toInt(), deliveryDate: DateTime.parse(json['deliveryDate'] as String), status: json['status'] as String? ?? 'PLACED', items: ((json['items'] as List<dynamic>?) ?? const []).map((item) => (item as Map<String, dynamic>)['productName'] as String).toList());
}

class ApiProduct {
  const ApiProduct({required this.id, required this.name, required this.description, required this.category, required this.pricePaise, required this.unitLabel, this.imageUrl, this.customizationOptions = const [], this.customizationRequired = true, this.specialRequestEnabled = true});
  final String id;
  final String name;
  final String description;
  final String category;
  final int pricePaise;
  final String unitLabel;
  final String? imageUrl;
  final List<String> customizationOptions;
  final bool customizationRequired;
  final bool specialRequestEnabled;

  factory ApiProduct.fromJson(Map<String, dynamic> json) => ApiProduct(
        id: json['id'] as String,
        name: json['name'] as String,
        description: json['description'] as String? ?? '',
        category: json['category'] as String,
        pricePaise: (json['pricePaise'] as num).toInt(),
        unitLabel: json['unitLabel'] as String,
        imageUrl: json['imageUrl'] as String?,
        customizationOptions: ((json['customizationOptions'] as List<dynamic>?) ?? const []).map((x) => x.toString()).toList(),
        customizationRequired: json['customizationRequired'] as bool? ?? true,
        specialRequestEnabled: json['specialRequestEnabled'] as bool? ?? true,
      );
}

class ApiOffalActivity {
  const ApiOffalActivity({required this.orderCount, required this.unitsSold, required this.recentUnits});
  final int orderCount;
  final int unitsSold;
  final int recentUnits;
  factory ApiOffalActivity.fromJson(Map<String, dynamic> json) => ApiOffalActivity(orderCount: (json['orderCount'] as num?)?.toInt() ?? 0, unitsSold: (json['unitsSold'] as num?)?.toInt() ?? 0, recentUnits: (json['recentUnits'] as num?)?.toInt() ?? 0);
}

class ApiOffalItem {
  const ApiOffalItem({required this.id, required this.name, required this.pricePaise, required this.unitLabel, required this.status, required this.remaining, required this.activity, this.imageUrl});
  final String id, name, unitLabel, status;
  final int pricePaise;
  final int? remaining;
  final String? imageUrl;
  final ApiOffalActivity activity;
  factory ApiOffalItem.fromJson(Map<String, dynamic> json) => ApiOffalItem(id: json['id'] as String, name: json['name'] as String, pricePaise: (json['pricePaise'] as num).toInt(), unitLabel: json['unitLabel'] as String, status: json['status'] as String, remaining: (json['remaining'] as num?)?.toInt(), imageUrl: json['imageUrl'] as String?, activity: ApiOffalActivity.fromJson(json['activity'] as Map<String, dynamic>? ?? const {}));
}

class ApiOffalOverview {
  const ApiOffalOverview({required this.serverNow, required this.open, required this.opensAt, required this.closesAt, required this.products, this.mostOrderedProductId, this.fastestSellingProductId});
  final DateTime serverNow;
  final bool open;
  final DateTime opensAt;
  final DateTime? closesAt;
  final List<ApiOffalItem> products;
  final String? mostOrderedProductId, fastestSellingProductId;
  factory ApiOffalOverview.fromJson(Map<String, dynamic> json) => ApiOffalOverview(serverNow: DateTime.parse(json['serverNow'] as String), open: json['open'] as bool, opensAt: DateTime.parse(json['opensAt'] as String), closesAt: json['closesAt'] == null ? null : DateTime.parse(json['closesAt'] as String), products: ((json['products'] as List<dynamic>?) ?? const []).map((item) => ApiOffalItem.fromJson(item as Map<String, dynamic>)).toList(), mostOrderedProductId: json['mostOrderedProductId'] as String?, fastestSellingProductId: json['fastestSellingProductId'] as String?);
}

class EemanApiClient {
  static const defaultBaseUrl = String.fromEnvironment('API_BASE_URL', defaultValue: 'https://api.hextorq.tech/eeman-meats/api/v1');
  EemanApiClient({http.Client? client, String? baseUrl}) : _client = client ?? http.Client(), baseUrl = baseUrl ?? defaultBaseUrl;
  final http.Client _client;
  final String baseUrl;
  String? _token;

  Map<String, String> get _headers => {'Content-Type': 'application/json', if (_token != null) 'Authorization': 'Bearer $_token'};

  Future<Map<String, dynamic>> _request(String method, String path, {Map<String, dynamic>? body, Map<String, String>? extraHeaders}) async {
    final uri = Uri.parse('$baseUrl$path');
    final headers = {..._headers, ...?extraHeaders};
    final response = switch (method) {
      'GET' => await _client.get(uri, headers: headers),
      'POST' => await _client.post(uri, headers: headers, body: jsonEncode(body)),
      _ => throw const ApiException('Unsupported API request.'),
    };
    Map<String, dynamic> payload;
    try {
      payload = jsonDecode(response.body) as Map<String, dynamic>;
    } catch (_) {
      throw ApiException('The server returned an invalid response.', statusCode: response.statusCode);
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final error = payload['error'] as Map<String, dynamic>?;
      throw ApiException(error?['message'] as String? ?? 'The request could not be completed.', statusCode: response.statusCode);
    }
    return payload;
  }

  Future<ApiSession> login(String phone, String password) async {
    final payload = await _request('POST', '/auth/login', body: {'phone': phone, 'password': password});
    final data = payload['data'] as Map<String, dynamic>;
    final user = data['user'] as Map<String, dynamic>;
    _token = data['token'] as String;
    return ApiSession(token: _token!, id: user['id'] as String, name: user['name'] as String, phone: user['phone'] as String?);
  }

  Future<ApiSession> register({required String name, required String phone, required String password}) async {
    final payload = await _request('POST', '/auth/register', body: {'name': name, 'phone': phone, 'password': password});
    final data = payload['data'] as Map<String, dynamic>;
    final user = data['user'] as Map<String, dynamic>;
    _token = data['token'] as String;
    return ApiSession(token: _token!, id: user['id'] as String, name: user['name'] as String, phone: user['phone'] as String?);
  }

  Future<List<ApiProduct>> products() async {
    final products = <ApiProduct>[];
    const limit = 100;
    for (var offset = 0; ; offset += limit) {
      final payload = await _request('GET', '/products?limit=$limit&offset=$offset');
      final page = ((payload['data'] as List<dynamic>?) ?? const []).map((item) => ApiProduct.fromJson(item as Map<String, dynamic>)).toList();
      products.addAll(page);
      final pagination = payload['pagination'] as Map<String, dynamic>?;
      final total = (pagination?['total'] as num?)?.toInt();
      if (page.isEmpty || page.length < limit || (total != null && products.length >= total)) break;
      if (offset >= 10000 - limit) throw const ApiException('The product catalogue is too large to load.');
    }
    return products;
  }

  Future<ApiOffalOverview> offalOverview() async {
    final payload = await _request('GET', '/offal/overview');
    return ApiOffalOverview.fromJson(payload['data'] as Map<String, dynamic>);
  }

  Future<List<ApiAddress>> addresses() async {
    final payload = await _request('GET', '/account/addresses');
    return ((payload['data'] as List<dynamic>?) ?? const []).map((item) => ApiAddress.fromJson(item as Map<String, dynamic>)).toList();
  }

  Future<List<ApiProduct>> favorites() async {
    final payload = await _request('GET', '/account/favorites');
    return ((payload['data'] as List<dynamic>?) ?? const []).map((item) => ApiProduct.fromJson(item as Map<String, dynamic>)).toList();
  }
  Future<void> addFavorite(String productId) async => _request('PUT', '/account/favorites/$productId');
  Future<void> removeFavorite(String productId) async => _request('DELETE', '/account/favorites/$productId');

  Future<ApiAddress> createAddress({required String label, required String icon, required String recipient, required String phone, required String line1, required String city, required String postalCode}) async {
    final payload = await _request('POST', '/account/addresses', body: {'label': label, 'icon': icon, 'recipient': recipient, 'phone': phone, 'line1': line1, 'city': city, 'postalCode': postalCode, 'isDefault': true});
    return ApiAddress.fromJson(payload['data'] as Map<String, dynamic>);
  }

  Future<ApiAddress> updateAddress(String id, {required String label, required String icon, required String recipient, required String phone, required String line1, required String city, required String postalCode, bool? isDefault}) async {
    final payload = await _request('PATCH', '/account/addresses/$id', body: {
      'label': label, 'icon': icon, 'recipient': recipient, 'phone': phone, 'line1': line1,
      'city': city, 'postalCode': postalCode, if (isDefault != null) 'isDefault': isDefault,
    });
    return ApiAddress.fromJson(payload['data'] as Map<String, dynamic>);
  }

  Future<void> deleteAddress(String id) async => _request('DELETE', '/account/addresses/$id');

  Future<ApiOrder> createCodOrder({required String addressId, required List<Map<String, dynamic>> items, String? note, required String idempotencyKey}) async {
    final payload = await _request('POST', '/orders', extraHeaders: {'Idempotency-Key': idempotencyKey}, body: {'addressId': addressId, 'items': items, 'paymentMethod': 'CASH_ON_DELIVERY', if (note != null && note.trim().isNotEmpty) 'note': note.trim()});
    return ApiOrder.fromJson(payload['data'] as Map<String, dynamic>);
  }

  Future<List<ApiOrder>> orders() async {
    final payload = await _request('GET', '/orders');
    return ((payload['data'] as List<dynamic>?) ?? const []).map((item) => ApiOrder.fromJson(item as Map<String, dynamic>)).toList();
  }

  void dispose() => _client.close();
}
