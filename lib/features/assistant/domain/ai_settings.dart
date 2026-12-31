enum AiProviderPreset {
  deepseek(
    id: 'deepseek',
    label: 'DeepSeek',
    defaultBaseUrl: 'https://api.deepseek.com/v1',
    defaultModel: 'deepseek-chat',
    recommended: true,
    description: 'Recommended — supports chat, tool calling, native web food search, and food photo recognition.',
  ),
  openrouter(
    id: 'openrouter',
    label: 'OpenRouter',
    defaultBaseUrl: 'https://openrouter.ai/api/v1',
    defaultModel: 'deepseek/deepseek-chat',
    description:
        'Access multiple providers and vision models through a single API key.',
  ),
  custom(
    id: 'custom',
    label: 'Custom',
    defaultBaseUrl: '',
    defaultModel: '',
    description: 'Any OpenAI-compatible endpoint or local server (e.g. Ollama). API key is optional for local hosts.',
  );

  const AiProviderPreset({
    required this.id,
    required this.label,
    required this.defaultBaseUrl,
    required this.defaultModel,
    required this.description,
    this.recommended = false,
  });

  final String id;
  final String label;
  final String defaultBaseUrl;
  final String defaultModel;
  final String description;
  final bool recommended;

  static AiProviderPreset fromId(String? raw) {
    final normalized = raw?.trim().toLowerCase();
    if (normalized == 'openai' || normalized == 'ollama') {
      return AiProviderPreset.custom;
    }
    for (final preset in AiProviderPreset.values) {
      if (preset.id == normalized) return preset;
    }
    return AiProviderPreset.deepseek;
  }
}

class AiSettings {
  const AiSettings({
    this.providerPreset = AiProviderPreset.deepseek,
    this.baseUrl = 'https://api.deepseek.com/v1',
    this.model = 'deepseek-chat',
    this.apiKey = '',
    this.webSearchEnabled = true,
  });

  factory AiSettings.defaults(AiProviderPreset preset) => AiSettings(
    providerPreset: preset,
    baseUrl: preset.defaultBaseUrl,
    model: preset.defaultModel,
    apiKey: '',
    webSearchEnabled: true,
  );

  final AiProviderPreset providerPreset;
  final String baseUrl;
  final String model;
  final String apiKey;
  final bool webSearchEnabled;

  String get normalizedBaseUrl {
    var trimmed = baseUrl.trim();
    while (trimmed.endsWith('/')) {
      trimmed = trimmed.substring(0, trimmed.length - 1);
    }
    return trimmed;
  }

  Uri? get parsedBaseUri {
    final raw = normalizedBaseUrl;
    if (raw.isEmpty) return null;
    final uri = Uri.tryParse(raw);
    if (uri == null || !uri.hasScheme || uri.host.trim().isEmpty) {
      return null;
    }
    return uri;
  }

  bool get isLocalEndpoint {
    final uri = parsedBaseUri;
    if (uri == null) return false;
    return isLocalOrLanHost(uri.host);
  }

  bool get hasValidBaseUrl {
    final uri = parsedBaseUri;
    if (uri == null) return false;
    final scheme = uri.scheme.toLowerCase();
    if (scheme == 'https') return true;
    if (scheme == 'http') return isLocalEndpoint;
    return false;
  }

  /// Unique provider+endpoint signature used to scope explicit user consent.
  /// Switching presets or base URLs invalidates prior consent so the user is
  /// always re-prompted before sending data to a different host.
  String get consentScope =>
      '${providerPreset.id}|${normalizedBaseUrl.toLowerCase()}';

  bool get requiresApiKey => !isLocalEndpoint;

  bool get isDeepSeekEndpoint {
    final host = parsedBaseUri?.host.toLowerCase();
    return host == 'api.deepseek.com';
  }

  bool get isConfigured =>
      hasValidBaseUrl &&
      model.trim().isNotEmpty &&
      (!requiresApiKey || apiKey.trim().isNotEmpty);

