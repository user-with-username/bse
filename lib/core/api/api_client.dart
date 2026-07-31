import 'dart:convert';
import 'package:bse/core/storage/file_cache.dart';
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
            .map((e) => e['version']?.toString())
            .whereType<String>()
            .toList();
      }
      return [];
    } catch (_) {
      return [];
    }
  }

  static Future<List<String>> fetchProjectAssets() async {
    try {
      final url = Uri.parse(
        '$_baseUrl/asset-request?type=listAssets&request=BS',
      );
      final response = await http.get(
        url,
        headers: {'accept': 'application/json'},
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        return data.cast<String>();
      }
      return [];
    } catch (e) {
      debugPrint('Error fetching assets: $e');
      return [];
    }
  }

  static Future<String?> downloadFile(
    String filePath, {
    String? projectDir,
  }) async {
    try {
      final cacheKey = projectDir != null 
          ? '$projectDir/$filePath' 
          : filePath;
          
      final cached = await FileCache.get(cacheKey);
      if (cached != null) return cached;

      final url = Uri.parse(
        '$_baseUrl/asset-request?type=downloadAssets&request=$filePath&index=0&size=30&compressed=false',
      );

      final response = await http.get(url);

      if (response.statusCode != 200) return null;

      return await FileCache.save(cacheKey, response.bodyBytes);
    } catch (_) {
      return null;
    }
  }
}