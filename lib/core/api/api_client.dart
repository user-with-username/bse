import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class ApiClient {
  static const String _baseUrl = 'https://files.sc-workshop.com';

  static Future<List<String>> fetchGameVersions() async {
    try {
      final url = Uri.parse(
        '$_baseUrl/asset-request?type=listVersions&request=BS&index=0&size=30&compressed=false',
      );

      final response = await http.get(
        url,
        headers: {'accept': 'application/json'},
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        
        return data
            .map((item) => item['version']?.toString())
            .whereType<String>()
            .toList();
      } else {
        debugPrint('API returned (${response.statusCode}): ${response.body}');
        return [];
      }
    } catch (e) {
      return [];
    }
  }
}