  /// Validation error message for UI display, or `null` when valid.
  String? get validationError {
    final rawUrl = normalizedBaseUrl;
    if (rawUrl.isEmpty) return 'Enter a base URL for your provider.';
    final uri = parsedBaseUri;
    if (uri == null) return 'Enter a valid http:// or https:// URL.';
    final scheme = uri.scheme.toLowerCase();
    if (scheme != 'https' && scheme != 'http') {
      return 'Only https:// URLs are allowed (http:// is permitted for localhost and LAN hosts).';
    }
    if (scheme == 'http' && !isLocalEndpoint) {
      return 'Use https:// for remote servers. http:// is only allowed for localhost or private LAN addresses.';
    }
    if (model.trim().isEmpty) return 'Enter a model name.';
    if (requiresApiKey && apiKey.trim().isEmpty) {
      return 'Enter an API key for this provider.';
    }
    return null;
  }

  Uri? endpointUri(String path) {
    final base = parsedBaseUri;
    if (base == null) return null;
    final cleanPath = path.startsWith('/') ? path : '/$path';
    final basePath = base.path.endsWith('/')
        ? base.path.substring(0, base.path.length - 1)
        : base.path;
    return Uri(
      scheme: base.scheme,
      userInfo: base.userInfo,
      host: base.host,
      port: base.hasPort ? base.port : null,
      path: '$basePath$cleanPath',
      query: base.hasQuery ? base.query : null,
    );
  }

  AiSettings copyWith({
    AiProviderPreset? providerPreset,
    String? baseUrl,
    String? model,
    String? apiKey,
    bool? webSearchEnabled,
  }) => AiSettings(
    providerPreset: providerPreset ?? this.providerPreset,
    baseUrl: baseUrl ?? this.baseUrl,
    model: model ?? this.model,
    apiKey: apiKey ?? this.apiKey,
    webSearchEnabled: webSearchEnabled ?? this.webSearchEnabled,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AiSettings &&
          other.providerPreset == providerPreset &&
          other.baseUrl == baseUrl &&
          other.model == model &&
          other.apiKey == apiKey &&
          other.webSearchEnabled == webSearchEnabled;

  @override
  int get hashCode =>
      Object.hash(providerPreset, baseUrl, model, apiKey, webSearchEnabled);

  /// Never prints the API key.
  @override
  String toString() =>
      'AiSettings(preset=${providerPreset.id}, baseUrl=$normalizedBaseUrl, '
      'model=${model.trim()}, hasKey=${apiKey.trim().isNotEmpty}, '
      'webSearchEnabled=$webSearchEnabled)';
}

bool isLocalOrLanHost(String rawHost) {
  var host = rawHost.trim().toLowerCase();
  if (host.startsWith('[') && host.endsWith(']')) {
    host = host.substring(1, host.length - 1);
  }
  if (host.isEmpty) return false;
  if (host == 'localhost' ||
      host == '127.0.0.1' ||
      host == '10.0.2.2' ||
      host == '::1' ||
      host == '0:0:0:0:0:0:0:1' ||
      host.endsWith('.local')) {
    return true;
  }
  if (host.contains(':')) {
    // Strip zone ID (e.g. fe80::1%eth0).
    final zoneIdx = host.indexOf('%');
    final cleanIpv6 = zoneIdx >= 0 ? host.substring(0, zoneIdx) : host;
    final firstHextet = cleanIpv6.split(':').first;
    final value = int.tryParse(firstHextet, radix: 16);
    if (value != null) {
      // IPv6 Unique Local Address (fc00::/7: fc00..fdff)
      if (value >= 0xfc00 && value <= 0xfdff) return true;
      // IPv6 Link-Local (fe80::/10: fe80..febf)
      if (value >= 0xfe80 && value <= 0xfebf) return true;
    }
    return false;
  }
  final parts = host.split('.');
  if (parts.length != 4) return false;
  final octets = <int>[];
  for (final part in parts) {
    final parsed = int.tryParse(part);
    if (parsed == null || parsed < 0 || parsed > 255) return false;
    octets.add(parsed);
  }
  final a = octets[0];
  final b = octets[1];
  if (a == 127) return true; // Loopback
  if (a == 10) return true; // RFC 1918 10.0.0.0/8
  if (a == 172 && b >= 16 && b <= 31) return true; // RFC 1918 172.16.0.0/12
  if (a == 192 && b == 168) return true; // RFC 1918 192.168.0.0/16
  if (a == 169 && b == 254) return true; // Link-local
  return false;
}
