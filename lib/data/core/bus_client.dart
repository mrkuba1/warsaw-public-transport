import 'package:warsaw_public_transport/data/core/base_client.dart';
import 'package:warsaw_public_transport/data/core/bus_client_path.dart';
import 'package:warsaw_public_transport/data/lines/models/busstoplines.dart';
import 'package:warsaw_public_transport/data/timetables/models/busroutes.dart';
import 'package:warsaw_public_transport/data/vehicles/models/vehicles.dart';

class BusClient extends BABaseClient {
  Future<BusstopLines> getBusstopLines(
      String busstopID, String busstopIDsmall) async {
    final response = await post(
      BusClientPath.busstopsline.baseUri,
      {'busstopId': busstopID, 'busstopNr': busstopIDsmall},
    );
    return BusstopLines.fromList(getResultList(response));
  }

  Future<Busroutes> getBusRoutes(
      String busstopID, String busstopIDsmall, String line) async {
    final response = await post(
      BusClientPath.timetables.baseUri,
      {'busstopId': busstopID, 'busstopNr': busstopIDsmall, 'line': line},
    );
    return Busroutes.fromList(getResultList(response));
    // print('Status: ${response.statusCode}');
  }

  // type 1 = bus, 2 = tram
  Future<Vehicles> getVehicles({required bool trams}) async {
    final response = await post(
      BusClientPath.vehicles.baseUri,
      {'type': trams ? 2 : 1},
    );
    return Vehicles.fromList(getResultList(response), isTram: trams);
  }

  Future<Vehicles> getAllVehicles() async {
    final results = await Future.wait([
      getVehicles(trams: false),
      getVehicles(trams: true),
    ]);
    return Vehicles(vehicles: results[0].vehicles + results[1].vehicles);
  }
}
