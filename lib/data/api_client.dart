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

class ApiProduct {
  const ApiProduct({required this.id, required this.name, required this.description, required this.category, required this.pricePaise, required this.unitLabel, this.imageUrl});
  final String id;
  final String name;
  final String description;
  final String category;
  final int pricePaise;
  final String unitLabel;
  final String? imageUrl;

  factory ApiProduct.fromJson(Map<String, dynamic> json) => ApiProduct(
        id: json['id'] as String,
        name: json['name'] as String,
        description: json['description'] as String? ?? '',
        category: json['category'] as String,
        pricePaise: (json['pricePaise'] as num).toInt(),
        unitLabel: json['unitLabel'] as String,
        imageUrl: json['imageUrl'] as String?,
      );
}

class EemanApiClient {
  EemanApiClient({http.Client? client, String? baseUrl}) : _client = client ?? http.Client(), baseUrl = baseUrl ?? const String.fromEnvironment('API_BASE_URL', defaultValue: 'https://api.hextorq.tech/eeman-meats/api/v1');
  final http.Client _client;
  final String baseUrl;
  String? _token;

  Map<String, String> get _headers => {'Content-Type': 'application/json', if (_token != null) 'Authorization': 'Bearer $_token'};

  Future<Map<String, dynamic>> _request(String method, String path, {Map<String, dynamic>? body}) async {
    final uri = Uri.parse('$baseUrl$path');
    final response = switch (method) {
      'GET' => await _client.get(uri, headers: _headers),
      'POST' => await _client.post(uri, headers: _headers, body: jsonEncode(body)),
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
    final payload = await _request('GET', '/products');
    return ((payload['data'] as List<dynamic>?) ?? const []).map((item) => ApiProduct.fromJson(item as Map<String, dynamic>)).toList();
  }

  void dispose() => _client.close();
}
