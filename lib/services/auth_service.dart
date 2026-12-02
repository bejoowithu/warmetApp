import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../config/api.dart';

class AuthService {
  Future<Map<String, dynamic>> register(
    String nama,
    String email,
    String password,
  ) async {
    try {
      final response = await http.post(
        Uri.parse('${Api.auth}/register'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'nama': nama,
          'email': email,
          'password': password,
        }),
      );

      return Map<String, dynamic>.from(
        jsonDecode(response.body),
      );
    } catch (e) {
      return {
        'message': 'Tidak dapat terhubung ke server',
      };
    }
  }

  Future<Map<String, dynamic>> login(
    String email,
    String password,
  ) async {
    try {
      final response = await http.post(
        Uri.parse('${Api.auth}/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'email': email,
          'password': password,
        }),
      );

      final result = Map<String, dynamic>.from(
        jsonDecode(response.body),
      );

      if (response.statusCode >= 200 &&
          response.statusCode < 300) {
        final data = result['data'] is Map
            ? Map<String, dynamic>.from(result['data'])
            : result;

        final token = result['token'] ?? data['token'];

        if (token != null) {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString('token', token.toString());

          final user = result['user'] ?? data['user'];

          if (user is Map) {
            await prefs.setString('nama', user['nama']?.toString() ?? '');
            await prefs.setString('role', user['role']?.toString() ?? 'Member');
          }
        }
      }

      return result;
    } catch (e) {
      return {
        'message': 'Tidak dapat terhubung ke server',
      };
    }
  }

  Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('token');
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('token');
    await prefs.remove('nama');
    await prefs.remove('role');
  }
}