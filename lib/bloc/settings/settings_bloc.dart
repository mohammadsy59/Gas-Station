import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:ls/db_helper.dart';

part 'settings_event.dart';
part 'settings_state.dart';

class SettingsBloc extends Bloc<SettingsEvent, SettingsState> {
  SettingsBloc() : super(SettingsState(settings: {})) {
    on<LoadSettings>((event, emit) async {
      emit(state.copyWith(loading: true));
      
      // Load exchange rates from the database
      final sypRate = await DBHelper.getExchangeRate('SYP') ?? 0.0;
      final tryRate = await DBHelper.getExchangeRate('TRY') ?? 0.0;
      
      final settings = {
        'SYP': sypRate,
        'TRY': tryRate,
      };
      
      emit(state.copyWith(settings: settings, loading: false));
    });

    on<UpdateSettings>((event, emit) async {
      emit(state.copyWith(loading: true));
      await DBHelper.updateSettings(event.settings); // Changed to static call
      emit(state.copyWith(settings: event.settings, loading: false));
    });
  }
}
