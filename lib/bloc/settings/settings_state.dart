part of 'settings_bloc.dart';

class SettingsState {
  final Map<String, dynamic> settings;
  final bool loading;

  SettingsState({
    required this.settings,
    this.loading = false,
  });

  SettingsState copyWith({
    Map<String, dynamic>? settings,
    bool? loading,
  }) {
    return SettingsState(
      settings: settings ?? this.settings,
      loading: loading ?? this.loading,
    );
  }
}