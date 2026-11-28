import 'package:warsaw_public_transport/data/core/base_client.dart';
import 'package:warsaw_public_transport/data/core/bus_client_path.dart';
import 'package:warsaw_public_transport/data/lines/models/busstoplines.dart';
import 'package:warsaw_public_transport/data/timetables/models/busroutes.dart';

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
}
