import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:ls/bloc/pump/pump_event.dart';
import 'package:ls/bloc/pump/pump_state.dart';
import 'package:ls/db_helper.dart';

class PumpBloc extends Bloc<PumpEvent, PumpState> {
  PumpBloc() : super(PumpState()) {
    on<LoadPumps>((event, emit) async {
      emit(state.copyWith(loading: true));
      final pumps = await DBHelper.getPumps();
      emit(state.copyWith(pumps: pumps, loading: false));
    });

    on<AddPump>((event, emit) async {
      await DBHelper.insertPump(event.pump);
      add(LoadPumps());
    });

    on<UpdatePump>((event, emit) async {
      await DBHelper.updatePump(event.pump);
      add(LoadPumps());
    });

    on<DeletePump>((event, emit) async {
      await DBHelper.deletePump(event.id);
      add(LoadPumps());
    });
  }
}
