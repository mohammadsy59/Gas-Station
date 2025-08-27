import 'package:ls/models/pump.dart';

class PumpState {
  final List<Pump> pumps;
  final bool loading;

  PumpState({this.pumps = const [], this.loading = false});

  PumpState copyWith({List<Pump>? pumps, bool? loading}) {
    return PumpState(
      pumps: pumps ?? this.pumps,
      loading: loading ?? this.loading,
    );
  }
}
