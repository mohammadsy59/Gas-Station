import 'tank.dart';

class Pump {
  final int id;
  final int? connectedTankID;
  final double mechanicalCounter;
  final double digitalCounter;
  Tank? connectedTank;

  Pump({
    required this.id,
    this.connectedTankID,
    required this.mechanicalCounter,
    required this.digitalCounter,
    this.connectedTank,
  });

  factory Pump.fromMap(Map<String, dynamic> map) {
    return Pump(
      id: map['id'],
      connectedTankID: map['connected_tankID'],
      mechanicalCounter: map['mechanical_counter'],
      digitalCounter: map['digital_counter'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'connected_tankID': connectedTankID,
      'mechanical_counter': mechanicalCounter,
      'digital_counter': digitalCounter,
    };
  }

  Pump copyWith({
    int? id,
    int? connectedTankID,
    double? mechanicalCounter,
    double? digitalCounter,
    Tank? connectedTank,
  }) {
    return Pump(
      id: id ?? this.id,
      connectedTankID: connectedTankID ?? this.connectedTankID,
      mechanicalCounter: mechanicalCounter ?? this.mechanicalCounter,
      digitalCounter: digitalCounter ?? this.digitalCounter,
      connectedTank: connectedTank ?? this.connectedTank,
    );
  }
}