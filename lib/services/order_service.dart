import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api.dart';

class OrderService {
  String get baseUrl => Api.baseUrl.replaceFirst(RegExp(r'/$'), '');

  Map<String, String> headers(String token) {
    return {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      'Authorization': 'Bearer $token',
    };
  }

  Map<String, dynamic> readResponse(http.Response response) {
    dynamic result;

    try {
      result = jsonDecode(response.body);
    } catch (_) {
      result = null;
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (result is Map) {
        return Map<String, dynamic>.from(result);
      }

      return {'data': result};
    }

    final message = result is Map
        ? (result['message'] ?? 'Permintaan gagal').toString()
        : 'Permintaan gagal (${response.statusCode})';

    throw Exception(message);
  }

  // Membuat pesanan baru
  Future<Map<String, dynamic>> createOrder({
    required String token,
    required String metodePembayaran,
    required List<Map<String, dynamic>> items,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/api/orders'),
      headers: headers(token),
      body: jsonEncode({
        'metode_pembayaran': metodePembayaran,
        'items': items,
      }),
    );

    return readResponse(response);
  }

  // Mengambil riwayat pembelian Member
  Future<List<dynamic>> getMyOrders(String token) async {
    final response = await http.get(
      Uri.parse('$baseUrl/api/orders/my'),
      headers: headers(token),
    );

    final result = readResponse(response);
    final data = result['data'];

    return data is List ? data : [];
  }

  // Mengambil semua pesanan untuk Admin
  Future<List<dynamic>> getAllOrders(String token) async {
    final response = await http.get(
      Uri.parse('$baseUrl/api/orders/admin'),
      headers: headers(token),
    );

    final result = readResponse(response);
    final data = result['data'];

    return data is List ? data : [];
  }

  // Mengambil total pendapatan Admin
  Future<Map<String, dynamic>> getRevenue(String token) async {
    final response = await http.get(
      Uri.parse('$baseUrl/api/orders/admin/revenue'),
      headers: headers(token),
    );

    final result = readResponse(response);
    final data = result['data'];

    return data is Map ? Map<String, dynamic>.from(data) : {};
  }

  // Admin mengonfirmasi pembayaran Cash
  Future<void> confirmPayment({
    required String token,
    required int orderId,
  }) async {
    final response = await http.patch(
      Uri.parse('$baseUrl/api/orders/$orderId/payment'),
      headers: headers(token),
    );

    readResponse(response);
  }
}
