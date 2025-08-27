import 'package:ls/models/pump.dart';

abstract class PumpEvent {}

class LoadPumps extends PumpEvent {}

class AddPump extends PumpEvent {
  final Pump pump;
  AddPump(this.pump);
}

class UpdatePump extends PumpEvent {
  final Pump pump;
  UpdatePump(this.pump);
}

class DeletePump extends PumpEvent {
  final int id;
  DeletePump(this.id);
}
