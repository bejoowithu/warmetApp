import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api.dart';

class CategoryService {
  Future<List<dynamic>> getCategories(String token) async {
    try {
      final response = await http.get(
        Uri.parse(Api.categories),
        headers: Api.headers(token),
      );

      if (response.statusCode == 200) {
        final result = jsonDecode(response.body);

        if (result is List) return result;

        if (result is Map) {
          final data = result['data'] ?? result['categories'];

          if (data is List) return data;
        }
      }

      return [];
    } catch (e) {
      return [];
    }
  }
}