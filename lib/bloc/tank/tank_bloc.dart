import 'package:flutter_bloc/flutter_bloc.dart';
import 'tank_event.dart';
import 'tank_state.dart';
import '../../db_helper.dart';

class TankBloc extends Bloc<TankEvent, TankState> {
  TankBloc() : super(const TankState(loading: true)) {
    on<LoadTanks>((event, emit) async {
      emit(state.copyWith(loading: true));
      final tanks = await DBHelper.getTanks();
      emit(state.copyWith(tanks: tanks, loading: false));
    });

    on<UpdateTank>((event, emit) async {
      emit(state.copyWith(loading: true));
      await DBHelper.updateTank(event.tank);
      final tanks = await DBHelper.getTanks();
      emit(state.copyWith(tanks: tanks, loading: false));
    });

    on<DeleteTank>((event, emit) async {
      emit(state.copyWith(loading: true));
      await DBHelper.deleteTank(event.tankId);
      final tanks = await DBHelper.getTanks();
      emit(state.copyWith(tanks: tanks, loading: false));
    });

    on<AddTank>((event, emit) async {
      emit(state.copyWith(loading: true));
      await DBHelper.insertTank(event.tank);
      final tanks = await DBHelper.getTanks();
      emit(state.copyWith(tanks: tanks, loading: false));
    });
  }
}