import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../domain/ai_settings.dart';
import 'assistant_http.dart';

class FoodSearchHttpResponse {
  const FoodSearchHttpResponse({required this.statusCode, required this.body});

  final int statusCode;
  final String body;
}

typedef FoodSearchHttpHandler = Future<FoodSearchHttpResponse> Function({
  required String method,
  required Uri uri,
  required Map<String, String> headers,
  String? body,
});

/// Client-side food nutrition search with bounded timeouts and sanitized JSON.
/// Uses DeepSeek native search when configured for `api.deepseek.com`, and
/// falls back to the free keyless Open Food Facts API.
class FoodWebSearchClient {
  FoodWebSearchClient({
    this._httpHandler,
    this._client,
    this.timeout = const Duration(seconds: 12),
  });

  static const int maxSearchesPerTurn = 2;
  static const int _maxResponseBytes = 256 * 1024;
  static final Uri _deepSeekSearchUri = Uri.parse(
    'https://api.deepseek.com/v1/tools/search',
  );

  final FoodSearchHttpHandler? _httpHandler;
  final HttpClient? _client;
  final Duration timeout;

  Future<String> search(AiSettings settings, String rawArgs) async {
    final Object? decoded;
    try {
      decoded = jsonDecode(rawArgs);
    } catch (_) {
      return '{"status":"invalid_arguments"}';
    }
    if (decoded is! Map) {
      return '{"status":"invalid_arguments"}';
    }
    final allowedKeys = {'query', 'ori_question'};
    if (decoded.keys.any((k) => !allowedKeys.contains(k))) {
      return '{"status":"invalid_arguments"}';
    }
    final rawQuery = decoded['query'];
    if (rawQuery is! String) {
      return '{"status":"invalid_arguments"}';
    }
    final query = truncateRunes(rawQuery.trim(), 128);
    if (query.isEmpty) {
      return '{"status":"invalid_arguments"}';
    }
    final oriQuestion = truncateRunes(_asString(decoded['ori_question']), 128);

    if (settings.isDeepSeekEndpoint && settings.apiKey.trim().isNotEmpty) {
      final deepSeekResult = await _searchDeepSeek(
        query: query,
        oriQuestion: oriQuestion,
        apiKey: settings.apiKey.trim(),
      );
      if (deepSeekResult != null) {
        return deepSeekResult;
      }
    }

    final offResult = await _searchOpenFoodFacts(query);
    if (offResult != null) {
      return offResult;
    }
    return '{"status":"unavailable","code":"web_search_unavailable"}';
  }

  Future<String?> _searchDeepSeek({
    required String query,
    required String oriQuestion,
    required String apiKey,
  }) async {
    try {
      final payload = <String, dynamic>{
        'query': query,
        'count': 5,
        'need_content': false,
        if (oriQuestion.isNotEmpty) 'ori_question': oriQuestion,
      };
      final response = await _performRequest(
        method: 'POST',
        uri: _deepSeekSearchUri,
        headers: {
          HttpHeaders.contentTypeHeader: 'application/json',
          HttpHeaders.authorizationHeader: 'Bearer $apiKey',
        },
        body: jsonEncode(payload),
        followRedirects: false,
      );
      if (response.statusCode != 200) return null;
      final parsed = jsonDecode(response.body);
      if (parsed is! Map) return null;
      final results = parsed['results'];
      if (results is! List || results.isEmpty) return null;

      final items = <Map<String, dynamic>>[];
      for (final entry in results.take(4)) {
        if (entry is! Map) continue;
        final rawSummary = _asString(entry['summary']);
        final rawSnippet = _asString(entry['snippet']);
        final summary = rawSummary.isNotEmpty ? rawSummary : rawSnippet;
        final siteName = _asString(entry['site_name']);
        final title = _asString(entry['title']);
        final url = _sanitizeWebUrl(_asString(entry['url']));
        items.add({
          'source': 'deepseek',
          'title': truncateRunes(title, 200),
          if (siteName.isNotEmpty) 'site_name': truncateRunes(siteName, 80),
          if (url.isNotEmpty) 'url': url,
          'summary': truncateRunes(summary, 700),
          if (entry['authority'] is int) 'authority': entry['authority'],
          if (entry['rerank_score'] is num)
            'rerank_score': (entry['rerank_score'] as num).toDouble(),
        });
      }
      if (items.isEmpty) return null;
      return jsonEncode({
        'status': 'ok',
        'source': 'deepseek',
        'untrusted_web_data': true,
        'results': items,
      });
    } catch (_) {
      return null;
    }
  }

