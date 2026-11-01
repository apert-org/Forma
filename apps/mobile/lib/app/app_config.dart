enum AppEnvironment { dev, staging, production }

class AppConfig {
  const AppConfig._(this.environment);

  factory AppConfig.fromValues({
    String environment = '',
    bool releaseMode = false,
  }) {
    final selected = switch (environment) {
      '' when !releaseMode => AppEnvironment.dev,
      'dev' => AppEnvironment.dev,
      'staging' => AppEnvironment.staging,
      'production' => AppEnvironment.production,
      _ => throw const FormatException('Invalid application environment'),
    };
    return AppConfig._(selected);
  }

  final AppEnvironment environment;
}
