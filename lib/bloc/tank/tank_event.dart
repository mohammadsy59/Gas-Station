import 'package:equatable/equatable.dart';
import 'package:ls/models/tank.dart';

abstract class TankEvent extends Equatable {
  @override
  List<Object?> get props => [];
}

class LoadTanks extends TankEvent {}

class UpdateTank extends TankEvent {
  final Tank tank;
  UpdateTank(this.tank);

  @override
  List<Object?> get props => [tank];
}

class AddTank extends TankEvent {
  final Tank tank;
  AddTank(this.tank);

  @override
  List<Object?> get props => [tank];
}

class DeleteTank extends TankEvent {
  final int tankId;
  DeleteTank(this.tankId);

  @override
  List<Object?> get props => [tankId];
}