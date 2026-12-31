enum AppThemePreference {
  dark,
  light,
  system;

  static AppThemePreference fromString(String? value) {
    switch (value) {
      case 'dark':
        return AppThemePreference.dark;
      case 'light':
        return AppThemePreference.light;
      case 'system':
      default:
        return AppThemePreference.system;
    }
  }
}

/// App-level appearance preference owned by `SettingsStore`.
/// Rest-timer preferences (`sound`, `vibration`, `notifications`) are owned
/// exclusively by `WorkoutStore`.
class SettingsPreferences {
  const SettingsPreferences({this.theme = AppThemePreference.system});

  final AppThemePreference theme;

  SettingsPreferences copyWith({AppThemePreference? theme}) =>
      SettingsPreferences(theme: theme ?? this.theme);

  Map<String, dynamic> toJson() => {'theme': theme.name};

  factory SettingsPreferences.fromJson(Map<String, dynamic> json) =>
      SettingsPreferences(
        theme: AppThemePreference.fromString(
          json['theme'] is String ? json['theme'] as String : null,
        ),
      );
}
