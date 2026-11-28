import 'dart:convert';

import 'package:warsaw_public_transport/data/busstops/models/busstopdata.dart';
import 'package:warsaw_public_transport/data/lines/models/busline.dart';

class BusRoute {
  final String team;
  final String destination;
  final String route;
  final DateTime time;
  BusLine? line;
  BusstopInfo? stop;

  BusRoute(
      {required this.team,
      required this.destination,
      required this.route,
      required this.time});

  BusRoute copyWith({
    String? team,
    String? destination,
    String? route,
    DateTime? time,
  }) {
    return BusRoute(
        team: team ?? this.team,
        destination: destination ?? this.destination,
        route: route ?? this.route,
        time: time ?? this.time);
  }

  Map<String, dynamic> toMap() {
    return {
      'team': team,
      'destination': destination,
      'route': route,
      'time': time.toIso8601String()
    };
  }

  factory BusRoute.fromList(dynamic data) {
    final pairs = data is Map ? data['values'] : data;
    final m = <String, String>{};
    for (final p in pairs) {
      m[p['key']] = p['value']?.toString() ?? '';
    }
    return BusRoute(
      team: m['brygada'] ?? '',
      destination: m['kierunek'] ?? '',
      route: m['trasa'] ?? '',
      time: parseTime(m['czas'] ?? ''),
    );
  }

  String toJson() => json.encode(toMap());

  factory BusRoute.fromJson(String source) =>
      BusRoute.fromList(json.decode(source));

  @override
  String toString() {
    return 'BusRoute(team: $team, destination: $destination, route: $route, time $time, line $line)';
  }

  // ZTM pisze kursy po polnocy jako 24:15, 25:03 itd.
  // DateTime sam to przelicza na nastepny dzien
  static DateTime parseTime(String timeString, {DateTime? today}) {
    List<String> parts = timeString.split(':');
    if (parts.length < 2) {
      throw FormatException('Invalid time format: $timeString');
    }
    int hour = int.parse(parts[0]);
    int minute = int.parse(parts[1]);
    int second = parts.length > 2 ? int.parse(parts[2]) : 0;

    DateTime day = today ?? DateTime.now();
    return DateTime(day.year, day.month, day.day, hour, minute, second);
  }

  String getTimeText() {
    return '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
  }

  String getMinutesText(DateTime now) {
    double minutes = time.difference(now).inSeconds / 60;
    if (minutes < 1) {
      return 'teraz';
    }
    if (minutes < 60) {
      return 'za ${minutes.floor()} min';
    }
    return getTimeText();
  }

  void setBusLine(BusLine line) {
    this.line = line;
  }

  void setBusstop(BusstopInfo stop) {
    this.stop = stop;
  }

  static List<BusRoute> sortBusRoutesByTime(List<BusRoute> busRoutes) {
    DateTime now = DateTime.now();
    List<BusRoute> futureRoutes =
        busRoutes.where((busRoute) => busRoute.time.isAfter(now)).toList();
    futureRoutes.sort((a, b) => a.time.compareTo(b.time));
    return futureRoutes;
  }
}
