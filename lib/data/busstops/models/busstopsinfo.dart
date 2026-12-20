import 'dart:convert';

import 'package:warsaw_public_transport/data/busstops/models/busstopdata.dart';
import 'package:warsaw_public_transport/data/busstops/models/stopgroup.dart';
import 'package:warsaw_public_transport/utils/geo.dart';
import 'package:warsaw_public_transport/utils/text_utils.dart';

class BusstopsInfo {
  List<BusstopInfo> stops;
  List<StopGroup> groups = [];
  Map<String, StopGroup> groupsById = {};

  BusstopsInfo({
    required this.stops,
  }) {
    stops = removeDuplicates(stops);
    groups = buildGroups(stops);
    for (final group in groups) {
      groupsById[group.id] = group;
    }
  }

  BusstopsInfo copyWith({
    List<BusstopInfo>? stops,
  }) {
    return BusstopsInfo(
      stops: stops ?? this.stops,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'stops': stops.map((stop) => stop.toMap()).toList(),
    };
  }

  factory BusstopsInfo.fromMap(Map<String, dynamic> map) {
    return BusstopsInfo(
      stops: (map['result'] as List<dynamic>?)
              ?.map((x) => BusstopInfo.fromMap(x))
              .toList() ??
          [],
    );
  }

  factory BusstopsInfo.fromJson(String source) =>
      BusstopsInfo.fromMap(json.decode(source));

  @override
  String toString() {
    return 'BusstopsInfo(stops: ${stops.length}, groups: ${groups.length})';
  }

  static List<BusstopInfo> removeDuplicates(List<BusstopInfo> stops) {
    Map<String, BusstopInfo> latest = {};
    for (final stop in stops) {
      final old = latest[stop.key];
      if (old == null || stop.validFrom.compareTo(old.validFrom) > 0) {
        latest[stop.key] = stop;
      }
    }
    return latest.values.toList();
  }

  static List<StopGroup> buildGroups(List<BusstopInfo> stops) {
    Map<String, List<BusstopInfo>> byId = {};
    for (final stop in stops) {
      byId.putIfAbsent(stop.id, () => []).add(stop);
    }

    List<StopGroup> result = [];
    byId.forEach((id, posts) {
      posts.sort((a, b) => a.smallid.compareTo(b.smallid));
      result.add(StopGroup(id: id, name: posts.first.name, posts: posts));
    });
    result.sort((a, b) => a.searchName.compareTo(b.searchName));
    return result;
  }

  BusstopInfo getBusstopInfoByIdAndIdSmall(String id, String idSmall) {
    return stops.firstWhere(
      (busstopInfo) => busstopInfo.id == id && busstopInfo.smallid == idSmall,
      orElse: () =>
          throw Exception('BusstopInfo not found for the given id and idSmall'),
    );
  }

  List<StopGroup> getStopGroupsByName(String name) {
    final query = normalizeText(name);
    if (query.isEmpty) {
      return groups;
    }

    List<StopGroup> startsWith = [];
    List<StopGroup> contains = [];
    for (final group in groups) {
      if (group.searchName.startsWith(query)) {
        startsWith.add(group);
      } else if (group.searchName.contains(query)) {
        contains.add(group);
      }
    }
    return startsWith + contains;
  }

  StopGroup? getGroupById(String id) {
    return groupsById[id];
  }

  List<BusstopInfo> getStopsInBounds(
      double south, double west, double north, double east) {
    return stops
        .where((s) =>
            s.hasPosition &&
            s.latitude >= south &&
            s.latitude <= north &&
            s.longitude >= west &&
            s.longitude <= east)
        .toList();
  }

  // najblizsze zespoly do punktu (np. mojej lokalizacji), od najblizszego
  List<StopGroup> getNearestGroups(double lat, double lon,
      {int limit = 10, double maxMeters = 1500}) {
    List<StopGroup> near = groups
        .where((g) =>
            g.hasPosition &&
            distanceInMeters(lat, lon, g.latitude, g.longitude) <= maxMeters)
        .toList();
    near.sort((a, b) {
      double distanceA = distanceInMeters(lat, lon, a.latitude, a.longitude);
      double distanceB = distanceInMeters(lat, lon, b.latitude, b.longitude);
      return distanceA.compareTo(distanceB);
    });
    return near.take(limit).toList();
  }

  List<StopGroup> getGroupsInBounds(
      double south, double west, double north, double east) {
    return groups
        .where((g) =>
            g.hasPosition &&
            g.latitude >= south &&
            g.latitude <= north &&
            g.longitude >= west &&
            g.longitude <= east)
        .toList();
  }
}
