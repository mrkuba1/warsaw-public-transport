import 'package:warsaw_public_transport/data/vehicles/models/vehicle.dart';

class Vehicles {
  final List<Vehicle> vehicles;

  Vehicles({required this.vehicles});

  factory Vehicles.fromList(List<dynamic> list, {bool isTram = false}) {
    List<Vehicle> result = [];
    for (final item in list) {
      if (item is Map<String, dynamic>) {
        final vehicle = Vehicle.fromMap(item, isTram: isTram);
        if (vehicle.hasPosition) {
          result.add(vehicle);
        }
      }
    }
    return Vehicles(vehicles: result);
  }

  List<Vehicle> getFresh(DateTime now) {
    return vehicles.where((v) => v.isFresh(now)).toList();
  }

  List<Vehicle> getFreshByLine(String line, DateTime now) {
    return vehicles.where((v) => v.line == line && v.isFresh(now)).toList();
  }

  Vehicle? findByBrigade(String line, String brigade, DateTime now) {
    for (final v in getFreshByLine(line, now)) {
      if (v.brigade == brigade) {
        return v;
      }
    }
    return null;
  }

  @override
  String toString() => 'Vehicles(${vehicles.length})';
}
