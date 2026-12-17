import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

class ApiException implements Exception {
  const ApiException(this.statusCode, this.message);

  final int statusCode;
  final String message;

  @override
  String toString() => message;
}

class ApiService {
  static const baseUrl = String.fromEnvironment('API_BASE_URL');

  Future<dynamic> _request(
    String method,
    String path, {
    Map<String, dynamic>? body,
    bool authenticated = true,
  }) async {
    final base = baseUrl.trim().replaceFirst(RegExp(r'/+$'), '');
    final uri = Uri.tryParse('$base$path');
    if (uri == null ||
        !uri.hasAuthority ||
        (uri.scheme != 'http' && uri.scheme != 'https')) {
      throw StateError('Missing or invalid API_BASE_URL configuration');
    }
    final request = http.Request(method, uri);

    request.headers['Content-Type'] = 'application/json';

    if (authenticated) {
      final session = Supabase.instance.client.auth.currentSession;

      if (session == null || session.isExpired) {
        throw Exception('Valid login required');
      }

      request.headers['Authorization'] = 'Bearer ${session.accessToken}';
    }

    if (body != null) {
      request.body = jsonEncode(body);
    }

    Future<http.Response> send() async =>
        http.Response.fromStream(await request.send());
    final response = await send().timeout(const Duration(seconds: 90));

    if (response.statusCode < 200 || response.statusCode >= 300) {
      String message = 'API request failed: ${response.statusCode}';
      try {
        final data = jsonDecode(response.body);
        if (data is Map && data['detail'] is String) {
          message = data['detail'] as String;
        }
      } catch (_) {
        // Render may return an HTML error response instead of JSON.
      }
      throw ApiException(response.statusCode, message);
    }

    return response.body.isEmpty ? null : jsonDecode(response.body);
  }

  Future<dynamic> getMenu() {
    return _request('GET', '/menu', authenticated: false);
  }

  Future<dynamic> getCart() {
    return _request('GET', '/cart');
  }

  Future<dynamic> updateCart(String drinkId, int quantity) {
    return _request(
      'PUT',
      '/cart/${Uri.encodeComponent(drinkId)}',
      body: {'quantity': quantity},
    );
  }

  Future<dynamic> getOrders() {
    return _request('GET', '/orders');
  }

  Future<dynamic> placeOrder(String requestId) {
    return _request('POST', '/orders', body: {'request_id': requestId});
  }
}
