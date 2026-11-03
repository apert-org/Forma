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

class SettingsPreferences {
  const SettingsPreferences({
    this.theme = AppThemePreference.system,
    this.restSound = true,
    this.restVibration = true,
  });

  final AppThemePreference theme;
  final bool restSound;
  final bool restVibration;

  SettingsPreferences copyWith({
    AppThemePreference? theme,
    bool? restSound,
    bool? restVibration,
  }) {
    return SettingsPreferences(
      theme: theme ?? this.theme,
      restSound: restSound ?? this.restSound,
      restVibration: restVibration ?? this.restVibration,
    );
  }

  Map<String, dynamic> toJson() => {
    'theme': theme.name,
    'sound': restSound,
    'vibration': restVibration,
  };

  factory SettingsPreferences.fromJson(Map<String, dynamic> json) {
    return SettingsPreferences(
      theme: AppThemePreference.fromString(json['theme'] as String?),
      restSound: json['sound'] as bool? ?? true,
      restVibration: json['vibration'] as bool? ?? true,
    );
  }
}
