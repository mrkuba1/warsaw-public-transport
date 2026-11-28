import 'dart:convert';

import 'package:warsaw_public_transport/data/lines/models/busline.dart';
import 'package:warsaw_public_transport/data/timetables/models/busroute.dart';

class Busroutes {
  List<BusRoute> routes;
  BusLine? line;

  Busroutes({
    required this.routes,
  });

  Map<String, dynamic> toMap() {
    return {
      'routes': routes.map((route) => route.toMap()).toList(),
    };
  }

  factory Busroutes.fromList(List<dynamic> list) {
    return Busroutes(
      routes: list.map((x) => BusRoute.fromList(x)).toList(),
    );
  }

  String toJson() => json.encode(toMap());

  factory Busroutes.fromJson(String source) =>
      Busroutes.fromList(json.decode(source) as List<dynamic>);

  @override
  String toString() {
    return 'Busroutes(routes: $routes)';
  }

  void setBusLine(BusLine line) {
    this.line = line;
  }
}