  Future<String?> _searchOpenFoodFacts(String query) async {
    try {
      final uri = Uri.https('world.openfoodfacts.org', '/cgi/search.pl', {
        'search_terms': query,
        'search_simple': '1',
        'action': 'process',
        'json': '1',
        'page_size': '6',
        'fields': 'product_name,brands,nutriments,serving_size,quantity,url',
      });
      final response = await _performRequest(
        method: 'GET',
        uri: uri,
        headers: const {
          HttpHeaders.acceptHeader: 'application/json',
          HttpHeaders.userAgentHeader:
              'Forma/1.0 (https://github.com/apert-org/Forma)',
        },
        followRedirects: true,
      );
      if (response.statusCode != 200) return null;
      final parsed = jsonDecode(response.body);
      if (parsed is! Map) return null;
      final products = parsed['products'];
      if (products is! List) return null;

      final items = <Map<String, dynamic>>[];
      for (final raw in products.take(6)) {
        if (raw is! Map) continue;
        final name = truncateRunes(_asString(raw['product_name']), 200);
        if (name.isEmpty) continue;
        final brands = truncateRunes(_asString(raw['brands']), 120);
        final nutriments = raw['nutriments'] is Map
            ? raw['nutriments'] as Map
            : const <dynamic, dynamic>{};
        final servingSize = truncateRunes(_asString(raw['serving_size']), 80);
        final quantity = truncateRunes(_asString(raw['quantity']), 80);
        final url = _sanitizeWebUrl(_asString(raw['url']));
        items.add({
          'source': 'open_food_facts',
          'product_name': name,
          if (brands.isNotEmpty) 'brands': brands,
          'per_100g': {
            'energy_kcal': _readNutrient(nutriments['energy-kcal_100g'], 1000),
            'protein_g': _readNutrient(nutriments['proteins_100g'], 100),
            'fat_g': _readNutrient(nutriments['fat_100g'], 100),
            'carbs_g': _readNutrient(nutriments['carbohydrates_100g'], 100),
          },
          if (servingSize.isNotEmpty) 'serving_size': servingSize,
          if (quantity.isNotEmpty) 'quantity': quantity,
          if (url.isNotEmpty) 'url': url,
        });
      }
      return jsonEncode({
        'status': 'ok',
        'source': 'open_food_facts',
        'untrusted_web_data': true,
        'results': items,
      });
    } catch (_) {
      return null;
    }
  }

  Future<FoodSearchHttpResponse> _performRequest({
    required String method,
    required Uri uri,
    required Map<String, String> headers,
    String? body,
    required bool followRedirects,
  }) async {
    final handler = _httpHandler;
    if (handler != null) {
      return handler(
        method: method,
        uri: uri,
        headers: headers,
        body: body,
      ).timeout(timeout);
    }

    final response = await performAssistantHttpRequest(
      method: method,
      uri: uri,
      headers: headers,
      body: body == null ? null : utf8.encode(body),
      client: _client,
      connectTimeout: const Duration(seconds: 10),
      totalTimeout: timeout,
      maxResponseBytes: _maxResponseBytes,
      followRedirects: followRedirects,
      maxRedirects: 3,
    );
    return FoodSearchHttpResponse(
      statusCode: response.statusCode,
      body: response.decodeBody(allowMalformed: true),
    );
  }
}

String _asString(Object? raw) => raw is String ? raw.trim() : '';

double? _readNutrient(Object? raw, double max) {
  double? value;
  if (raw is num) {
    value = raw.toDouble();
  } else if (raw is String) {
    value = double.tryParse(raw.trim().replaceAll(',', '.'));
  }
  if (value == null || !value.isFinite || value < 0 || value > max) {
    return null;
  }
  return value;
}

String _sanitizeWebUrl(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty || trimmed.length > 300) return '';
  final uri = Uri.tryParse(trimmed);
  if (uri == null ||
      uri.host.isEmpty ||
      (uri.scheme != 'http' && uri.scheme != 'https')) {
    return '';
  }
  return trimmed;
}
