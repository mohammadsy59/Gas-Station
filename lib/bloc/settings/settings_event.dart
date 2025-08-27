part of 'settings_bloc.dart';

abstract class SettingsEvent {}

class LoadSettings extends SettingsEvent {}

class UpdateSettings extends SettingsEvent {
  final Map<String, dynamic> settings;
  
  UpdateSettings(this.settings);
}