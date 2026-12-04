import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../domain/ai_settings.dart';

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
    final query = _truncateRunes(rawQuery.trim(), 128);
    if (query.isEmpty) {
      return '{"status":"invalid_arguments"}';
    }
    final rawOri = decoded['ori_question'];
    final oriQuestion = rawOri is String
        ? _truncateRunes(rawOri.trim(), 128)
        : '';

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
        final rawSummary = (entry['summary'] as String?)?.trim() ?? '';
        final rawSnippet = (entry['snippet'] as String?)?.trim() ?? '';
        final summary = rawSummary.isNotEmpty ? rawSummary : rawSnippet;
        final siteName = (entry['site_name'] as String?)?.trim() ?? '';
        final title = (entry['title'] as String?)?.trim() ?? '';
        final url = _sanitizeWebUrl(entry['url'] as String?);
        items.add({
          'source': 'deepseek',
          'title': _truncateRunes(title, 200),
          if (siteName.isNotEmpty) 'site_name': _truncateRunes(siteName, 80),
          if (url.isNotEmpty) 'url': url,
          'summary': _truncateRunes(summary, 700),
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
        final name = _truncateRunes(
          (raw['product_name'] as String?)?.trim() ?? '',
          200,
        );
        final brands = _truncateRunes(
          (raw['brands'] as String?)?.trim() ?? '',
          120,
        );
        if (name.isEmpty) continue;
        final nutriments = raw['nutriments'] is Map
            ? raw['nutriments'] as Map
            : const <dynamic, dynamic>{};
        final servingSize = _truncateRunes(
          (raw['serving_size'] as String?)?.trim() ?? '',
          80,
        );
        final quantity = _truncateRunes(
          (raw['quantity'] as String?)?.trim() ?? '',
          80,
        );
        final url = _sanitizeWebUrl(raw['url'] as String?);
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

    final ownsClient = _client == null;
    final http = _client ?? HttpClient()
      ..connectionTimeout = const Duration(seconds: 10);
    if (ownsClient) {
      http.findProxy = (_) => 'DIRECT';
    }
    HttpClientRequest? request;
    try {
      request = await http.openUrl(method, uri).timeout(timeout);
      request.followRedirects = followRedirects;
      if (followRedirects) {
        request.maxRedirects = 3;
      }
      for (final entry in headers.entries) {
        request.headers.set(entry.key, entry.value);
      }
      if (body != null) {
        request.add(utf8.encode(body));
      }
      final response = await request.close().timeout(timeout);
      final bytes = <int>[];
      await for (final chunk in response.timeout(timeout)) {
        bytes.addAll(chunk);
        if (bytes.length > _maxResponseBytes) {
          throw const FormatException('response_too_large');
        }
      }
      return FoodSearchHttpResponse(
        statusCode: response.statusCode,
        body: utf8.decode(bytes, allowMalformed: true),
      );
    } finally {
      request?.abort();
      if (ownsClient) {
        http.close(force: true);
      }
    }
  }
}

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

String _truncateRunes(String s, int maxRunes) {
  if (maxRunes <= 0) return '';
  final runes = s.runes.toList();
  if (runes.length <= maxRunes) return s;
  return String.fromCharCodes(runes.take(maxRunes));
}

String _sanitizeWebUrl(String? raw) {
  final trimmed = raw?.trim() ?? '';
  if (trimmed.isEmpty || trimmed.length > 300) return '';
  final uri = Uri.tryParse(trimmed);
  if (uri == null ||
      uri.host.isEmpty ||
      (uri.scheme != 'http' && uri.scheme != 'https')) {
    return '';
  }
  return trimmed;
}
