import 'package:equatable/equatable.dart';
import '../../models/tank.dart';

class TankState extends Equatable {
  final List<Tank> tanks;
  final bool loading;

  const TankState({this.tanks = const [], this.loading = false});

  TankState copyWith({List<Tank>? tanks, bool? loading}) {
    return TankState(
      tanks: tanks ?? this.tanks,
      loading: loading ?? this.loading,
    );
  }

  @override
  List<Object?> get props => [tanks, loading];
}