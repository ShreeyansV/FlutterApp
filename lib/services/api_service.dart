import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

class ApiService {
  static const baseUrl = String.fromEnvironment('API_BASE_URL');

  Future<dynamic> _request(
    String method,
    String path, {
    Map<String, dynamic>? body,
    bool authenticated = true,
  }) async {
    final request = http.Request(method, Uri.parse('$baseUrl$path'));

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

    final response = await http.Response.fromStream(await request.send());

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('API request failed: ${response.statusCode}');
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
